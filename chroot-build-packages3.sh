#!/bin/sh

PROCS="-j$(nproc)"
SOURCES=/sources
BUILD=/run/build
EXTRA_PRE_CONFIGURE_COMMANDS=
EXTRA_PRE_MAKE_COMMANDS=
EXTRA_PRE_INSTALL_COMMANDS=
EXTRA_POST_INSTALL_COMMANDS=
EXTRA_MAKE_ARGS=
EXTRA_MAKE_INSTALL_ARGS=
EXTRA_CFLAGS=
EXTRA_CXXFLAGS=

run_command() {
  echo "$@" > run$$cmd.sh
  . ./run$$cmd.sh
}

build_package() {
  pkg=$1
  shift 1
  args=$@
  src=$(ls -d $SOURCES/$pkg*)
  echo "Building $pkg from $src"
  test -z $src && { echo "Source directory for $pkg doesn't exist"; exit 1; }
  rm -rf $BUILD && mkdir -pv $BUILD && pushd $BUILD \
  && run_command $EXTRA_PRE_CONFIGURE_COMMANDS \
  && $src/configure $args \
  && run_command $EXTRA_PRE_MAKE_COMMANDS \
  && make $PROCS $EXTRA_MAKE_ARGS \
  && run_command $EXTRA_PRE_INSTALL_COMMANDS \
  && make $EXTRA_MAKE_INSTALL_ARGS install \
  && run_command $EXTRA_POST_INSTALL_COMMANDS || exit 1
}

build_package_usr() {
  pkg=$1
  shift 1
  args=$@
  build_package $pkg --prefix=/usr $args
}

build_package_docdir() {
  pkg=$1
  shift 1
  args=$@
  pkgname=$(basename $(ls -d $SOURCES/$pkg*))
  build_package $pkg --docdir=/usr/share/doc/$pkgname $args
}

build_package_usr_nostatic() {
  pkg=$1
  shift 1
  args=$@
  build_package $pkg --prefix=/usr --disable-static $args
}

build_package_usr_docdir() {
  pkg=$1
  shift 1
  args=$@
  pkgname=$(basename $(ls -d $SOURCES/$pkg*))
  build_package $pkg --prefix=/usr --docdir=/usr/share/doc/$pkgname $args
}

build_package_usr_nostatic_docdir() {
  pkg=$1
  shift 1
  args=$@
  pkgname=$(basename $(ls -d $SOURCES/$pkg*))
  build_package $pkg --prefix=/usr --disable-static --docdir=/usr/share/doc/$pkgname $args
}

if [ ! -x /usr/bin/libtool ]; then
  build_package_usr libtool
  rm -fv /usr/lib/libltdl.la
fi

if [ ! -x /usr/bin/gdbm_dump ]; then
  build_package_usr_nostatic gdbm \
    --enable-libgdbm-compat
fi

if [ ! -x /usr/bin/gperf ]; then
  build_package_usr_docdir gperf
fi

if [ ! -x /usr/bin/xmlwf ]; then
  srcdir=$(ls -d $SOURCES/expat*)
  pkgname=$(basename $srcdir)
  EXTRA_POST_INSTALL_COMMANDS="install -v -m644 $srcdir/doc/*.{html,css} /usr/share/doc/$pkgname"
  build_package_usr_nostatic_docdir expat
fi
EXTRA_POST_INSTALL_COMMANDS=

if [ ! -x /usr/sbin/ifconfig ]; then
  pushd $SOURCES/inetutils* || exit 1
  sed -i 's/def HAVE_TERMCAP_TGETENT/ 1/' telnet/telnet.c
  popd
  build_package_usr inetutils \
    --bindir=/usr/bin \
    --localstatedir=/var \
    --disable-logger \
    --disable-whois \
    --disable-rcp \
    --disable-rexec \
    --disable-rlogin \
    --disable-rsh \
    --disable-servers
  mv -v /usr/{,s}bin/ifconfig
