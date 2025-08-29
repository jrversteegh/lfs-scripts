#!/bin/sh

error() {
  echo $1
  exit 1
}

test -z $LFS || error "Expected LFS environment variable to be set!"

./version-check.sh | grep "ERROR" && error "Version check failed!"
./download-sources.sh || error "Failed to download sources!"
sudo ./create-directories.sh || error "Failed to create directories!"
