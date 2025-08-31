#!/bin/sh

PROCS="-j$(nproc)"
SOURCES=/sources
BUILD=/run/build

build_tool() {
  pkg=$1
  shift 1
  args=$@
  src=$(ls -d $SOURCES/$pkg*)
  echo "Building $pkg from $src"
  rm -rf $BUILD && mkdir -pv $BUILD && pushd $BUILD \
  && $src/configure $args \
  && make $PROCS \
  && make install || exit 1
  popd
  touch /.tmp-$pkg
}

if [ ! -x /usr/bin/xgettext ]; then
  rm -rf $BUILD && mkdir -pv $BUILD && pushd $BUILD \
  && $SOURCES/gettext*/configure --disable-shared \
  && make $PROCS \
  && cp -v gettext-tools/src/{msgfmt,msgmerge,xgettext} /usr/bin || exit 1
  popd
  touch /.tmp-gettext
fi

if [ ! -x /usr/bin/bison ]; then
  bison_src=$(ls -d $SOURCES/bison*)
  bison_pkg=$(basename $bison_src)
  build_tool bison --prefix=/usr --docdir=/usr/share/doc/$bison_pkg
fi

if [ ! -x /usr/bin/perl ]; then
  perl_src=$(ls -d $SOURCES/perl*)
  perl_ver=$(echo $perl_src | awk -F "-" '{ print $2 }' | awk -F "." '{ print $1"."$2 }')
  pushd $perl_src \
    && sh Configure \
    -des \
    -D prefix=/usr \
    -D vendorprefix=/usr \
    -D useshrplib \
    -D privlib=/usr/lib/perl5/$perl_ver/core_perl \
    -D archlib=/usr/lib/perl5/$perl_ver/core_perl \
    -D sitelib=/usr/lib/perl5/$perl_ver/site_perl \
    -D sitearch=/usr/lib/perl5/$perl_ver/site_perl \
    -D vendorlib=/usr/lib/perl5/$perl_ver/vendor_perl \
    -D vendorarch=/usr/lib/perl5/$perl_ver/vendor_perl \
    && make $PROCS \
    && make install || exit 1
  popd
  touch /.tmp-perl
fi

if [ ! -L /usr/bin/python3 ]; then
  build_tool Python \
    --prefix=/usr \
    --enable-shared \
    --without-ensurepip
fi

if [ ! -x /usr/bin/texi2any ]; then
  build_tool texinfo \
    --prefix=/usr
fi

if [ ! -x /usr/sbin/blkid ]; then
  mkdir -pv /var/lib/hwclock
  util_linux_src=$(ls -d $SOURCES/util-linux*)
  util_linux_pkg=$(basename $util_linux_src)
  build_tool util-linux \
    --libdir=/usr/lib \
    --runstatedir=/run \
    --disable-chfn-chsh \
    --disable-login \
    --disable-nologin \
    --disable-su \
    --disable-setpriv \
    --disable-runuser \
    --disable-pylibmount \
    --disable-static \
    --disable-liblastlog2 \
    --without-python \
    ADJTIME_PATH=/var/lib/hwclock/adjtime \
    --docdir=/usr/share/doc/$util_linux_pkg
fi
