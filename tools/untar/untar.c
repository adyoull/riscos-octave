/* untar: unpack a plain (ustar) tar file through UnixLib, so the names
   on RISC OS are UnixLib's own translation of the Unix names (the same
   names a UnixLib program such as Octave will look up).
   Part of the RISC OS Octave port.  MIT licence.

   untar [-n NAME ...] ARCHIVE [DIR]
     -n NAME  print UnixLib's RISC OS form of NAME, then carry on
     DIR      where to unpack (default: the current directory)  */

#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <errno.h>
#include <sys/stat.h>
#include <unistd.h>
#ifdef __riscos
#  include <unixlib/local.h>
#endif

static long
octal (const char *p, int n)
{
  long v = 0;
  for (int i = 0; i < n && p[i]; i++)
    if (p[i] >= '0' && p[i] <= '7')
      v = v * 8 + (p[i] - '0');
  return v;
}

/* mkdir -p for the directories in PATH (all of it if WHOLE).  */
static int
mkdirs (char *path, int whole)
{
  for (char *s = path + 1; *s; s++)
    if (*s == '/')
      {
	*s = '\0';
	if (mkdir (path, 0777) != 0 && errno != EEXIST)
	  {
	    perror (path);
	    return -1;
	  }
	*s = '/';
      }
  if (whole && mkdir (path, 0777) != 0 && errno != EEXIST)
    {
      perror (path);
      return -1;
    }
  return 0;
}

static void
show (const char *name)
{
#ifdef __riscos
  char buf[1024];
  int type = 0;
  if (__riscosify_std (name, 0, buf, sizeof buf, &type))
    printf ("%s -> %s (type %x)\n", name, buf, type);
  else
    printf ("%s -> (no translation)\n", name);
#else
  printf ("%s\n", name);
#endif
}

int
main (int argc, char **argv)
{
  int i = 1;
  while (i + 1 < argc && strcmp (argv[i], "-n") == 0)
    {
      show (argv[i + 1]);
      i += 2;
    }
  if (i >= argc)
    {
      fprintf (stderr, "untar [-n NAME ...] ARCHIVE [DIR]\n");
      return 2;
    }
  FILE *f = fopen (argv[i], "rb");
  if (!f)
    {
      perror (argv[i]);
      return 1;
    }
  if (i + 1 < argc && chdir (argv[i + 1]) != 0)
    {
      perror (argv[i + 1]);
      return 1;
    }

  static char hdr[512], buf[65536];
  long files = 0, dirs = 0, bytes = 0, errors = 0;
  while (fread (hdr, 1, 512, f) == 512)
    {
      if (hdr[0] == '\0')
	break;			/* end of archive */
      char name[256 + 2];
      if (memcmp (hdr + 257, "ustar", 5) == 0 && hdr[345])
	snprintf (name, sizeof name, "%.155s/%.100s", hdr + 345, hdr);
      else
	snprintf (name, sizeof name, "%.100s", hdr);
      long size = octal (hdr + 124, 12);
      char kind = hdr[156];
      size_t len = strlen (name);
      while (len > 1 && name[len - 1] == '/')
	name[--len] = '\0';

      if (kind == '5')
	{
	  if (mkdirs (name, 1) == 0)
	    dirs++;
	  else
	    errors++;
	}
      else if (kind == '0' || kind == '\0')
	{
	  FILE *o = NULL;
	  if (mkdirs (name, 0) == 0)
	    o = fopen (name, "wb");
	  if (!o)
	    {
	      perror (name);
	      errors++;
	    }
	  long left = size;
	  while (left > 0)
	    {
	      size_t want = left > (long) sizeof buf ? sizeof buf : (size_t) left;
	      size_t got = fread (buf, 1, want, f);
	      if (got == 0)
		{
		  fprintf (stderr, "untar: archive ends early in %s\n", name);
		  return 1;
		}
	      if (o && fwrite (buf, 1, got, o) != got)
		{
		  perror (name);
		  errors++;
		  fclose (o);
		  o = NULL;
		}
	      left -= got;
	    }
	  if (o)
	    {
	      fclose (o);
	      files++;
	      bytes += size;
	    }
	  long pad = (512 - size % 512) % 512;
	  if (pad)
	    fread (buf, 1, pad, f);
	  continue;
	}
      else
	{
	  /* links and anything else: skip the data */
	  long skip = (size + 511) / 512 * 512;
	  while (skip > 0)
	    {
	      size_t got = fread (buf, 1, skip > (long) sizeof buf ? sizeof buf : (size_t) skip, f);
	      if (got == 0)
		break;
	      skip -= got;
	    }
	}
    }
  fclose (f);
  char cwd[1024];
  printf ("untar: %ld files (%ld bytes), %ld directories, %ld errors; in %s\n",
	  files, bytes, dirs, errors, getcwd (cwd, sizeof cwd) ? cwd : "?");
  return errors != 0;
}
