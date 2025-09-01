#!/bin/sh

PROCS="-j$(nproc)"
SOURCES=/sources
BUILD=/run/build
EXTRA_PRE_CONFIGURE_COMMANDS=
EXTRA_PRE_MAKE_COMMANDS=
EXTRA_PRE_INSTALL_COMMANDS=
EXTRA_POST_INSTALL_COMMANDS=
EXTRA_MAKE_ARGS=
EXTRA_MAKE_INSTALL_ARGS=
EXTRA_CFLAGS=
EXTRA_CXXFLAGS=

run_command() {
  echo "$@" > run$$cmd.sh
  . ./run$$cmd.sh
}

build_package() {
  pkg=$1
  shift 1
  args=$@
  src=$(ls -d $SOURCES/$pkg*)
  echo "Building $pkg from $src"
  test -z $src && { echo "Source directory for $pkg doesn't exist"; exit 1; }
  rm -rf $BUILD && mkdir -pv $BUILD && pushd $BUILD \
  && run_command $EXTRA_PRE_CONFIGURE_COMMANDS \
  && $src/configure $args \
  && run_command $EXTRA_PRE_MAKE_COMMANDS \
  && make $PROCS $EXTRA_MAKE_ARGS \
  && run_command $EXTRA_PRE_INSTALL_COMMANDS \
  && make $EXTRA_MAKE_INSTALL_ARGS install \
  && run_command $EXTRA_POST_INSTALL_COMMANDS || exit 1
}

build_package_usr() {
  pkg=$1
  shift 1
  args=$@
  build_package $pkg --prefix=/usr $args
}

build_package_usr_nostatic() {
  pkg=$1
  shift 1
  args=$@
  build_package $pkg --prefix=/usr --disable-static $args
}

build_package_usr_nostatic_docdir() {
  pkg=$1
  shift 1
  args=$@
  pkgname=$(basename $(ls -d $SOURCES/$pkg*))
  build_package $pkg --prefix=/usr --disable-static --docdir=/usr/share/doc/$pkgname $args
}


if [ ! -d /usr/share/man/man3 ]; then
  pushd $SOURCES/man-pages* \
  && rm -fv man3/crypt* \
  && make -R GIT=false prefix=/usr install || exit 1
  popd
fi

if [ ! -f /etc/protocols ]; then
  pushd $SOURCES/iana-etc* \
  && cp services protocols /etc || exit 1
  popd
fi

