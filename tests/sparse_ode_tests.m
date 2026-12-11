## sparse_ode_tests: what SuiteSparse and SUNDIALS add.  Writes results2.txt.
function sparse_ode_tests ()
  fid = fopen ("results2.txt", "w");
  t = {@t_umfpack, @t_cholmod, @t_spqr, @t_lu, @t_ode15s, @t_ode15s_sparse, ...
       @t_ode15i, @t_decic};
  names = {"sparse A\\b (UMFPACK)", "sparse chol (CHOLMOD)", "sparse qr (SPQR)", ...
           "sparse lu (UMFPACK)", "ode15s, Van der Pol mu=1000", ...
           "ode15s, sparse Jacobian (KLU)", "ode15i, Robertson", "decic"};
  np = 0;
  for k = 1:numel (t)
    tic;
    try
      [ok, info] = t{k} ();
    catch err
      ok = false; info = ["error: " err.message];
    end
    s = sprintf ("%d %s  %s  %.2f s\n    %s\n", k, ifelse (ok, "PASS", "FAIL"), names{k}, toc, info);
    printf ("%s", s); fprintf (fid, "%s", s);
    np += ok;
  end
  s = sprintf ("\n%d of %d passed\n", np, numel (t));
  printf ("%s", s); fprintf (fid, "%s", s);
  fclose (fid);
end

function r = ifelse (c, a, b)
  if (c) r = a; else r = b; end
end

function A = poisson (n)
  e = ones (n, 1);
  T = spdiags ([-e 2*e -e], -1:1, n, n);
  A = kron (speye (n), T) + kron (T, speye (n));
end

function [ok, info] = t_umfpack ()
  A = poisson (60);                       # 3600 x 3600, unsymmetric pivot path
  A(1,2) = A(1,2) + 0.5;
  x0 = (1:rows (A))' / rows (A);
  b = A * x0;
  x = A \ b;
  e = norm (x - x0) / norm (x0);
  ok = e < 1e-10;
  info = sprintf ("n = %d, nnz = %d, relative error %.1e", rows (A), nnz (A), e);
end

function [ok, info] = t_cholmod ()
  A = poisson (60);
  R = chol (A);
  e = norm (R' * R - A, 1) / norm (A, 1);
  ok = e < 1e-12 && issparse (R);
  info = sprintf ("nnz(R) = %d, residual %.1e", nnz (R), e);
end

function [ok, info] = t_spqr ()
  A = sprandn (400, 300, 0.02) + [speye(300); sparse(100, 300)];
  b = A * ones (300, 1);
  x = A \ b;                              # least squares through SPQR
  e = norm (x - ones (300, 1));
  [~, R] = qr (A, 0);
  ok = e < 1e-8 && issparse (R);
  info = sprintf ("least-squares error %.1e", e);
end

function [ok, info] = t_lu ()
  A = poisson (40);
  A(5,7) = 3;
  [L, U, P, Q] = lu (A);
  e = norm (P*A*Q - L*U, 1) / norm (A, 1);
  ok = e < 1e-12;
  info = sprintf ("residual %.1e", e);
end

function [ok, info] = t_ode15s ()
  mu = 1000;
  f = @(t, y) [y(2); mu*(1 - y(1)^2)*y(2) - y(1)];
  [t, y] = ode15s (f, [0 3000], [2; 0], odeset ("InitialStep", 1e-6));
  ok = abs (y(end,1) + 1.5) < 0.6 && numel (t) < 2000;
  info = sprintf ("%d steps, y1(3000) = %.4f", numel (t), y(end,1));
end

function [ok, info] = t_ode15s_sparse ()
  n = 200;                                # heat equation, method of lines
  e = ones (n, 1);
  J = spdiags ([e -2*e e], -1:1, n, n) * (n+1)^2;
  x = (1:n)' / (n+1);
  opt = odeset ("Jacobian", J, "RelTol", 1e-6, "AbsTol", 1e-8);
  [t, u] = ode15s (@(t, u) J*u, [0 0.1], sin (pi*x), opt);
  exact = exp (-pi^2 * 0.1) * sin (pi*x);
  e = max (abs (u(end,:)' - exact));
  ok = e < 1e-3;
  info = sprintf ("%d steps, max error %.1e", numel (t), e);
end

function [ok, info] = t_ode15i ()
  ## Robertson's chemical reactions as an implicit DAE.
  f = @(t, y, yp) [yp(1) + 0.04*y(1) - 1e4*y(2)*y(3);
                   yp(2) - 0.04*y(1) + 1e4*y(2)*y(3) + 3e7*y(2)^2;
                   y(1) + y(2) + y(3) - 1];
  y0 = [1; 0; 0];
  yp0 = [-0.04; 0.04; 0];
  opt = odeset ("RelTol", 1e-4, "AbsTol", [1e-6 1e-10 1e-6]);
  [t, y] = ode15i (f, [0 40], y0, yp0, opt);
  ok = abs (sum (y(end,:)) - 1) < 1e-6 && abs (y(end,1) - 0.7158) < 2e-3;
  info = sprintf ("%d steps, y(40) = [%.4f %.3e %.4f]", numel (t), y(end,:));
end

function [ok, info] = t_decic ()
  f = @(t, y, yp) [yp(1) + y(1) - y(2); y(1) + y(2) - 2];
  [y0, yp0] = decic (f, 0, [1; 0], [1; 0], [0; 0], [0; 0]);
  r = f (0, y0, yp0);
  ok = norm (r) < 1e-8;
  info = sprintf ("y0 = [%.3f %.3f], yp0 = [%.3f %.3f], residual %.1e", y0, yp0, norm (r));
end
