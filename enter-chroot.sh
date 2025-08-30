#!/bin/sh

sudo -E test -z $LFS && exit 1

uname=`id -un`

sudo -E chown --from $uname -R root:root $LFS/{usr,lib,var,etc,bin,sbin} || exit 2
sudo -E mkdir -pv $LFS/{dev,proc,sys,run} || exit 3
mountpoint -q $LFS/dev || sudo -E mount -v --bind /dev $LFS/dev || exit 4
mountpoint -q $LFS/dev/pts || sudo -E mount -vt devpts devpts -o gid=5,mode=0620 $LFS/dev/pts || exit 5
mountpoint -q $LFS/proc || sudo -E mount -vt proc proc $LFS/proc || exit 6
mountpoint -q $LFS/sys || sudo -E mount -vt sysfs sysfs $LFS/sys || exit 7
mountpoint -q $LFS/run || sudo -E mount -vt tmpfs tmpfs $LFS/run || exit 8
if [ -L $LFS/dev/shm ]; then
  sudo -E install -v -d -m 1777 $LFS$(realpath /dev/shm) || exit 9
else
  mountpoint -q $LFS/dev/shm || sudo -E mount -vt tmpfs -o nosuid,nodev tmpfs $LFS/dev/shm || exit 10
fi 

sudo cp -a chroot-*.sh $LFS/
sudo chown root:root $LFS/chroot-*.sh
sudo -E chroot "$LFS" /usr/bin/env -i \
  HOME=/root \
  TERM="$TERM" \
  PS1='(lfs chroot) \u:\w\$ ' \
  PATH=/usr/bin:/usr/sbin \
  MAKEFLAGS="-j$(nproc)" \
  TESTSUITEFLAGS="-j$(nproc)" \
  /bin/bash --login

#  /bin/bash --login -c /chroot-build.sh
