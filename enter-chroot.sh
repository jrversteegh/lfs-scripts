#!/bin/sh

scripts=""
for s in $@; do
  scripts="$scripts -c /scripts/$s"
  sudo mkdir -p $LFS/scripts
  sudo cp -a $s $LFS/scripts
  sudo chown root:root $LFS/scripts/$s
done

sudo -E chroot "$LFS" /usr/bin/env -i \
  HOME=/root \
  TERM="$TERM" \
  PS1='(lfs chroot) \u:\w\$ ' \
  PATH=/usr/bin:/usr/sbin \
  MAKEFLAGS="-j$(nproc)" \
  TESTSUITEFLAGS="-j$(nproc)" \
  /bin/bash --login $scripts 
