#!/bin/sh

source_file=$1

if [ ! -f $source_file ]; then
  echo "Usage: restore.sh <source_file> [<target_directory>]"
  exit 1
fi

target_dir=$2
if [ -z "$target_dir" ]; then
  target_dir=$LFS
fi

if [ -z "$target_dir" ] || [ ! -d $target_dir ]; then
  echo "Usage: restore.sh <source_file> <target_directory>"
  exit 1
fi

if [ ! -z "$(ls -aA $target_dir)" ]; then
  echo "Expected target directory to be empty: $target_dir"
  exit 1
fi

cd $target_dir
sudo tar -xpf $source_file