fi

if [ ! -x /usr/bin/less ]; then
  build_package_usr less \
    --sysconfdir=/etc
fi

if [ -f /.tmp-perl ]; then
  export BUILD_ZLIB=False
  export BUILD_BZIP2=0
  pushd $SOURCES/perl* || exit 1
  sh Configure -des \
    -D prefix=/usr \
    -D vendorprefix=/usr \
    -D privlib=/usr/lib/perl5/5.40/core_perl \
    -D archlib=/usr/lib/perl5/5.40/core_perl \
    -D sitelib=/usr/lib/perl5/5.40/site_perl \
    -D sitearch=/usr/lib/perl5/5.40/site_perl \
    -D vendorlib=/usr/lib/perl5/5.40/vendor_perl \
    -D vendorarch=/usr/lib/perl5/5.40/vendor_perl \
    -D man1dir=/usr/share/man/man1 \
    -D man3dir=/usr/share/man/man3 \
    -D pager="/usr/bin/less -isR" \
    -D useshrplib \
    -D usethreads \
  && make $PROCS \
  && make install || exit 1
  popd
  unset BUILD_ZLIB BUILD_BZIP2
  pushd $SOURCES/XML-Parser* || exit 1
  perl Makefile.PL && make && make install || exit 1
  popd
  rm -f /.tmp-perl
fi

if [ ! -x /usr/bin/intltoolize ]; then
  srcdir=$(ls -d $SOURCES/intltool*)
  pkgname=$(basename $srcdir)
  pushd $srcdir || exit 1
  sed -i 's:\\\${:\\\$\\{:' intltool-update.in
  popd
  EXTRA_POST_INSTALL_COMMANDS="install -v -Dm644 $srcdir/doc/I18N-HOWTO /usr/share/doc/$pkgname/I18N-HOWTO"
  build_package_usr intltool
fi
EXTRA_POST_INSTALL_COMMANDS=

if [ ! -x /usr/bin/autoconf ]; then
  build_package_usr autoconf
fi

if [ ! -x /usr/bin/automake ]; then
  build_package_usr_docdir automake
fi

