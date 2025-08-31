#!/bin/sh

save_usrlib="$(cd /usr/lib; ls ld-linux*[^g])
             libc.so.6
             libthread_db.so.1
             libquadmath.so.0.0.0
             $(basename $(find /usr/lib -type f -name libstdc++.so\*))
             libitm.so.1.0.0
             $(basename $(find /usr/lib -type f -name libatomic.so\*))"

cd /usr/lib
for LIB in $save_usrlib; do
  objcopy --only-keep-debug --compress-debug-sections=zlib $LIB $LIB.dbg
  cp $LIB /tmp/$LIB
  strip --strip-unneeded /tmp/$LIB
  objcopy --add-gnu-debuglink=$LIB.dbg /tmp/$LIB
  install -vm755 /tmp/$LIB /usr/lib
  rm /tmp/$LIB
done

online_usrbin="bash find strip"
online_usrlib="$(basename $(find /usr/lib -type f -name libbfd-2.\*.so))
               libsframe.so.1.0.0
               $(basename $(find /usr/lib -type f -name libhistory.so.\*))
               $(basename $(find /usr/lib -type f -name libncursesw.so.\*))
               libm.so.6
               $(basename $(find /usr/lib -type f -name libreadline.so.\*))
               $(basename $(find /usr/lib -type f -name libz.so.\*))
               $(basename $(find /usr/lib -type f -name libzstd.so.\*))
               $(cd /usr/lib; find libnss*.so* -type f)"

for BIN in $online_usrbin; do
  cp /usr/bin/$BIN /tmp/$BIN
  strip --strip-unneeded /tmp/$BIN
  install -vm755 /tmp/$BIN /usr/bin
  rm /tmp/$BIN
done

for LIB in $online_usrlib; do
  cp /usr/lib/$LIB /tmp/$LIB
  strip --strip-unneeded /tmp/$LIB
  install -vm755 /tmp/$LIB /usr/lib
  rm /tmp/$LIB
done

for i in $(find /usr/lib -type f -name \*.so* ! -name \*dbg) \
         $(find /usr/lib -type f -name \*.a) \
         $(find /usr/{bin,sbin,libexec} -type f); do
  case "$online_usrbin $online_usrlib $save_usrlib" in
    *$(basename $i)* )
      ;;
    * ) strip --strip-unneeded $i
      ;;
  esac
done

unset BIN LIB save_usrlib online_usrbin online_usrlib
