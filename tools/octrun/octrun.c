/* OctRun: run Octave scripts in the Octave that's already running.

   *Octave [file ...]   (Alias$Octave, set by !Octave.!Boot)

   Each file goes to the running Octave as if it had been dropped on its
   icon bar icon (Message_DataLoad to window -2): a script (name/m) runs
   there with run (), so its variables and figures stay in that session;
   a folder becomes Octave's current folder.  If Octave isn't running it
   is started, and it runs the first file once it's ready
   (Octave$RunFile).  With no file it just makes sure Octave is running.

   Works from a task window, an Obey file or a program's button (it is a
   desktop task for a moment); from the F12 command line use *WimpTask.

   Copyright (C) 2026 Andrew Youll.  GPL v3 or later, as GNU Octave.  */

#include <kernel.h>
#include <swis.h>
#include <stdio.h>
#include <string.h>
#include <stdlib.h>
#include <ctype.h>

#ifndef TaskManager_EnumerateTasks
#define TaskManager_EnumerateTasks 0x42681
#endif

static int self;
static int guest;     /* already a task (a task window): no poll, no close */

static void
report (const char *msg)
{
  _kernel_oserror e;
  e.errnum = 0;
  snprintf (e.errmess, sizeof (e.errmess), "%s", msg);
  if (self && ! guest)
    _swix (Wimp_ReportError, _INR (0, 2), &e, 1 | 16, "Octave");
  else
    fprintf (stderr, "%s\n", msg);
}

/* The task handle of a running task called NAME, or 0.  */
static int
running_task (const char *name)
{
  int buf[64], next = 0;
  size_t len = strlen (name);
  do
    {
      int *end;
      if (_swix (TaskManager_EnumerateTasks, _INR (0, 2) | _OUTR (0, 1),
                 next, buf, sizeof (buf), &next, &end))
        return 0;
      for (int *e = buf; e < end; e += 4)
        {
          const char *n = (const char *) e[1];
          size_t k = 0;
          /* The whole name: "Octave run" isn't "Octave".  */
          while (k < len && n[k] >= ' '
                 && tolower ((unsigned char) n[k]) == tolower ((unsigned char) name[k]))
            k++;
          if (k == len && n[k] < ' ' && e[0] != self)
            return e[0];
        }
    }
  while (next >= 0);
  return 0;
}

/* The full name of FILE and its type (0x1000 a folder, 0x2000 an
   application), or -1 if it isn't there.  */
static int
canonical (const char *file, char *out, int size)
{
  int spare, objtype, load;
  if (_swix (OS_FSControl, _INR (0, 5) | _OUT (5), 37, file, out, 0, 0, size,
             &spare) || spare < 0)
    return -1;
  if (_swix (OS_File, _INR (0, 1) | _OUT (0) | _OUT (2), 17, out,
             &objtype, &load) || objtype == 0)
    return -1;
  if (objtype & 2)
    return out[strlen (out) - 1] != '.'
           && strrchr (out, '.') && strrchr (out, '.')[1] == '!'
           ? 0x2000 : 0x1000;
  return (load & 0xFFF00000) == 0xFFF00000 ? (load >> 8) & 0xFFF : 0xFFD;
}

/* Wait (up to 3 s) for Octave to acknowledge message REF.  */
/* Let the desktop run for about T centiseconds.  */
static void
pause (int t)
{
  int start, now, blk[64], reason;
  _swix (OS_ReadMonotonicTime, _OUT (0), &start);
  do
    {
      if (guest)
        _swix (OS_Byte, _IN (0), 19);           /* a task window: it lets others run */
      else
        {
          _swix (Wimp_PollIdle, _INR (0, 2) | _OUT (0), 0x3972, blk,
                 start + t, &reason);
          if ((reason == 17 || reason == 18) && blk[4] == 0)    /* Quit */
            {
              _swix (Wimp_CloseDown, _INR (0, 1), self, 0x4B534154);
              exit (0);
            }
        }
      _swix (OS_ReadMonotonicTime, _OUT (0), &now);
    }
  while (now - start < t);
}

