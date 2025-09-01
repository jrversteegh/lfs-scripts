#!/bin/sh

VERSION=12.3
PROCS="-j$(nproc)"
SOURCES=/sources
KERNELSRC=$(ls -d $SOURCES/linux*)
KERNELVER=$(echo $KERNELSRC | awk -F '-' '{ print $2 }')
KERNELTARGET=/boot/vmlinuz-$KERNELVER-lfs-$VERSION-systemd

install -v -m755 -d /etc/modprobe.d

cat > /etc/modprobe.d/usb.conf << "EOF"
install ohci_hcd /sbin/modprobe ehci_hcd ; /sbin/modprobe -i ohci_hcd ; true
install uhci_hcd /sbin/modprobe ehci_hcd ; /sbin/modprobe -i uhci_hcd ; true
EOF

if [ ! -f $KERNELTARGET ]; then
  pushd $KERNELSRC || exit 1
  make $PROCS || exit 2
  make modules_install || exit 3
  cp -iv arch/x86/boot/bzImage $KERNELTARGET
  cp -iv System.map /boot/System.map-$KERNELVER
  cp -iv .config /boot/config-$KERNELVER
  cp -r Documentation -T /usr/share/doc/linux-$KERNELVER
  popd
fi
