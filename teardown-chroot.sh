#!/bin/sh

mountpoint -q $LFS/dev/pts && { sudo -E umount $LFS/dev/pts || exit 1; }
mountpoint -q $LFS/dev/shm && { sudo -E umount $LFS/dev/shm || exit 2; }
mountpoint -q $LFS/dev && { sudo -E umount $LFS/dev || exit 3; }
mountpoint -q $LFS/proc && { sudo -E umount $LFS/proc || exit 4; }
mountpoint -q $LFS/sys && { sudo -E umount $LFS/sys || exit 5; }
mountpoint -q $LFS/run && { sudo -E umount $LFS/run || exit 6; }
exit 0
