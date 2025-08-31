#!/bin/sh

PROCS="-j$(nproc)"
SOURCES=/sources
BUILD=/run/build
EXTRA_COMMANDS=
EXTRA_CFLAGS=
EXTRA_CXXFLAGS=

build_package() {
  pkg=$1
  shift 1
  args=$@
  src=$(ls -d $SOURCES/$pkg*)
  echo "Building $pkg from $src"
  rm -rf $BUILD && mkdir -pv $BUILD && pushd $BUILD \
  && { test -z $EXTRA_COMMANDS || $EXTRA_COMMANDS; } \
  && $src/configure $args \
  && make $PROCS \
  && make install || exit 1
}

if [ ! -d /usr/share/man/man3 ]; then
  pushd $sources/man-pages*
  rm -v man3/crypt*
  make -R GIT=false prefix=/usr install
  popd
fi

if [ ! -f /etc/protocols ]; then
  pushd $sources/iana-etc*
  cp services protocols /etc
  popd
fi