if [ ! -x /usr/bin/openssl ]; then
  srcdir=$(ls -d $SOURCES/openssl*)
  pkgname=$(basename $srcdir)
  pushd $srcdir || exit 1
  ./config --prefix=/usr \
    --openssldir=/etc/ssl \
    --libdir=lib \
    shared \
    zlib-dynamic \
  && make $PROCS || exit
  sed -i '/INSTALL_LIBS/s/libcrypto.a libssl.a//' Makefile
  make MANSUFFIX=ssl install || exit 1
  mv -v /usr/share/doc/openssl /usr/share/doc/$pkgname
  cp -vfr doc/* /usr/share/doc/$pkgname
  popd
fi

if [ ! -L /usr/lib/libelf.so ]; then
  EXTRA_MAKE_INSTALL_ARGS="-C libelf"
  EXTRA_POST_INSTALL_COMMANDS="install -vm644 config/libelf.pc /usr/lib/pkgconfig"
  build_package_usr elfutils \
    --disable-debuginfd \
    --enable-libdebuginfd=dummy
  rm -f /usr/lib/libelf.a
fi
EXTRA_MAKE_INSTALL_ARGS=
EXTRA_POST_INSTALL_COMMANDS=

if [ ! -L /usr/lib/libffi.so ]; then
  build_package_usr_nostatic libffi \
    --with-gcc-arch=native
fi

if [ -f /.tmp-Python ]; then
  build_package_usr Python \
    --enable-shared \
    --with-system-expat \
    --enable-optimizations
  pushd $SOURCES/flit_core* || exit 1
  pip3 wheel -w dist --no-cache-dir --no-build-isolation --no-deps $PWD || exit 1
  PIP_ROOT_USER_ACTION=ignore pip3 install --no-index --find-links dist flit_core || exit 1
  popd
  pushd $SOURCES/wheel* || exit 1
  pip3 wheel -w dist --no-cache-dir --no-build-isolation --no-deps $PWD || exit 1
  PIP_ROOT_USER_ACTION=ignore pip3 install --no-index --find-links dist wheel || exit 1
  popd
  pushd $SOURCES/setuptools* || exit 1
  pip3 wheel -w dist --no-cache-dir --no-build-isolation --no-deps $PWD || exit 1 
  PIP_ROOT_USER_ACTION=ignore pip3 install --no-index --find-links dist setuptools || exit 1
  popd
  rm -f /.tmp-Python
fi

if [ ! -x /usr/bin/ninja ]; then
  pushd $SOURCES/ninja*
  sed -i '/int Guess/a \
  int j = 0;\
  char* jobs = getenv( "NINJAJOBS" );\
  if ( jobs != NULL ) j = atoi( jobs );\
  if ( j > 0 ) return j;\
' src/ninja.cc || exit 1
  python3 configure.py --bootstrap --verbose
  install -vm755 ninja /usr/bin/
  install -vDm644 misc/bash-completion /usr/share/bash-completion/completions/ninja
  install -vDm644 misc/zsh-completion /usr/share/zsh/site-functions/_ninja
  popd
fi

if [ ! -x /usr/bin/meson ]; then
  pushd $SOURCES/meson*
  pip3 wheel -w dist --no-cache-dir --no-build-isolation --no-deps $PWD || exit 1
  PIP_ROOT_USER_ACTION=ignore pip3 install --no-index --find-links dist meson || exit 1
  install -vDm644 data/shell-completions/bash/meson /usr/share/bash-completion/completions/meson
  install -vDm644 data/shell-completions/zsh/_meson /usr/share/zsh/site-functions/_meson
  popd
fi

if [ ! -x /usr/bin/kmod ]; then
  srcdir=$(ls -d $SOURCES/kmod*)
  rm -rf $BUILD && mkdir -pv $BUILD && pushd $BUILD \
  && meson setup $srcdir --prefix=/usr --sbindir=/usr/sbin --buildtype=release -D manpages=false \
  && ninja \
  && ninja install || exit 1
  popd
fi

if [ -f /.tmp-coreutils ]; then
  pushd $SOURCES/coreutils* || exit 1
  autoreconf -fv
  automake -af
  popd
  FORCE_UNSAFE_CONFIGURE=1 build_package_usr coreutils \
    --enable-no-install-program=kill,uptime
  mv -v /usr/bin/chroot /usr/sbin
  mv -v /usr/share/man/man1/chroot.1 /usr/share/man/man8/chroot.8
  sed -i 's/"1"/"8"/' /usr/share/man/man8/chroot.8
  rm -r /.tmp-coreutils
fi

if [ ! -x /usr/bin/checkmk ]; then
  build_package_usr_nostatic check
fi

if [ -f /.tmp-diffutils ]; then
  build_package_usr diffutils
  rm -r /.tmp-diffutils
fi

if [ -f /.tmp-gawk ]; then
  srcdir=$(ls -d $SOURCES/gawk*)
  pkgname=$(basename $srcdir)
  pushd $srcdir || exit 1
  sed -i 's/extras//' Makefile.in
  popd
  rm -f /usr/bin/$pkgname
  EXTRA_POST_INSTALL_COMMANDS="install -vDm644 $srcdir/doc/{awkforai.txt,*.{eps,pdf,jpg}} -t /usr/share/doc/$pkgname"
  build_package_usr gawk
  ln -sv gawk.1 /usr/share/man/man1/awk.1
  rm -f /.tmp-gawk
fi
EXTRA_POST_INSTALL_COMMANDS=

if [ -f /.tmp-findutils ]; then
  build_package_usr findutils \
    --localstatedir=/var/lib/locate
  rm -f /.tmp-findutils
fi

if [ ! -x /usr/bin/nroff ]; then
  PAGE=A4 build_package_usr groff
fi

if [ -f /.tmp-gzip ]; then
  build_package_usr gzip
  rm -f /.tmp-gzip
fi

if [ ! -x /usr/sbin/ip ]; then
  srcdir=$(ls -d $SOURCES/iproute2*)
  pkgname=$(basename $srcdir)
  pushd $srcdir || exit 1
  sed -i /ARPD/d Makefile
  rm -fv man/man8/arpd.8
  make NETNS_RUN_DIR=/run/netns
  make SBINDIR=/usr/sbin install
  install -vDm644 COPYING README* -t /usr/share/doc/$pkgname
  popd
fi

if [ ! -x /usr/bin/kbdinfo ]; then
  srcdir=$(ls -d $SOURCES/kbd*)
  pkgname=$(basename $srcdir)
  pushd $srcdir || exit 1
  sed -i '/RESIZECONS_PROGS=/s/yes/no/' configure
  sed -i 's/resizecons.8 //' docs/man/man8/Makefile.in
  popd
  build_package_usr kbd \
    --disable-vlock
  cp -R -v $srcdir/docs/doc -T /usr/share/doc/$pkgname
fi

if [ ! -L /usr/lib/libpipeline.so ]; then
  build_package_usr libpipeline
fi

if [ -f /.tmp-make ]; then
  build_package_usr make
  rm -f /.tmp-make
fi

if [ -f /.tmp-patch ]; then
  build_package_usr patch
  rm -f /.tmp-patch
fi

if [ -f /.tmp-tar ]; then
  srcdir=$(ls -d $SOURCES/tar*)
  pkgname=$(basename $srcdir)
  EXTRA_POST_INSTALL_COMMANDS="make -C doc install-html docdir=/usr/share/doc/$pkgname"
  FORCE_UNSAFE_CONFIGURE=1 build_package_usr tar
  rm -f /.tmp-tar
fi
EXTRA_POST_INSTALL_COMMANDS=


if [ -f /.tmp-texinfo ]; then
  EXTRA_POST_INSTALL_COMMANDS="make TEXMF=/usr/share/texmf install-tex"
  build_package_usr texinfo
  rm -f /.tmp-texinfo
fi
EXTRA_POST_INSTALL_COMMANDS=

if [ ! -x /usr/bin/vim ]; then
  srcdir=$(ls -d $SOURCES/vim*)
  pkgname=$(basename $srcdir)
  pushd $srcdir || exit
  echo '#define SYS_VIMRC_FILE "/etc/vimrc"' >> src/feature.h
  ./configure --prefix=/usr \
    && make $PROCS \
    && make install || exit 1
  popd
  ln -sv vim /usr/bin/vi
  for L in /usr/share/man/{,*/}man1/vim.1; do
    ln -sv vim.1 $(dirname $L)/vi.1
  done
  ln -sv ../vim/vim91/doc /usr/share/doc/$pkgname
  cat > /etc/vimrc << "EOF"