static void
wait_ack (int ref)
{
  int start, now, blk[64];
  if (guest)
    return;
  _swix (OS_ReadMonotonicTime, _OUT (0), &start);
  do
    {
      int reason;
      _swix (OS_ReadMonotonicTime, _OUT (0), &now);
      if (_swix (Wimp_PollIdle, _INR (0, 2) | _OUT (0), 0x3972, blk,
                 now + 10, &reason))
        return;
      if ((reason == 17 || reason == 18) && blk[4] == 4 && blk[3] == ref)
        return;                                 /* DataLoadAck */
      if (reason == 19 && blk[2] == ref)
        return;                                 /* came back: nobody took it */
      if ((reason == 17 || reason == 18) && blk[4] == 0)
        return;                                 /* Quit */
    }
  while (now - start < 300);
}

static void
send_file (int task, const char *name, int type)
{
  int blk[64];
  size_t n = strlen (name);
  if (n > 200)
    return;
  memset (blk, 0, sizeof (blk));
  blk[0] = (44 + n + 1 + 3) & ~3;
  blk[3] = 0;
  blk[4] = 3;                                   /* Message_DataLoad */
  blk[5] = -2;                                  /* the icon bar */
  blk[6] = -1;
  blk[9] = 0;
  blk[10] = type;
  memcpy (&blk[11], name, n + 1);
  if (! _swix (Wimp_SendMessage, _INR (0, 2), 18, blk, task))
    wait_ack (blk[2]);
}

int
main (int argc, char **argv)
{
  static const int messages[] = { 4 /* DataLoadAck */, 0 };
  int mode = 0;
  _swix (Wimp_ReadSysInfo, _IN (0) | _OUT (0), 3, &mode);
  if (mode == 0)
    {
      report ("Octave runs in the desktop: use *WimpTask Octave ... here");
      return 1;
    }
  _kernel_oserror *err = _swix (Wimp_Initialise, _INR (0, 3) | _OUT (1),
                                 380, 0x4B534154, "OctRun", messages,
                                 &self);
  if (err)
    {
      /* In a task window the program is part of a task already.  */
      if (_swix (Wimp_ReadSysInfo, _IN (0) | _OUT (0), 5, &self) || ! self)
        {
          char msg[300];
          snprintf (msg, sizeof (msg), "OctRun couldn't start as a desktop "
                    "task: %s", err->errmess);
          self = 0;
          report (msg);
          return 1;
        }
      guest = 1;
    }

  int status = 0;
  int task = running_task ("Octave");
  for (int i = 1; i < argc; i++)
    {
      char name[256];
      char msg[300];
      int type = canonical (argv[i], name, sizeof (name));
      if (type < 0)
        {
          snprintf (msg, sizeof (msg), "Octave: '%s' not found", argv[i]);
          report (msg);
          status = 1;
          continue;
        }
      if (task)
        send_file (task, name, type);
      else
        {
          /* Start Octave; it runs this one when it's ready.  The rest go
             to it once it has its task (it queues them).  */
          char run[300];
          int dlen = 0;
          if (_swix (OS_ReadVarVal, _INR (0, 4) | _OUT (2), "Octave$Dir",
                     run, 200, 0, 3, &dlen) || dlen <= 0)
            {
              report ("Octave hasn't been seen by the Filer yet: open the "
                      "folder it's in, or double-click it once");
              status = 1;
              break;
            }
          if (type != 0x1000 && type != 0x2000)
            _swix (OS_SetVarVal, _INR (0, 4), "Octave$RunFile", name,
                   strlen (name), 0, 0);
          strcpy (run + dlen, ".!Run");
          memmove (run + 4, run, strlen (run) + 1);
          memcpy (run, "Run ", 4);
          _swix (Wimp_StartTask, _IN (0), run);
          for (int tries = 0; tries < 300 && ! (task = running_task ("Octave")); tries++)
            pause (10);
          if (type == 0x1000 || type == 0x2000)
            if (task)
              send_file (task, name, type);
        }
    }
  if (argc == 1 && ! task)
    {
      char run[300];
      int dlen = 0;
      if (! _swix (OS_ReadVarVal, _INR (0, 4) | _OUT (2), "Octave$Dir",
                   run, 200, 0, 3, &dlen) && dlen > 0)
        {
          strcpy (run + dlen, ".!Run");
          memmove (run + 4, run, strlen (run) + 1);
          memcpy (run, "Run ", 4);
          _swix (Wimp_StartTask, _IN (0), run);
        }
    }
  if (! guest)
    _swix (Wimp_CloseDown, _INR (0, 1), self, 0x4B534154);
  return status;
}
