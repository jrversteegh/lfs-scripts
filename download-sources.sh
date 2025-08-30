#!/bin/sh

VERSION=12.3
MIRROR=https://mirror.koddos.net
LFSPATH=lfs/lfs-packages
PACKAGES=lfs-packages-$VERSION.tar

test -z $SOURCES && exit 1

mkdir -pv $SOURCES
chmod -v a+wt $SOURCES

pushd $SOURCES

if [ ! -f $PACKAGES ]; then
  wget $MIRROR/$LFSPATH/$PACKAGES || exit 1
fi

if [ ! -d $VERSION ]; then
  tar -xf $PACKAGES || exit 2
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

for p in $VERSION/*.patch; do
  pfile=`basename $p`
  pkg=`echo $pfile | awk -F "-" '{ print $1 }'`
  pushd $pkg*
    if [ ! -f .$pfile-applied ]; then
      echo "Applying $p"
      patch -f -p0 < ../$p || patch -f -p1 < ../$p || patch -f -p2 < ../$p || exit 1
      touch .$pfile-applied
    fi
  popd
done

popd
