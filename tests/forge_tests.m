## forge_tests: the bundled Octave Forge packages and jsonencode.
pass = 0; total = 0;
function r = check (name, f)
  try
    v = f ();
    printf ("PASS  %-30s %s\n", name, v); r = 1;
  catch e
    printf ("FAIL  %-30s %s\n", name, e.message); r = 0;
  end_try_catch
endfunction
printf ("%d packages installed\n", numel (pkg ("list")));
for p = {"signal", "control", "io", "struct", "statistics", "optim", "image", "datatypes"}
  try
    pkg ("load", p{1}); printf ("loaded %s\n", p{1});
  catch e
    printf ("LOAD FAILED %s: %s\n", p{1}, e.message);
  end_try_catch
endfor
t = {
 "jsonencode / jsondecode",  @() jsonencode (jsondecode ('{"a":[1,2,3],"b":"x"}'));
 "signal: upfirdn",          @() mat2str (upfirdn ([1 2 3], 1, 2));
 "signal: butter + filtfilt",@() sprintf ("%.4f", sum (filtfilt (butter (4, 0.2), 1, ones (1, 50))));
 "control: tf + dcgain",     @() sprintf ("%.3f", dcgain (tf (1, [1 3 2])));
 "control: lqr (SLICOT)",    @() mat2str (round (lqr ([0 1; 0 0], [0; 1], eye (2), 1) * 1e3) / 1e3);
 "io: csvexplode",           @() class (csvexplode ("1,2,3"));
 "struct: fields2cell",      @() num2str (numel (fields2cell (struct ("a", 1, "b", 2), {"a"; "b"})));
 "statistics: normfit",      @() sprintf ("%.3f", normfit ([1 2 3 4 5]));
 "statistics: fitcknn",      @() class (fitcknn ([1;2;3;4], [0;0;1;1]));
 "optim: lsqnonlin",         @() sprintf ("%.4f", lsqnonlin (@(x) x.^2 - 2, 1));
 "image: imerode",           @() mat2str (imerode ([0 1 1 1 0], [1 1 1]));
 "image: bwlabel",           @() num2str (max (bwlabel (logical ([1 1 0 1 0 1]))(:)));
 "datatypes: table",         @() class (table ([1;2], {"a";"b"}));
 "datatypes: datetime",      @() char (datetime (2026, 12, 12));
};
for k = 1:rows (t)
  pass += check (t{k,1}, t{k,2}); total++;
endfor
printf ("\n%d of %d passed\n", pass, total);