if [ -f /.tmp-glibc ]; then
  touch /etc/ld.so.conf
  sed '/test-installation/s@$(PERL)@echo not running@' -i $SOURCES/glibc*/Makefile
  EXTRA_PRE_CONFIGURE_COMMANDS="echo 'rootsbindir=/usr/sbin' > configparms"
  EXTRA_POST_INSTALL_COMMANDS="make check >/var/log/glibc-check.log 2>&1; echo 'Ran glibc tests'"
  build_package glibc \
    --prefix=/usr \
    --disable-werror \
    --enable-kernel=5.4 \
    --enable-stack-protector=strong \
    --disable-nscd \
    libc_cv_slibdir=/usr/lib
  popd
  sed '/RTLDLIST=/s@/usr@@g' -i /usr/bin/ldd
  localedef -i C -f UTF-8 C.UTF-8
  localedef -i cs_CZ -f UTF-8 cs_CZ.UTF-8
  localedef -i de_DE -f ISO-8859-1 de_DE
  localedef -i de_DE@euro -f ISO-8859-15 de_DE@euro
  localedef -i de_DE -f UTF-8 de_DE.UTF-8
  localedef -i el_GR -f ISO-8859-7 el_GR
  localedef -i en_GB -f ISO-8859-1 en_GB
  localedef -i en_GB -f UTF-8 en_GB.UTF-8
  localedef -i en_HK -f ISO-8859-1 en_HK
  localedef -i en_PH -f ISO-8859-1 en_PH
  localedef -i en_US -f ISO-8859-1 en_US
  localedef -i en_US -f UTF-8 en_US.UTF-8
  localedef -i es_ES -f ISO-8859-15 es_ES@euro
  localedef -i es_MX -f ISO-8859-1 es_MX
  localedef -i fa_IR -f UTF-8 fa_IR
  localedef -i fr_FR -f ISO-8859-1 fr_FR
  localedef -i fr_FR@euro -f ISO-8859-15 fr_FR@euro
  localedef -i fr_FR -f UTF-8 fr_FR.UTF-8
  localedef -i is_IS -f ISO-8859-1 is_IS
  localedef -i is_IS -f UTF-8 is_IS.UTF-8
  localedef -i it_IT -f ISO-8859-1 it_IT
  localedef -i it_IT -f ISO-8859-15 it_IT@euro
  localedef -i it_IT -f UTF-8 it_IT.UTF-8
  localedef -i ja_JP -f EUC-JP ja_JP
  localedef -i ja_JP -f SHIFT_JIS ja_JP.SJIS 2> /dev/null || true
  localedef -i ja_JP -f UTF-8 ja_JP.UTF-8
  localedef -i nl_NL@euro -f ISO-8859-15 nl_NL@euro
  localedef -i ru_RU -f KOI8-R ru_RU.KOI8-R
  localedef -i ru_RU -f UTF-8 ru_RU.UTF-8
  localedef -i se_NO -f UTF-8 se_NO.UTF-8
  localedef -i ta_IN -f UTF-8 ta_IN.UTF-8
  localedef -i tr_TR -f UTF-8 tr_TR.UTF-8
  localedef -i zh_CN -f GB18030 zh_CN.GB18030
  localedef -i zh_HK -f BIG5-HKSCS zh_HK.BIG5-HKSCS
  localedef -i zh_TW -f UTF-8 zh_TW.UTF-8
  cat > /etc/nsswitch.conf << "EOF"
# Begin /etc/nsswitch.conf
passwd: files systemd
group: files systemd
shadow: files systemd
hosts: mymachines resolve [!UNAVAIL=return] files myhostname dns
networks: files
protocols: files
services: files
ethers: files
rpc: files
# End /etc/nsswitch.conf
EOF
  cat > /etc/ld.so.conf << "EOF"
