## Polynom: a small value class for the classdef test in engine_tests.m.
classdef Polynom
  properties
    coef = 0;                  % highest power first, as polyval
  end
  methods
    function obj = Polynom (c)
      if (nargin > 0)
        obj.coef = c;
      end
    end
    function y = eval (obj, x)
      y = polyval (obj.coef, x);
    end
    function r = roots (obj)
      r = roots (obj.coef);
    end
    function c = mtimes (a, b)
      c = Polynom (conv (a.coef, b.coef));
    end
    function disp (obj)
      printf ("  Polynom: %s\n", mat2str (obj.coef));
    end
  end
end
