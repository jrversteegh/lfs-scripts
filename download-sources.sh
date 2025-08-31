#!/bin/sh

VERSION=12.3
MIRROR=https://mirror.koddos.net
LFSPATH=lfs/lfs-packages
PACKAGES=lfs-packages-$VERSION.tar

test -z $SOURCES && exit 1

mkdir -pv $SOURCES
chmod -v a+wt $SOURCES

pushd $SOURCES

if [ ! -d $VERSION ]; then
  wget $MIRROR/$LFSPATH/$PACKAGES || exit 1
  tar -xf $PACKAGES || exit 2
  rm -f $PACKAGES
fi

unpack_sources() {
  ext=$1
  base=$2
  for f in $VERSION/$base*$ext; do
    dname=`basename $f .tar$ext`
    if [ ! -d $dname ]; then
      echo "$dname doesn't exist: unpacking"
      if [ -z $base ]; then
        tar -xf $f || exit 3
      else
        mkdir -p $base
        tar -xf $f -C $base || exit 3
      fi
    fi
  done
}

tzbase=`basename $VERSION/tzdata*.gz .tar.gz`
unpack_sources .gz $tzbase
unpack_sources .gz
unpack_sources .xz
unpack_sources .bz2

popd
