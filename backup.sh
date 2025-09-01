#!/bin/sh

target_file=lfs-12.3-systemd.tar.xz

test -z $LFS && { echo "Expect LFS environment variable to be set"; exit 1; }
echo $LFS | grep lfs >/dev/null || { echo "Expected LFS to contain \"lfs\""; exit 1; }
test -z $1 && { echo "Usage: backup.sh <target_directory>"; exit 1; }
target_dir=$1

for i in 5 4 3 2 1; do
  j=$(expr $i - 1)
  if [ -f $target_file.$j ]; then
    sudo mv $target_file.$j $target_file.$i
  fi
done
if [ -f $target_file ]; then
  sudo mv $target_file $target_file.0
fi

./teardown-chroot.sh \
  && cd $LFS \
  && sudo tar -cJpf $target_dir/$target_file . || { echo "Failed to backup"; exit 2; }
