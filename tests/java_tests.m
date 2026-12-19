## Java through JDKLink (needs !OpenJDK 25.0.5-riscos1.2 or later)
d = fileparts (mfilename ("fullpath")); cd (d);
printf ("usejava jvm: %d\n", usejava ("jvm"));
try
  tic;
  a = javaObject ("java.util.ArrayList");
  printf ("first call (Java start): %.1f s\n", toc);
  a.add ("one"); a.add ("two");
  printf ("ArrayList size %d, first %s\n", a.size (), char (a.get (0)));
  printf ("Math.sqrt(2) = %.6f\n", javaMethod ("sqrt", "java.lang.Math", 2));
  s = javaObject ("java.lang.String", "hello java");
  printf ("upper: %s\n", char (s.toUpperCase ()));
  x = javaArray ("java.lang.Double", 3);
  printf ("javaArray length %d\n", javaMethod ("getLength", "java.lang.reflect.Array", x));
  m = javaMethod ("valueOf", "java.lang.Double", 3.5);
  printf ("Double.valueOf comes back as %s %g\n", class (m), m);
  h = javaObject ("java.util.HashMap");
  h.put ("pi", pi); h.put ("e", e);
  printf ("HashMap: %d keys, pi = %.5f\n", h.size (), h.get ("pi"));
  printf ("java.version %s\n", javaMethod ("getProperty", "java.lang.System", "java.version"));
  try
    javaMethod ("parseInt", "java.lang.Integer", "notanumber");
    printf ("no exception?\n");
  catch e
    printf ("exception caught: %s\n", strtok (e.message, sprintf ("\n")));
  end
  tic; for i = 1:200, javaMethod ("abs", "java.lang.Math", -i); end
  printf ("200 calls: %.2f s\n", toc);
  tic; javaMethod ("sleep", "java.lang.Thread", 3000);
  printf ("Thread.sleep(3000): %.2f s\n", toc);
catch e
  printf ("JAVA FAILED: %s\n", e.message);
end
printf ("java_tests done\n");
