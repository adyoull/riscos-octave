## HDF5, MATLAB v7.3 .mat, audio files (needs m73.mat and tone.wav alongside)
x = magic (4); s.a = 1; s.b = "text"; c = {1, "two"};
save ("-hdf5", "t9.h5", "x", "s", "c");
clear x s c
load ("t9.h5");
printf ("hdf5 round trip: %d %s %s\n", isequal (x, magic (4)), s.b, c{2});
m = load ("m73.mat");
printf ("v7.3: A = [%s], size %s; v = [%s]\n", num2str (m.A(:)'), mat2str (size (m.A)), num2str (m.v(:)'));
[y, fs] = audioread ("tone.wav");
printf ("audioread: %d samples at %d Hz, peak %.3f\n", numel (y), fs, max (abs (y)));
audiowrite ("out9.wav", y(:, 1) * 0.5, fs);
i = audioinfo ("out9.wav");
printf ("audiowrite: %d samples, %d Hz, %d bits\n", i.TotalSamples, i.SampleRate, i.BitsPerSample);
d = audiodevinfo ();
printf ("audio devices: %d out, %d in\n", numel (d.output), numel (d.input));
f = __octave_config_info__ ("build_features");
printf ("features: CURL %d HDF5 %d SNDFILE %d PORTAUDIO %d\n", f.CURL, f.HDF5, f.SNDFILE, f.PORTAUDIO);
