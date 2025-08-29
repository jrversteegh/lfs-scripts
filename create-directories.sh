#!/bin/sh

test -z $TOOLS && exit 1
test -z $SOURCES && exit 1

uname=`id -un`

sudo mkdir -pv $SOURCES
sudo mkdir -pv $TOOLS
if [ ! -d $LFS/usr/bin ]; then
  sudo mkdir -pv $LFS/{etc,var} $LFS/usr/{bin,lib,sbin}
  for i in bin lib sbin; do
    if [ ! -L $LFS/$i ]; then 
      sudo ln -sv usr/$i $LFS/$i
    fi
  done
  sudo chown -v $uname $SOURCES
  sudo chown -v $uname $TOOLS
  sudo chown -v $uname $LFS/{etc,var,usr}
  sudo chown -v $uname $LFS/usr/{bin,lib,sbin}
fi
