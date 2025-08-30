#!/bin/sh

error() {
  echo $1
  exit 1
}

test -z $LFS && error "Expected LFS environment variable to be set!"
test -z $LFS_TGT && error "Expected LFS_TGT environment variable to be set!"
test -z $SOURCES && error "Expected SOURCES environment variable to be set!"
test -z $TOOLS && error "Expected TOOLS environment variable to be set!"

./check-versions.sh | grep "ERROR" && error "Version check failed!"
./create-directories.sh || error "Failed to create directories!"
./download-sources.sh || error "Failed to download sources!"
./apply-patches1.sh || error "Failed to apply patches!"
./build-toolchain.sh || error "Failed to build toolchain!"
./build-temporary-tools.sh || error "Failed to build temporary tools!"
./apply-patches2.sh || error "Failed to apply patches!"
./enter-chroot.sh || error "Failed to enter chroot!"

echo "Done!"
