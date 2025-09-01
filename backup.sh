#!/bin/sh

target_file=lfs-12.3-systemd.tar.xz

test -z $LFS && { echo "Expect LFS environment variable to be set"; exit 1; }
echo $LFS | grep lfs >/dev/null || { echo "Expected LFS to contain \"lfs\""; exit 1; }
test -z $1 && { echo "Usage: backup.sh <target_directory>"; exit 1; }
target_dir=$1

./teardown-chroot.sh \
  && cd $LFS \
  && sudo rm -f $target_dir/$target_file \
  && sudo tar -cJpf $target_dir/$target_file . || { echo "Failed to backup"; exit 2; }
