#!/bin/sh

error() {
  echo $1
  exit 1
}

test -z $LFS && error "Expected LFS environment variable to be set!"
test -z $LFS_TGT && error "Expected LFS_TGT environment variable to be set!"
test -z $SOURCES && error "Expected SOURCES environment variable to be set!"
test -z $TOOLS && error "Expected TOOLS environment variable to be set!"

echo
echo "Checking host tool versions"
./check-versions.sh | grep "ERROR" && error "Version check failed!"
echo
echo "Creating target directories"
./create-directories.sh || error "Failed to create directories!"
echo
echo "Download sources"
./download-sources.sh || error "Failed to download sources!"
echo
echo "Apply initial patches"
./apply-patches1.sh || error "Failed to apply patches!"
echo
echo "Build cross compilation toolchain"
./build-toolchain.sh || error "Failed to build toolchain!"
echo
echo "Build temporary tools"
./build-temporary-tools.sh || error "Failed to build temporary tools!"
echo
echo "Apply remaining patches"
./apply-patches2.sh || error "Failed to apply patches!"
echo
echo "Enter chroot..."
./enter-chroot.sh || error "Failed to enter chroot!"

echo "Done!"