# Begin /etc/ld.so.conf
/usr/local/lib
/opt/lib
# Add an include directory
include /etc/ld.so.conf.d/*.conf

EOF
  mkdir -pv /etc/ld.so.conf.d
  rm -f /.tmp-glibc
fi
EXTRA_PRE_CONFIGURE_COMMANDS=
EXTRA_POST_INSTALL_COMMANDS=

if [ ! -d /usr/share/zoneinfo/posix ]; then
  pushd $SOURCES/tzdata*
  ZONEINFO=/usr/share/zoneinfo
  mkdir -pv $ZONEINFO/{posix,right}
  for tz in etcetera southamerica northamerica europe africa antarctica asia australasia backward; do
    zic -L /dev/null -d $ZONEINFO ${tz}
    zic -L /dev/null -d $ZONEINFO/posix ${tz}
    zic -L leapseconds -d $ZONEINFO/right ${tz}
  done

  cp -v zone.tab zone1970.tab iso3166.tab $ZONEINFO
  zic -d $ZONEINFO -p America/New_York
  unset ZONEINFO tz
  popd
  ln -sfv /usr/share/zoneinfo/Europe/Amsterdam /etc/localtime
fi

if [ ! -L /usr/lib/libz.so ]; then
  build_package_usr zlib
  rm -fv /usr/lib/libz.a
fi

if [ ! -L /usr/lib/libbz2.so ]; then
  pushd $SOURCES/bzip* || exit 1
  test -f Makefile.orig && mv Makefile.orig Makefile
  test -f Makefile.orig || cp Makefile Makefile.orig
  sed -i 's@\(ln -s -f \)$(PREFIX)/bin/@\1@' Makefile
  sed -i "s@(PREFIX)/man@(PREFIX)/share/man@g" Makefile
  make -f Makefile-libbz2_so \
  && make clean \
  && make $PROCS \
  && make PREFIX=/usr install || exit 1
  cp -av libbz2.so.* /usr/lib
  libbz2_so=$(basename $(ls /usr/lib/libbz2.so.1.0.*))
  ln -sv $libbz2_so /usr/lib/libbz2.so
  cp -v bzip2-shared /usr/bin/bzip2
  for i in /usr/bin/{bzcat,bunzip2}; do
    ln -sfv bzip2 $i
  done
  popd
  rm -fv /usr/lib/libbz2.a
fi

if [ -f /.tmp-xz ]; then
  build_package_usr_nostatic_docdir xz
  rm -f /.tmp-xz
fi

if [ ! -L /usr/lib/liblz4.so ]; then
  pushd $SOURCES/lz4* || exit 1
  make BUILD_STATIC=no PREFIX=/usr \
  && make BUILD_STATIC=no PREFIX=/usr install \
  popd
fi

if [ ! -L /usr/lib/libzstd.so ]; then
  pushd $SOURCES/zstd* || exit 1
  make prefix=/usr \
  && make prefix=/usr install \
  popd
  rm -fv /usr/lib/libzstd.a
fi

if [ -f /.tmp-file ]; then
  build_package_usr file
  rm -f /.tmp-file
fi

if [ ! -L /usr/lib/libreadline.so ]; then
  pushd $SOURCES/readline* || exit 1
  sed -i '/MV.*old/d' Makefile.in
  sed -i '/{OLDSUFF}/c:' support/shlib-install
  sed -i 's/-Wl,-rpath,[^ ]*//' support/shobj-conf
  popd
  EXTRA_MAKE_ARGS='SHLIB_LIBS="-lncursesw"'
  build_package_usr_nostatic_docdir readline \
    --with-curses
  EXTRA_POST_INSTALL_COMMANDS="install -v -m644 doc/*.{ps,pdf,html,dvi} /usr/share/doc/readline-8.2.13"
fi
EXTRA_MAKE_ARGS=
EXTRA_POST_INSTALL_COMMANDS=

if [ -f /.tmp-m4 ]; then
  build_package m4 \
    --prefix=/usr
  rm -f /.tmp-m4
fi

if [ ! -x /usr/bin/bc ]; then
  CC=gcc build_package_usr bc -G -O3 -r
fi

if [ ! -L /usr/bin/lex ]; then
  build_package_usr_nostatic_docdir flex
  ln -sv flex /usr/bin/lex
  ln -sv flex.1 /usr/share/man/man1/lex.1
fi

