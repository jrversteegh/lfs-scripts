#!/bin/sh

target_dir=$1

if [ ! -d $target_dir ]; then
  echo "Usage: install.sh <target_directory> [<source_directory>]"
  exit 1
fi

source_dir=$2
if [ -z "$source_dir" ]; then
  source_dir=$LFS
fi

if [ -z "$target_dir" ] || [ ! -d $target_dir ]; then
  echo "Usage: install.sh <target_directory> [<source_directory>]"
  exit 1
fi

if [ ! -z "$(ls -aA $target_dir)" ]; then
  echo "Expected target directory to be empty: $target_dir"
  exit 1
fi

if [ "$source_dir" = "$LFS" ]; then
  ./teardown-chroot.sh || { echo "Failed to teardown chroot"; exit 1; }
fi

sudo rsync -avPp -f "- /sources" -f "- /scripts" -f "- /tools" $source_dir/ $target_dir/
