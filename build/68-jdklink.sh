#!/bin/bash
# 68-jdklink.sh: libjdklink.so, Octave's Java link (from the RISC OS OpenJDK
# port, riscos-openjdk tag v25.0.5-riscos1.2, port/jdklink). It takes libjvm's
# place: each JNI call goes to !OpenJDK's OpenJDKLink task over a loopback
# socket, so Octave needs no Java VM of its own and still starts without
# !OpenJDK. GPL 2 with the Classpath Exception. Also installs the JNI headers.
set -e
. "$(dirname "$0")/env.sh"
J=$SRC/riscos-openjdk/port/jdklink
B=$W/build-jdklink; mkdir -p $B
cp $REPO/third_party/jni/jni.h $REPO/third_party/jni/jni_md.h $SYS/include/
cp $J/jdklink.h $SYS/include/
$CC -O2 -fPIC -Wall -Wextra -Wno-unused-parameter -I$SYS/include -c $J/jdklink.c -o $B/jdklink.o
$CC -shared -nodefaultlibs -Wl,-soname,libjdklink.so -Wl,--hash-style=sysv \
  -o $B/libjdklink.so $B/jdklink.o -lgcc
mkdir -p $W/out/lib
cp $B/libjdklink.so $SYS/lib/libjdklink.so
cp $B/libjdklink.so $W/out/lib/libjdklink.so
# octave.jar (org.octave.*): Java 11 class files, built on the host
rm -rf $B/classes && mkdir -p $B/classes
javac --release 11 -Xlint:-options -d $B/classes $SRC/octave/scripts/java/org/octave/*.java
(cd $B/classes && jar cf $W/out/octave.jar org)
echo "libjdklink.so and octave.jar done"
