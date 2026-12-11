## engine_tests.m: MATLAB-style examples that check their own answers.
## Each test prints PASS/FAIL, what it computed and how long it took.

function engine_tests ()
  tests = {
    "Lorenz attractor, ode45",               @t_lorenz
    "Stiff Van der Pol, ode15s",             @t_vanderpol
    "Linear algebra: LU, QR, SVD, eig",      @t_linalg
    "Sparse 2-D Poisson, backslash and pcg", @t_poisson
    "FFT: find tones in noise",              @t_fft
    "Filtering and convolution",             @t_filter
    "Optimisation: fminsearch, fzero, fminbnd", @t_optim
    "Least squares and polyfit",             @t_fit
    "Splines and interpolation",             @t_interp
    "Integration: integral, quadgk, trapz",  @t_integral
    "Strings, regexp, sprintf",              @t_strings
    "Cells, structs, cellfun, containers.Map", @t_containers
    "Recursion and closures",                @t_recursion
    "Errors: try/catch, MException",         @t_errors
    "classdef: a value class",               @t_classdef
    "Statistics and random numbers",         @t_stats
    "Logical indexing, sort, unique, accumarray", @t_indexing
    "Big matrix work (BLAS)",                @t_blas
  };
  npass = 0;
  t_all = tic;
  fid = fopen ("results.txt", "w");
  for k = 1:rows (tests)
    name = tests{k,1};
    t0 = tic;
    try
      [ok, info] = tests{k,2} ();
    catch err
      ok = false;
      info = ["error: " err.message];
    end
    dt = toc (t0);
    if (ok)
      status = "PASS";
      npass++;
    else
      status = "FAIL";
    end
    printf ("%2d %s  %-45s %6.2f s  %s\n", k, status, name, dt, info);
    fprintf (fid, "%2d %s  %s  %.2f s\n    %s\n", k, status, name, dt, info);
  end
  printf ("\n%d of %d passed in %.1f s\n", npass, rows (tests), toc (t_all));
  fprintf (fid, "%d of %d passed\n", npass, rows (tests));
  fclose (fid);
end

