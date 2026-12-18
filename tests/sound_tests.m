## Sound: a tone with sound, audioplayer + playblocking, soundsc
fs = 22050; t = (0:fs-1) / fs;
y = 0.3 * sin (2 * pi * 440 * t);
tic; sound (y, fs); printf ("sound: returned after %.2f s\n", toc);
p = audioplayer (0.3 * sin (2 * pi * 660 * t), fs);
tic; playblocking (p); printf ("playblocking: %.2f s\n", toc);
tic; soundsc (y, fs); printf ("soundsc: returned after %.2f s\n", toc);
