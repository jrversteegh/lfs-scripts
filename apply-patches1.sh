#!/bin/sh

VERSION=12.3

test -z $SOURCES && exit 1

pushd $SOURCES || exit 2

for p in $VERSION/glibc*.patch; do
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