" Begin /etc/vimrc

" Ensure defaults are set before customizing settings, not after
source $VIMRUNTIME/defaults.vim
let skip_defaults_vim=1

set nocompatible
set backspace=2
set mouse=
syntax on
if (&term == "xterm") || (&term == "putty")
  set background=dark
endif
" End /etc/vimrc
EOF
fi

python_site_packages=$(ls -d /usr/lib/python3*/site-packages)
markupsafedir=$(ls -d $python_site_packages/MarkupSafe*.distinfo)
if [ -z $markupsafedir ]; then
  pushd $SOURCES/markupsafe* || exit
  pip3 wheel -w dist --no-cache-dir --no-build-isolation --no-deps $PWD
  PIP_ROOT_USER_ACTION=ignore pip3 install --no-index --find-links dist Markupsafe
  popd
fi

jinja2dir=$(ls -d $python_site_packages/Jinja2*.distinfo)
if [ -z $jinja2dir ]; then
  pushd $SOURCES/jinja2* || exit
  pip3 wheel -w dist --no-cache-dir --no-build-isolation --no-deps $PWD
  PIP_ROOT_USER_ACTION=ignore pip3 install --no-index --find-links dist Jinja2
  popd
fi

if [ ! -x /usr/bin/systemctl ]; then
  echo 'NAME="Linux From Scratch"' > /etc/os-release
  srcdir=$(ls -d $SOURCES/systemd-2*)
  pkgname=$(basename $srcdir)
  pushd $srcdir || exit 1
  sed -e 's/GROUP="render"/GROUP="video"/' \
    -e 's/GROUP="sgx", //' \
    -i rules.d/50-udev-default.rules.in
  popd
  tar -xf $SOURCES/1*/systemd-man-pages-*.tar.xz \
    --no-same-owner --strip-components=1 \
    -C /usr/share/man || exit 1
  rm -rf $BUILD && mkdir -pv $BUILD && pushd $BUILD \
  && meson setup $srcdir \
  --prefix=/usr \
  --buildtype=release \
  -D default-dnssec=no \
  -D firstboot=false \
  -D install-tests=false \
  -D ldconfig=false \
  -D sysusers=false \
  -D rpmmacrosdir=no \
  -D homed=disabled \
  -D userdb=false \
  -D man=disabled \
  -D mode=release \
  -D pamconfdir=no \
  -D dev-kvm-mode=0660 \
  -D nobody-group=nogroup \
  -D sysupdate=disabled \
  -D ukify=disabled \
  -D docdir=/usr/share/doc/$pkgname \
  && ninja $PROCS \
  && ninja install || exit 1
  popd
  systemd-machine-id-setup
  systemctl preset-all
