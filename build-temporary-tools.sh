#!/bin/sh

test -z $TOOLS && exit 1
test -z $SOURCES && exit 1

mkdir -p $TOOLS
GCC=`ls -d $SOURCES/gcc*`
PROCS="-j$(nproc)"
BUILD=/tmp/build

enter_build() {
  rm -rf $BUILD && mkdir -p $BUILD && pushd $BUILD
}

def_make_lfs() {
  make $PROCS && make DESTDIR=$LFS $1 install
}

# M4
if [ ! -f $LFS/usr/bin/m4 ]; then
  echo "Building M4"
  enter_build && \
  $SOURCES/m4*/configure \
    --prefix=/usr \
    --host=$LFS_TGT \
    --build=$($SOURCES/m4*/config.guess) \
    && def_make_lfs || exit 1
  popd
  touch $LFS/.tmp-m4
fi

# Ncurses
if [ ! -L $LFS/usr/lib/libncursesw.so ]; then
  echo "Building Ncurses"
  enter_build
    rm -rf tic && mkdir -p tic && pushd tic && \
    $SOURCES/ncurses*/configure AWK=gawk \
    && make -C include \
    && make -C progs tic || exit 1
    popd
  $SOURCES/ncurses*/configure \
    --prefix=/usr \
    --host=$LFS_TGT \
    --build=$($SOURCES/ncurses*/config.guess) \
    --mandir=/usr/share/man \
    --with-manpage-format=normal \
    --with-shared \
    --without-normal \
    --with-cxx-shared \
    --without-debug \
    --without-ada \
    --disable-stripping \
    AWK=gawk \
    && def_make_lfs TIC_PATH=$(pwd)/tic/progs/tic || exit 1
    ln -sv libncursesw.so $LFS/usr/lib/libncurses.so
    sed -e 's/^#if.*XOPEN.*$/#if 1/' -i $LFS/usr/include/curses.h || exit 2
  popd
  touch $LFS/.tmp-ncurses
fi

# Bash
if [ ! -f $LFS/usr/bin/bash ]; then
  echo "Building Bash"
  enter_build && \
  $SOURCES/bash*/configure \
    --prefix=/usr \
    --host=$LFS_TGT \
    --build=$(sh $SOURCES/bash*/support/config.guess) \
    --without-bash-malloc \
    && make $PROCS \
    && make DESTDIR=$LFS install || exit 1
  ln -sv bash $LFS/bin/sh
  popd
  touch $LFS/.tmp-bash
fi

# Coreutils
if [ ! -f $LFS/usr/sbin/chroot ]; then
  echo "Building Coreutils"
  src=$(ls -d $SOURCES/coreutils*)
  pushd $src \
  && autoreconf -fv \
  && automake -af || exit 5
  popd
  enter_build && \
  $SOURCES/coreutils*/configure \
    --prefix=/usr \
    --host=$LFS_TGT \
    --build=$(sh $SOURCES/coreutils*/build-aux/config.guess) \
    --enable-install-program=hostname \
    --enable-no-install-program=kill,uptime \
    && make $PROCS \
    && make DESTDIR=$LFS install || exit 1
  mv -v $LFS/usr/bin/chroot $LFS/usr/sbin
  mkdir -pv $LFS/usr/share/man/man8 || exit 2
  mv -v $LFS/usr/share/man/man1/chroot.1 $LFS/usr/share/man/man8/chroot.8 || exit 3
  sed -i 's/"1"/"i"/' $LFS/usr/share/man/man8/chroot.8 || exit 4
  popd
  touch $LFS/.tmp-coreutils
fi

# Diffutils
if [ ! -f $LFS/usr/bin/diff ]; then
  echo "Building Diffutils"
  enter_build && \
  $SOURCES/diffutils*/configure \
    --prefix=/usr \
    --host=$LFS_TGT \
    --build=$(sh $SOURCES/diffutils*/build-aux/config.guess) \
    && make $PROCS \
    && make DESTDIR=$LFS install || exit 1
  popd
  touch $LFS/.tmp-diffutils
fi

# File
if [ ! -f $LFS/usr/bin/file ]; then
  echo "Building File"
  enter_build
    rm -rf file && mkdir -p file && pushd file && \
    $SOURCES/file*/configure \
      --disable-bzlib \
      --disable-libseccomp \
      --disable-xzlib \
      --disable-zlib \
      && make $PROCS || exit 1
    popd
  $SOURCES/file*/configure \
    --prefix=/usr \
    --host=$LFS_TGT \
    --build=$(sh $SOURCES/file*/config.guess) \
    && make $PROCS FILE_COMPILE=$(pwd)/file/src/file \
    && make DESTDIR=$LFS install || exit 1
  rm -v $LFS/usr/lib/libmagic.la
  popd
  touch $LFS/.tmp-file
fi

# Findutils
if [ ! -f $LFS/usr/bin/find ]; then
  echo "Building Find"
  enter_build && \
  $SOURCES/findutils*/configure \
    --prefix=/usr \
    --host=$LFS_TGT \
    --build=$($SOURCES/findutils*/build-aux/config.guess) \
    --localstatedir=/var/lib/locate \
    && make $PROCS \
    && make DESTDIR=$LFS install || exit 1
  popd
  touch $LFS/.tmp-findutils
fi

