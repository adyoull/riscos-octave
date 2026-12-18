## Network: audio devices, build features, http and https (AcornSSL), JSON from webread, urlwrite
d = audiodevinfo ();
printf ("audio devices: %d out, %d in\n", numel (d.output), numel (d.input));
for k = 1:numel (d.output)
  printf ("  out %d: %s\n", d.output(k).ID, d.output(k).Name);
end
f = __octave_config_info__ ("build_features");
printf ("features: CURL %d HDF5 %d SNDFILE %d PORTAUDIO %d\n", f.CURL, f.HDF5, f.SNDFILE, f.PORTAUDIO);
try
  s = urlread ("http://example.com/");
  printf ("http: %d bytes, title %s\n", numel (s), regexp (s, "<title>(.*?)</title>", "tokens", "once"){1});
catch e
  printf ("http failed: %s\n", e.message);
end
try
  tic; s = urlread ("https://www.riscosopen.org/"); t = toc;
  printf ("https: %d bytes in %.1f s\n", numel (s), t);
catch e
  printf ("https failed: %s\n", e.message);
end
try
  j = jsondecode (webread ("https://api.github.com/repos/adyoull/riscos-octave"));
  printf ("webread JSON: %s, %d stars\n", j.full_name, j.stargazers_count);
catch e
  printf ("webread failed: %s\n", e.message);
end
try
  [f, ok] = urlwrite ("http://example.com/", "uw9.html");
  d = dir (f);
  printf ("urlwrite http: ok %d, %d bytes\n", ok, d.bytes);
catch e
  printf ("urlwrite failed: %s\n", e.message);
end
