#!/bin/sh

PROCS="-j$(nproc)"
SOURCES=/sources
BUILD=/tmp/build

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
}

pushd $SOURCES/gettext* \
&& ./configure --disable-shared \
&& make $PROCS \
&& cp -v gettext-tools/src/{msgfmt,msgmerge,xgettext} /usr/bin || exit 1
popd

#build_tool gettext --prefix=/usr --disable-shared