if [ ! -L /usr/bin/tclsh ]; then
  pushd $SOURCES/tcl* || exit 1
  SRCDIR=$(pwd)
  pushd unix
  ./configure --prefix=/usr --mandir=/usr/share/man --disable-rpath \
  && make $PROCS || exit 1
  sed -e "s|$SRCDIR/unix|/usr/lib|" \
      -e "s|$SRCDIR|/usr/include|" \
      -i tclConfig.sh
  sed -e "s|$SRCDIR/unix/pkgs/tdbc1.1.10|/usr/lib/tdbc1.1.10|" \
    -e "s|$SRCDIR/pkgs/tdbc1.1.10/generic|/usr/include|" \
    -e "s|$SRCDIR/pkgs/tdbc1.1.10/library|/usr/lib/tcl8.6|" \
    -e "s|$SRCDIR/pkgs/tdbc1.1.10|/usr/include|" \
    -i pkgs/tdbc1.1.10/tdbcConfig.sh
  sed -e "s|$SRCDIR/unix/pkgs/itcl4.3.2|/usr/lib/itcl4.3.2|" \
    -e "s|$SRCDIR/pkgs/itcl4.3.2/generic|/usr/include|" \
    -e "s|$SRCDIR/pkgs/itcl4.3.2|/usr/include|" \
    -i pkgs/itcl4.3.2/itclConfig.sh
  unset SRCDIR
  make install || exit 1
  chmod -v u+w /usr/lib/libtcl8.6.so
  make install-private-headers
  ln -sfv tclsh8.6 /usr/bin/tclsh
  mv /usr/share/man/man3/{Thread,Tcl_Thread}.3
  popd
  tar -xf ../tcl8.6.16-html.tar.gz --strip-components=1
  mkdir -v -p /usr/share/doc/tcl-8.6.16
  cp -v -r ./html/* /usr/share/doc/tcl-8.6.16
  popd
fi

if [ ! -x /usr/bin/expect ]; then
  python3 -c 'from pty import spawn; spawn(["echo", "ok"])' | grep "ok" || exit 1
  pkgname=$(basename $(ls -d $SOURCES/expect*))
  test -z $pkgname && exit 2
  build_package_usr expect \
    --with-tcl=/usr/lib \
    --enable-shared \
    --disable-rpath \
    --mandir=/usr/share/man \
    --with-tcl-include=/usr/include
  ln -svf $pkgname/lib$pkgname.so /usr/lib
fi

if [ ! -x /usr/bin/dejagnu ]; then
  srcdir=$(ls -d $SOURCES/dejagnu*)
  pkgname=$(basename $srcdir)
  test -z $pkgname && exit 2
  EXTRA_PRE_MAKE_COMMANDS="makeinfo --html --no-split -o doc/dejagnu.html $srcdir/doc/dejagnu.texi; makeinfo --plaintext -o doc/dejagnu.txt $srcdir/doc/dejagnu.texi"
  EXTRA_POST_INSTALL_COMMANDS="install -v -dm755 /usr/share/doc/$pkgname; install -v -m644 doc/dejagnu.{html,txt} /usr/share/doc/$pkgname"
  build_package_usr dejagnu
fi
EXTRA_PRE_MAKE_COMMANDS=
EXTRA_POST_INSTALL_COMMANDS=

if [ ! -L /usr/bin/pkg-config ]; then
  build_package_usr_nostatic_docdir pkgconf
  ln -sv pkgconf /usr/bin/pkg-config
  ln -sv pkgconf.1 /usr/share/man/man1/pkg-config.1
fi

if [ -f /.tmp-binutils ]; then
  EXTRA_MAKE_ARGS="tooldir=/usr"
  EXTRA_MAKE_INSTALL_ARGS="tooldir=/usr"
  build_package_usr binutils \
    --sysconfdir=/etc \
    --enable-ld=default \
    --enable-plugins \
    --enable-shared \
    --disable-werror \
    --enable-64-bit-bfd \
    --enable-new-dtags \
    --with-system-zlib \
    --enable-default-hash-style=gnu
  rm -rfv /usr/lib/lib{bfd,ctf,ctf-nobfd,gprofng,opcodes,sframe}.a \
    /usr/share/doc/gprofng/
  rm -f /.tmp-binutils
fi
EXTRA_MAKE_ARGS=
EXTRA_MAKE_INSTALL_ARGS=

EXTRA_PRE_INSTALL_COMMANDS="make html"
EXTRA_POST_INSTALL_COMMANDS="make install-html"
if [ ! -L /usr/lib/libgmp.so ]; then
  build_package_usr_nostatic_docdir gmp \
    --enable-cxx
fi
if [ ! -L /usr/lib/libmpfr.so ]; then
  build_package_usr_nostatic_docdir mpfr \
    --enable-thread-safe
fi
if [ ! -L /usr/lib/libmpc.so ]; then
  build_package_usr_nostatic_docdir mpc
fi
EXTRA_PRE_INSTALL_COMMANDS=
EXTRA_POST_INSTALL_COMMANDS=

if [ ! -x /usr/bin/attr ]; then
  build_package_usr_nostatic_docdir attr \
    --sysconfdir=/etc
fi

if [ ! -x /usr/bin/chacl ]; then
  build_package_usr_nostatic_docdir acl
fi

if [ ! -x /usr/sbin/getcap ]; then
  pushd $SOURCES/libcap* || exit 1
  sed -i '/install -m.*STA/d' libcap/Makefile
  make prefix=/usr lib=lib $PROCS \
  && make prefix=/usr lib=lib install || exit 1
  popd
fi

if [ ! -L /usr/lib/libcrypt.so ]; then
  build_package_usr_nostatic libxcrypt \
    --enable-hashes=strong,glibc \
    --enable-obsolete-api=no \
    --disable-failure-tokens
fi

if [ ! -x /usr/sbin/useradd ]; then
  touch /usr/bin/passwd
  pushd $SOURCES/shadow* || exit 1
  sed -i 's/groups$(EXEEXT) //' src/Makefile.in
  find man -name Makefile.in -exec sed -i 's/groups\.1 / /' {} \;
  find man -name Makefile.in -exec sed -i 's/getspnam\.3 / /' {} \;
  find man -name Makefile.in -exec sed -i 's/passwd\.5 / /' {} \;
  sed -e 's:#ENCRYPT_METHOD DES:ENCRYPT_METHOD YESCRYPT:' \
    -e 's:/var/spool/mail:/var/mail:' \
    -e '/PATH=/{s@/sbin:@@;s@/bin:@@}' \
    -i etc/login.defs
  popd 
  EXTRA_MAKE_INSTALL_ARGS="exec_prefix=/usr"
  EXTRA_POST_INSTALL_COMMANDS="make -C man install-man"
  build_package shadow \
    --sysconfdir=/etc \
    --disable-static \
    --with-{b,yes}crypt \
    --without-libbsd \
    --with-group-name-max-length=32
  pwconv
  grpconv
  mkdir -p /etc/default
  useradd -D --gid 999
fi
EXTRA_MAKE_INSTALL_ARGS=
EXTRA_POST_INSTALL_COMMANDS=

if [ -f /.tmp-gcc ]; then
  build_package_usr gcc \
    LD=ld \
    --enable-languages=c,c++ \
    --enable-default-pie \
    --enable-default-ssp \
    --enable-host-pie \
    --disable-multilib \
    --disable-bootstrap \
    --disable-fixincludes \
    --with-system-zlib
  ln -svr /usr/bin/cpp /usr/lib
  ln -sv gcc.1 /usr/share/man/man1/cc.1
  ln -sfv ../../libexec/gcc/$(gcc -dumpmachine)/14.2.0/liblto_plugin.so /usr/lib/bfd-plugins/
  rm -f /.tmp-gcc
  # The gcc build also builds libstdc++
  rm -f /.tmp-libstdc++
fi

if [ -f /.tmp-ncurses ]; then
  ncursessrc=$(ls -d $SOURCES/ncurses*)
  pkgname=$(basename $ncursessrc)
  test -z $pkgname && exit 2
  EXTRA_POST_INSTALL_COMMANDS="cp -v -R $ncursessrc/doc -T /usr/share/doc/$pkgname"
  build_package_usr ncurses \
    --mandir=/usr/share/man \
    --with-shared \
    --without-debug \
    --without-normal \
    --with-cxx-shared \
    --enable-pc-files \
    --with-pkg-config-libdir=/usr/lib/pkgconfig
  for lib in ncurses form panel menu ; do
    ln -sfv lib${lib}w.so /usr/lib/lib${lib}.so
    ln -sfv ${lib}w.pc /usr/lib/pkgconfig/${lib}.pc
  done
  ln -sfv libncursesw.so /usr/lib/libcurses.so
  rm -f /.tmp-ncurses
fi
EXTRA_POST_INSTALL_COMMANDS=
