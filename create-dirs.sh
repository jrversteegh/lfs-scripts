#!/bin/sh

uname=`id -un`

sudo mkdir -pv $LFS/{etc,var} $LFS/usr/{bin,lib,sbin}
for i in bin lib sbin; do
  sudo ln -sv usr/$i $LFS/$i
done

sudo chown -v $uname $LFS/{etc,var,usr}
sudo chown -v $uname $LFS/usr/{bin,lib,sbin}
