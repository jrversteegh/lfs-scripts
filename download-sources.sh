#!/bin/sh

VERSION=12.3
MIRROR=https://mirror.koddos.net
LFSPATH=lfs/lfs-packages
PACKAGES=lfs-packages-$VERSION.tar

mkdir -pv sources
chmod -v a+wt sources

pushd sources

if [ ! -f $PACKAGES ]; then
  wget $MIRROR/$LFSPATH/$PACKAGES || exit 1
fi

tar -xf $PACKAGES || exit 2

for f in $VERSION/*.gz; do
  if [ ! -d `basename $f.gz` ]; then
    tar -xf $f
  fi
done || exit 3

for f in $VERSION/*.xz; do
  if [ ! -d `basename $f.xz` ]; then
    tar -xf $f
  fi
done || exit 4

for f in $VERSION/*.bz2; do
  if [ ! -d `basename $f.bz2` ]; then
    tar -xf $f
  fi
done || exit 5

for p in $VERSION/*.patch; do
  patch < $p
done || exit 6

popd