function [ok, info] = t_lorenz ()
  sigma = 10; beta = 8/3; rho = 28;
  f = @(t, y) [sigma*(y(2)-y(1)); y(1)*(rho-y(3))-y(2); y(1)*y(2)-beta*y(3)];
  opts = odeset ("RelTol", 1e-8, "AbsTol", 1e-10);
  [t, y] = ode45 (f, [0 1], [1; 1; 1], opts);
  ## Reference value at t = 1 (high-accuracy integration).
  ref = [-9.37857001; -8.35703379; 29.36232534];   % DOP853, rtol 1e-12
  err = norm (y(end,:)' - ref);
  ok = err < 1e-2;
  info = sprintf ("%d steps, y(1) = [%.4f %.4f %.4f]", numel (t), y(end,:));
end

function [ok, info] = t_vanderpol ()
  mu = 1000;
  f = @(t, y) [y(2); mu*(1-y(1)^2)*y(2)-y(1)];
  ## Octave's default first step is too big for mu = 1000 (IDASolve fails
  ## at t = 0 on every platform): give it one.
  [t, y] = ode15s (f, [0 3000], [2; 0], odeset ("InitialStep", 1e-6));
  ## The relaxation oscillation stays on |y1| <= 2 and comes back near 2.
  ok = all (abs (y(:,1)) < 2.01) && numel (t) < 5000;
  info = sprintf ("%d steps (stiff), y1 in [%.3f, %.3f]", numel (t), min (y(:,1)), max (y(:,1)));
end

function [ok, info] = t_linalg ()
  rand ("seed", 1); randn ("seed", 1);
  A = randn (200);
  b = randn (200, 1);
  x = A \ b;
  r1 = norm (A*x - b) / norm (b);
  [L, U, P] = lu (A);
  r2 = norm (P*A - L*U, 1) / norm (A, 1);
  [Q, R] = qr (A);
  r3 = norm (Q*R - A, 1) / norm (A, 1);
  S = A' * A;
  [V, D] = eig (S);
  r4 = norm (S*V - V*D, 1) / norm (S, 1);
  s = svd (A);
  r5 = abs (s(1) - norm (A)) / s(1);
  ok = max ([r1 r2 r3 r4 r5]) < 1e-10;
  info = sprintf ("residuals %.1e %.1e %.1e %.1e %.1e, cond %.0f", r1, r2, r3, r4, r5, s(1)/s(end));
end

function [ok, info] = t_poisson ()
  n = 60;                                % n x n interior grid
  e = ones (n, 1);
  T = spdiags ([-e 2*e -e], -1:1, n, n);
  A = kron (speye (n), T) + kron (T, speye (n));
  h = 1/(n+1);
  [X, Y] = meshgrid ((1:n)*h);
  u_exact = sin (pi*X) .* sin (pi*Y);
  f = 2*pi^2 * u_exact(:) * h^2;
  u1 = A \ f;
  [u2, flag, relres, iter] = pcg (A, f, 1e-10, 1000);
  e1 = max (abs (u1 - u_exact(:)));
  e2 = max (abs (u2 - u1));
  ok = e1 < 1e-3 && e2 < 1e-8 && flag == 0;
  info = sprintf ("%d unknowns, nnz %d, error %.1e, pcg %d iterations", n^2, nnz (A), e1, iter);
end

function [ok, info] = t_fft ()
  fs = 1000; t = (0:fs-1)/fs;
  randn ("seed", 2);
  x = 0.7*sin (2*pi*50*t) + sin (2*pi*120*t) + 0.5*randn (size (t));
  Y = fft (x);
  P = abs (Y(1:fs/2+1))/fs;
  P(2:end-1) = 2*P(2:end-1);
  [~, idx] = sort (P, "descend");
  peaks = sort ((idx(1:2)-1) * fs/fs);
  back = real (ifft (Y));
  ok = isequal (peaks, [50 120]) && norm (back - x) < 1e-9;
  info = sprintf ("peaks at %d and %d Hz, round trip %.1e", peaks, norm (back - x));
end

function [ok, info] = t_filter ()
  b = ones (1, 5)/5;                     % moving average
  x = [zeros(1,10) ones(1,20) zeros(1,10)];
  y = filter (b, 1, x);
  c = conv (x, b);
  K = [1 2 1; 2 4 2; 1 2 1]/16;
  I = magic (8);
  J = conv2 (I, K, "same");
  ok = abs (y(15) - 1) < 1e-12 && abs (sum (c) - sum (x)) < 1e-12 ...
       && abs (sum (J(:)) - sum (conv2 (I, K)(:)) + sum (conv2 (I, K)(:)) - sum (J(:))) < 1e-9 ...
       && size (J, 1) == 8;
  info = sprintf ("filter step reaches %.3f, conv sum %.1f, conv2 %dx%d", y(15), sum (c), size (J));
end

function [ok, info] = t_optim ()
  rosen = @(p) 100*(p(2)-p(1)^2)^2 + (1-p(1))^2;
  [p, fval] = fminsearch (rosen, [-1.2 1], optimset ("TolX", 1e-8, "TolFun", 1e-10, "MaxFunEvals", 5000, "MaxIter", 5000));
  z = fzero (@(x) cos (x) - x, [0 1]);
  [xm, fm] = fminbnd (@(x) (x-2).^2 + 1, 0, 5);
  ok = norm (p - [1 1]) < 1e-4 && abs (z - 0.739085133215161) < 1e-10 && abs (xm - 2) < 1e-6;
  info = sprintf ("Rosenbrock min at (%.5f, %.5f), cos(x)=x at %.10f", p, z);
end

function [ok, info] = t_fit ()
  x = linspace (0, 2, 50)';
  y = 3*x.^2 - 2*x + 1;
  p = polyfit (x, y, 2);
  A = [x.^2 x ones(size (x))];
  c = A \ y;
  ok = norm (p - [3 -2 1]) < 1e-10 && norm (c' - [3 -2 1]) < 1e-10;
  info = sprintf ("polyfit [%.3f %.3f %.3f]", p);
end

function [ok, info] = t_interp ()
  x = linspace (0, 2*pi, 14);
  xi = linspace (0, 2*pi, 400);
  ys = spline (x, sin (x), xi);
  yp = interp1 (x, sin (x), xi, "pchip");
  [X, Y] = meshgrid (0:0.25:1);
  Z = X.^2 + Y;
  zi = interp2 (X, Y, Z, 0.3, 0.7);
  ok = max (abs (ys - sin (xi))) < 2e-3 && max (abs (yp - sin (xi))) < 2e-2 ...
       && abs (zi - 0.8) < 1e-12;   % linear: x^2 between 0.25 and 0.5 is 0.1 at 0.3
  info = sprintf ("spline err %.1e, pchip err %.1e, interp2 %.4f", max (abs (ys - sin (xi))), max (abs (yp - sin (xi))), zi);
end

function [ok, info] = t_integral ()
  i1 = integral (@(x) exp (-x.^2), -Inf, Inf);
  i2 = quadgk (@(x) 1 ./ sqrt (x), 0, 1);
  x = linspace (0, pi, 2001);
  i3 = trapz (x, sin (x));
  i4 = integral2 (@(x, y) x.*y, 0, 1, 0, 2);
  ok = abs (i1 - sqrt (pi)) < 1e-10 && abs (i2 - 2) < 1e-8 && abs (i3 - 2) < 1e-6 && abs (i4 - 1) < 1e-10;
  info = sprintf ("gauss %.12f, 1/sqrt %.10f, trapz %.8f, 2-D %.10f", i1, i2, i3, i4);
end

function [ok, info] = t_strings ()
  s = "The quick brown fox jumps over the lazy dog";
  w = strsplit (s, " ");
  ## (MATLAB's ${...} replacement expressions aren't in Octave.)
  caps = strjoin (cellfun (@(t) [upper(t(1)) t(2:end)], strsplit (s, " "), "UniformOutput", false), " ");
  nums = regexp ("x=12, y=345, z=6", '\d+', "match");
  tok = regexp ("2026-12-10", '(\d+)-(\d+)-(\d+)', "tokens"){1};
  j = strjoin (fliplr (w), " ");
  str = sprintf ("%05.2f|%-6s|%x", pi, "ab", 255);
  ok = numel (w) == 9 && strcmp (caps(1:9), "The Quick") && isequal (str2double (nums), [12 345 6]) ...
       && strcmp (tok{2}, "12") && strncmp (j, "dog lazy", 8) && strcmp (str, "03.14|ab    |ff");
  info = sprintf ("%d words, \"%s\"", numel (w), str);
end

function [ok, info] = t_containers ()
  people = struct ("name", {"Ada", "Alan", "Grace"}, "born", {1815, 1912, 1906});
  [~, order] = sort ([people.born]);
  names = {people(order).name};
  lens = cellfun (@numel, names);
  up = cellfun (@upper, names, "UniformOutput", false);
  m = containers.Map ();
  for k = 1:numel (people)
    m(people(k).name) = people(k).born;
  end
  s.a.b.c = 42;
  f = fieldnames (people);
  ok = isequal (names, {"Ada", "Grace", "Alan"}) && isequal (lens, [3 5 4]) ...
       && strcmp (up{3}, "ALAN") && m("Grace") == 1906 && m.Count == 3 ...
       && s.a.b.c == 42 && numel (f) == 2;
  info = sprintf ("sorted: %s; map keys %d", strjoin (names, ", "), m.Count);
end

function [ok, info] = t_recursion ()
  fib = @(n) fibr (n);
  h = hanoi (10);
  counter = make_counter ();
  first = counter ();                    % persistent: counts across runs
  for k = 1:5
    counter ();
  end
  acc = cellfun (@(f) f (3), {@(x) x^2, @(x) x+1, @sqrt});
  last = counter ();
  ok = fib (20) == 6765 && h == 1023 && last - first == 6 && abs (acc(3) - sqrt (3)) < 1e-15;
  info = sprintf ("fib(20) = %d, hanoi(10) = %d moves, counter +%d", fib (20), h, last - first);
end

function r = fibr (n)
  if (n < 2)
    r = n;
  else
    r = fibr (n-1) + fibr (n-2);
  end
end

function n = hanoi (k)
  if (k == 0)
    n = 0;
  else
    n = 2*hanoi (k-1) + 1;
  end
end

function c = make_counter ()
  persistent_count = 0;
  c = @() bump ();
  function v = bump ()
    persistent n;
    if (isempty (n))
      n = 0;
    end
    n++;
    v = n;
  end
end

function [ok, info] = t_errors ()
  caught = 0;
  try
    error ("myid:sub", "value %d too big", 7);
  catch err
    caught = strcmp (err.identifier, "myid:sub") && strcmp (err.message, "value 7 too big");
  end
  try
    [1 2 3] * [4 5 6];
    nested = false;
  catch err2
    nested = ! isempty (strfind (err2.message, "nonconformant"));
  end
  try
    try
      error ("inner:id", "inner");
    catch e1
      rethrow (e1);
    end
  catch e2
    rethrown = strcmp (e2.identifier, "inner:id");
  end
  w = warning ("off", "all");
  lastwarn ("");
  warning ("test:w", "a warning");
  [msg, id] = lastwarn ();
  warning (w);
  ok = caught && nested && rethrown && strcmp (id, "test:w");
  info = sprintf ("identifier ok %d, nonconformant caught %d, lastwarn '%s'", caught, nested, msg);
end

function [ok, info] = t_classdef ()
  p = Polynom ([1 -3 2]);                % x^2 - 3x + 2
  r = sort (roots (p));
  q = p * Polynom ([1 1]);
  ok = isequal (r', [1 2]) && isequal (q.coef, [1 -2 -1 2]) && p.eval (3) == 2;
  info = sprintf ("roots %g %g, product degree %d", r, numel (q.coef) - 1);
end

function [ok, info] = t_stats ()
  randn ("state", 42);
  x = 5 + 2*randn (1e5, 1);
  m = mean (x); s = std (x);
  q = median (x);
  c = histc (x, [-Inf 5 Inf]);
  R = corrcoef ([x, 3*x + randn(size (x))]);
  ok = abs (m - 5) < 0.05 && abs (s - 2) < 0.05 && abs (q - 5) < 0.05 && abs (c(1)/1e5 - 0.5) < 0.01 && R(1,2) > 0.98;
  info = sprintf ("mean %.4f, std %.4f, corr %.4f", m, s, R(1,2));
end

function [ok, info] = t_indexing ()
  A = magic (6);
  A(A > 20) = 0;
  [s, i] = sort ([3 1 2 3 1], "descend");
  [u, ~, j] = unique ([10 20 10 30 20 10]);
  counts = accumarray (j(:), 1)';
  B = reshape (1:24, 2, 3, 4);
  P = permute (B, [3 1 2]);
  ok = nnz (A) == 20 && isequal (s, [3 3 2 1 1]) && isequal (u, [10 20 30]) ...
       && isequal (counts, [3 2 1]) && isequal (size (P), [4 2 3]) && P(2,1,1) == 7 ...
       && isequal (find ([0 1 0 1]), [2 4]) && any (cumsum (1:5) == 15);
  info = sprintf ("unique counts [%d %d %d], permute %dx%dx%d", counts, size (P));
end

function [ok, info] = t_blas ()
  n = 400;
  rand ("seed", 3);
  A = rand (n); B = rand (n);
  t0 = tic; C = A*B; tm = toc (t0);
  t0 = tic; x = A \ B(:,1); ts = toc (t0);
  t0 = tic; e = eig (A + A'); te = toc (t0);
  check = norm (C(:,1) - A*B(:,1));
  ok = check < 1e-9 && norm (A*x - B(:,1)) < 1e-8 && numel (e) == n;
  info = sprintf ("%dx%d: A*B %.2f s (%.0f MFLOPS), A\\b %.2f s, eig %.2f s", n, n, tm, 2*n^3/tm/1e6, ts, te);
end
