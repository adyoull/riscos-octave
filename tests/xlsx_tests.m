## xlsx / ods through the io package (RISC OS)
d = fileparts (mfilename ("fullpath")); cd (d);
out = fopen ("xlres.txt", "w");
function say (out, varargin)
  s = sprintf (varargin{:}); fputs (out, s); fputs (stdout, s);
end
pkg load io
try
  [n, t, r] = xlsread ("excel1.xlsx", "Data");
  say (out, "read excel1 Data: %d x %d numbers, first %s %g %g\n", rows (n), columns (n), t{2,1}, n(1,1), n(1,2));
  [n2, t2] = xlsread ("excel1.xlsx", "Notes");
  say (out, "read excel1 Notes: %s, %g\n", t2{1}, n2(end));
catch e
  say (out, "xlsread excel1 FAILED: %s\n", e.message);
end
try
  ## riscos11: no extension, sheet name in another case, and no Java started
  n3 = xlsread ("excel1", "data");
  say (out, "no extension, lower-case sheet: %d\n", isequal (n3, n));
  if (exist ("__java_running__", "builtin") == 5)
    say (out, "Java started by io: %d\n", __java_running__ ());
  endif
catch e
  say (out, "xlsread excel1 data FAILED: %s\n", e.message);
end
try
  A = magic (4);
  xlswrite ("out1.xlsx", A);
  B = xlsread ("out1.xlsx");
  say (out, "xlswrite/xlsread round trip: %d\n", isequal (A, B));
  xlswrite ("out1.xlsx", {"name", "value"; "pi", pi}, "Sheet2");
  [~, ~, r] = xlsread ("out1.xlsx", "Sheet2");
  say (out, "second sheet: %s %s %s %.4f\n", r{1,1}, r{1,2}, r{2,1}, r{2,2});
  [~, sh] = xlsfinfo ("out1.xlsx");
  say (out, "sheets: %s\n", strjoin (sh(:,1)', ", "));
catch e
  say (out, "xlswrite FAILED: %s\n", e.message);
end
try
  odswrite ("out2.ods", [1 2; 3 4]);
  C = odsread ("out2.ods");
  say (out, "ods round trip: %d\n", isequal (C, [1 2; 3 4]));
catch e
  say (out, "ods FAILED: %s\n", e.message);
end
say (out, "done\n");
fclose (out);