# Gawk
if [ ! -f $LFS/usr/bin/gawk ]; then
  echo "Building Gawk"
  src=$(ls -d $SOURCES/gawk*)
  cp -a $src/Makefile.in $src/Makefile.in.orig
  sed -i 's/extras//' $src/Makefile.in
  enter_build && \
  $src/configure \
    --prefix=/usr \
    --host=$LFS_TGT \
    --build=$($SOURCES/gawk*/build-aux/config.guess) \
    && make $PROCS \
    && make DESTDIR=$LFS install || exit 1
  popd
  touch $LFS/.tmp-gawk
fi

# grep
if [ ! -f $LFS/usr/bin/grep ]; then
  echo "Building Grep"
  enter_build && \
  $SOURCES/grep*/configure \
    --prefix=/usr \
    --host=$LFS_TGT \
    --build=$($SOURCES/grep*/build-aux/config.guess) \
    && make $PROCS \
    && make DESTDIR=$LFS install || exit 1
  popd
  touch $LFS/.tmp-grep
fi

# gzip
if [ ! -f $LFS/usr/bin/gzip ]; then
  echo "Building Gzip"
  enter_build && \
  $SOURCES/gzip*/configure \
    --prefix=/usr \
    --host=$LFS_TGT \
    && make $PROCS \
    && make DESTDIR=$LFS install || exit 1
  popd
  touch $LFS/.tmp-gzip
fi

# Make
if [ ! -f $LFS/usr/bin/make ]; then
  echo "Building Make"
  enter_build && \
  $SOURCES/make*/configure \
    --prefix=/usr \
    --host=$LFS_TGT \
    --build=$($SOURCES/make*/build-aux/config.guess) \
    --without-guile \
    && make $PROCS \
    && make DESTDIR=$LFS install || exit 1
  popd
  touch $LFS/.tmp-make
fi

def_install() {
  pkg=$1
  if [ ! -x $LFS/usr/bin/$pkg ]; then
    echo "Building $pkg"
    src=$(ls -d $SOURCES/$pkg*)
    enter_build && \
    $src/configure \
      --prefix=/usr \
      --host=$LFS_TGT \
      --build=$($src/build-aux/config.guess) \
      && make $PROCS \
      && make DESTDIR=$LFS install || exit 1
    popd
    touch $LFS/.tmp-$pkg
  fi
}

# Patch
def_install patch

# Sed
def_install sed

# Tar
def_install tar

# Xz
if [ ! -x $LFS/usr/bin/xz ]; then
  echo "Building Xz"
  enter_build && \
  $SOURCES/xz*/configure \
    --prefix=/usr \
    --host=$LFS_TGT \
    --build=$($SOURCES/xz*/build-aux/config.guess) \
    --disable-static \
    --docdir=/usr/share/doc/$(basename $SOURCES/xz*) \
    && make $PROCS \
    && make DESTDIR=$LFS install || exit 1
  popd
  touch $LFS/.tmp-xz
  rm -v $LFS/usr/lib/liblzma.la
fi

# Binutils pass 2
if [ ! -x $LFS/usr/bin/as ]; then
  echo "Building Binutils"
  src=$(ls -d $SOURCES/binutils*)
  cp -a $src/ltmain.sh $src/ltmain.sh.orig
  sed '6031s/$add_dir//' -i $src/ltmain.sh
  enter_build && \
  $src/configure \
    --prefix=/usr \
    --host=$LFS_TGT \
    --build=$($SOURCES/binutils*/config.guess) \
    --disable-nls \
    --enable-shared \
    --enable-gprofng=no \
    --disable-werror \
    --enable-64-bit-bfd \
    --enable-new-dtags \
    --enable-default-hash-style=gnu \
    && make $PROCS \
    && make DESTDIR=$LFS install || exit 1
  popd
  touch $LFS/.tmp-binutils
  rm -v $LFS/usr/lib/lib{bfd,ctf,ctf-nobfd,opcodes,sframe}.{a,la}
fi

# Gcc pass 2
if [ ! -x $LFS/usr/bin/gcc ]; then
  echo "Building Gcc pass 2"
  src=$(ls -d $SOURCES/gcc*)
  cp -a $src/libgcc/Makefile.in $src/libgcc/Makefile.in.orig
  cp -a $src/libstdc++-v3/include/Makefile.in $src/libstdc++-v3/include/Makefile.in.orig
  sed '/thread_header =/s/@.*@/gthr-posix.h/' \
    -i libgcc/Makefile.in libstdc++-v3/include/Makefile.in
  enter_build && \
  $src/configure \
    --build=$($src/config.guess) \
    --host=$LFS_TGT \
    --target=$LFS_TGT \
    LDFLAGS_FOR_TARGET=-L$PWD/$LFS_TGT/libgcc \
    --prefix=/usr \
    --with-build-sysroot=$LFS \
    --enable-default-pie \
    --enable-default-ssp \
    --disable-nls \
    --disable-multilib \
    --disable-libatomic \
    --disable-libgomp \
    --disable-libquadmath \
    --disable-libsanitizer \
    --disable-libssp \
    --disable-libvtv \
    --enable-languages=c,c++ \
    && make $PROCS \
    && make DESTDIR=$LFS install || exit 1
  popd
  touch $LFS/.tmp-gcc
  ln -sv gcc $LFS/usr/bin/cc
fi