fi

if [ ! -x /usr/bin/dbus-launch ]; then
  srcdir=$(ls -d $SOURCES/dbus*)
  pkgname=$(basename $srcdir)
  rm -rf $BUILD && mkdir -pv $BUILD && pushd $BUILD \
  && meson setup $srcdir \
    --prefix=/usr \
    --buildtype=release \
    --wrap-mode=nofallback \
  && ninja $PROCS \
  && ninja install || exit 1
  popd
  ln -sfv /etc/machine-id /var/lib/dbus
fi

if [ ! -x /usr/bin/man ]; then
  build_package_usr_docdir man-db \
    --sysconfdir=/etc \
    --disable-setuid \
    --enable-cache-owner=bin \
    --with-browser=/usr/bin/lynx \
    --with-vgrind=/usr/bin/vgrind \
    --with-grap=/usr/bin/grap
fi

if [ ! -x /usr/bin/pkill ]; then
  build_package_usr_nostatic_docdir procps-ng \
    --disable-kill \
    --enable-watch8bit \
    --with-systemd
fi

if [ -f /.tmp-util-linux ]; then
  build_package_docdir util-linux \
    --bindir=/usr/bin \
    --libdir=/usr/lib \
    --runstatedir=/run \
    --sbindir=/usr/sbin \
    --disable-chfn-chsh \
    --disable-login \
    --disable-nologin \
    --disable-su \
    --disable-setpriv \
    --disable-runuser \
    --disable-pylibmount \
    --disable-liblastlog2 \
    --disable-static \
    --without-python \
    ADJTIME_PATH=/var/lib/hwclock/adjtime
  rm -f /.tmp-util-linux
fi

if [ ! -x /usr/sbin/tune2fs ]; then
  build_package_usr e2fsprogs \
    --sysconfdir=/etc \
    --enable-elf-shlibs \
    --disable-libblkid \
    --disable-libuuid \
    --disable-uuidd \
    --disable-fsck
  rm -fv /usr/lib/{libcom_err,libe2p,libext2fs,libss}.a
  gunzip -v /usr/share/info/libext2fs.info.gz
  install-info --dir-file=/usr/share/info/dir /usr/share/info/libext2fs.info
fi
