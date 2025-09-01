#!/bin/sh

test -z $SOURCES && exit 1

pushd $SOURCES/linux*
if [ ! -f .config ]; then
  make mrproper
fi
popd 

cp .config $SOURCES/linux*/
