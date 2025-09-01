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
echo "Setup chroot..."
./setup-chroot.sh || error "Failed to setup chroot!"
echo
echo "Create chroot directories..."
./enter-chroot.sh chroot-create-directories.sh || error "Failed to create chroot directories!"
echo
echo "Create chroot files..."
./enter-chroot.sh chroot-create-files.sh || error "Failed to create chroot files!"
echo
echo "Build chroot tools..."
./enter-chroot.sh chroot-build-tools.sh || error "Failed to build chroot tools!"
echo
echo "Cleanup chroot 1..."
./enter-chroot.sh chroot-cleanup1.sh || error "Failed to clean up chroot 1!"
echo
echo "Build chroot packages 1..."
./enter-chroot.sh chroot-build-packages1.sh || error "Failed to build chroot packages 1!"
echo
echo "Build chroot packages 2..."
./enter-chroot.sh chroot-build-packages2.sh || error "Failed to build chroot packages 2!"
echo
echo "Build chroot packages 3..."
./enter-chroot.sh chroot-build-packages3.sh || error "Failed to build chroot packages 3!"
echo
echo "Strip chroot binaries..."
./enter-chroot.sh chroot-strip.sh || error "Failed to strip chroot binaries!"
echo
echo "Cleanup chroot 2..."
./enter-chroot.sh chroot-cleanup2.sh || error "Failed to clean up chroot 2!"
echo
echo "Configure chroot..."
./enter-chroot.sh chroot-configure.sh || error "Failed to configure chroot!"
echo
echo "Prepare for kernel build..."
./prepare-kernel-build.sh || error "Failed to prepare kernel build!"
echo
echo "Build kernel chroot..."
./enter-chroot.sh chroot-build-kernel.sh || error "Failed to build kernel chroot!"

echo "Done!"
