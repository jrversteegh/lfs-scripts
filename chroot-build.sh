#!/bin/sh

error() {
  echo $1
  exit 1
}


/chroot-create-directories.sh || error "Failed to create directories in chroot!"
/chroot-create-files.sh || error "Failed to create files in chroot!"
/chroot-build-tools.sh || error "Failed to build tools in chroot!"
/chroot-build-packages.sh || error "Failed to build packages in chroot!"

echo "Done!"
