## print_tests: vector output through gl2ps.  Writes pt_*.pdf/svg/eps in the
## current folder and checks each has the right start and some size.
figure ("visible", "off");
x = linspace (0, 2*pi, 60);
plot (x, sin (x), "--", x, cos (x), ":");
grid on; title ("print test"); xlabel ("x"); ylabel ("y");
fmt = {"-dpdf", "pt_line.pdf", "%PDF";
       "-dsvg", "pt_line.svg", "<?xml";
       "-depsc", "pt_line.eps", "%!PS"};
pass = 0;
for k = 1:rows (fmt)
  print (fmt{k,1}, fmt{k,2});
  fid = fopen (fmt{k,2}, "r"); head = fread (fid, 5, "char=>char")'; fclose (fid);
  d = dir (fmt{k,2});
  ok = strncmp (head, fmt{k,3}, numel (fmt{k,3})) && d.bytes > 2000;
  verdict = {"FAIL", "PASS"}{ok + 1};
  printf ("%-8s %-14s %7d bytes  %s\n", fmt{k,1}, fmt{k,2}, d.bytes, verdict);
  pass += ok;
endfor
printf ("%d of %d passed\n", pass, rows (fmt));
close all;
