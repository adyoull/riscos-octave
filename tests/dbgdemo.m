function y = dbgdemo (x)
  ## A small function to try the debugger on.
  a = x * 2;
  b = a + 1;
  c = struct ("total", a + b, "parts", {{a, b}});
  y = a * b;
endfunction
