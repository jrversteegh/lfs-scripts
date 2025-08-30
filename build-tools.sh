#!/bin/sh

test -z $TOOLS && exit 1
test -z $SOURCES && exit 1

mkdir -p $TOOLS
GCC=`ls -d $SOURCES/gcc*`
PROCS="-j$(nproc)"

# binutils
if [ ! -f $TOOLS/bin/$LFS_TGT-as ]; then
  echo "Building Binutils"
  rm -rf build && mkdir -p build && pushd build && \
  $SOURCES/binutils*/configure \
    --prefix=$TOOLS \
    --target=$LFS_TGT \
    --disable-nls \
    --enable-gprofng=no \
    --disable-werror \
    --enable-new-dtags \
    --enable-default-hash-style=gnu \
    && make $PROCS \
    && make install || exit 1
  popd
fi

rsync -a $SOURCES/gmp*/ $GCC/gmp/
rsync -a $SOURCES/mpc*/ $GCC/mpc/
rsync -a $SOURCES/mpfr*/ $GCC/mpfr/

# gcc
if [ ! -f $TOOLS/bin/$LFS_TGT-gcc ]; then
  echo "Building Gcc pass 1"
  # Avoid lib64 dir
  pushd $GCC
  case $(uname -m) in
    x86_64)
      sed -e '/m64=/s/lib64/lib/' \
          -i.orig gcc/config/i386/t-linux64
    ;;
  esac
  popd

  rm -rf build && mkdir -p build && pushd build && \
  $GCC/configure \
    --prefix=$TOOLS \
    --target=$LFS_TGT \
    --with-glibc-version=2.41 \
    --with-sysroot=$LFS \
    --with-newlib \
    --without-headers \
    --enable-default-pie \
    --enable-default-ssp \
    --disable-nls \
    --disable-shared \
    --disable-multilib \
    --disable-threads \
    --disable-libatomic \
    --disable-libgomp \
    --disable-libquadmath \
    --disable-libssp \
    --disable-libvtv \
    --disable-libstdcxx \
    --enable-languages=c,c++ \
    && make $PROCS \
    && make install || exit 1
  popd
fi
cat $GCC/gcc/limitx.h $GCC/gcc/glimits.h $GCC/gcc/limity.h > \
  `dirname $($LFS_TGT-gcc -print-libgcc-file-name)`/include/limits.h
 
# kernel headers
if [ ! -f $LFS/usr/include/asm/errno.h ]; then
  echo "Extracting kernel headers"
  pushd $SOURCES/linux*
  make mrproper
  make headers
  find usr/include -type f ! -name '*.h' -delete
  cp -rv usr/include $LFS/usr
  popd
fi

# LSB compliance
if [ ! -L $LFS/lib/ld-lsb-x86-64.so.3 ]; then
  echo "Setup LSB compliance"
  ln -sfv ld-linux-x86-64.so.2 $LFS/lib/ld-lsb-x86-64.so.3
fi

# glibc
if [ ! -f $LFS/usr/lib/libc.so ]; then
  rm -rf build && mkdir -p build && pushd build && \
  $SOURCES/glibc*/configure \
    --prefix=/usr \
    --host=$LFS_TGT \
    --build=$($SOURCES/glibc*/scripts/config.guess) \
    --enable-kernel=5.4 \
    --with-headers=$LFS/usr/include \
    --disable-nscd \
    libc_cv_slibdir=/usr/lib \
    && make $PROCS \
    && make DESTDIR=$LFS install || exit 1
  popd
  sed '/RTLDLIST=/s@/usr@@g' -i $LFS/usr/bin/ldd
fi

# Test if we can compile a program
echo "Checking if compiler works"
echo 'int main(){}' | $LFS_TGT-gcc -xc - || exit 2
readelf -l a.out | grep ld-linux || exit 3
rm -v a.out

# libstdc++
if [ ! -f $LFS/usr/lib/libstdc++.a ]; then
  echo "Building libstdc++"
  rm -rf build && mkdir -p build && pushd build && \
  $GCC/libstdc++-v3/configure \
    --prefix=/usr \
    --host=$LFS_TGT \
    --build=$($GCC/config.guess) \
    --disable-multilib \
    --disable-nls \
    --disable-libstdcxx-pch \
    --with-gxx-include-dir=/tools/$LFS_TGT/include/c++/14.2.0 \
    && make $PROCS \
    && make DESTDIR=$LFS install || exit 1
  popd
fi

# M4
if [ ! -f $LFS/usr/bin/m4 ]; then
  echo "Building M4"
  rm -rf build && mkdir -p build && pushd build && \
  $SOURCES/m4*/configure \
    --prefix=/usr \
    --host=$LFS_TGT \
    --build=$($SOURCES/m4*/config.guess) \
    && make $PROCS \
    && make DESTDIR=$LFS install || exit 1
  popd
fi

# Ncurses
if [ ! -L $LFS/usr/lib/libncursesw.so ]; then
  echo "Building Ncurses"
  rm -rf build && mkdir -p build && pushd build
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
    && make $PROCS \
    && make DESTDIR=$LFS TIC_PATH=$(pwd)/tic/progs/tic install || exit 1
    ln -sv libncursesw.so $LFS/usr/lib/libncurses.so
    sed -e 's/^#if.*XOPEN.*$/#if 1/' -i $LFS/usr/include/curses.h || exit 2
  popd
fi

# Bash
if [ ! -f $LFS/usr/bin/bash ]; then
  echo "Building Bash"
  rm -rf build && mkdir -p build && pushd build && \
  $SOURCES/bash*/configure \
    --prefix=/usr \
    --host=$LFS_TGT \
    --build=$(sh $SOURCES/bash*/support/config.guess) \
    --without-bash-malloc \
    && make $PROCS \
    && make DESTDIR=$LFS install || exit 1
  ln -sv bash $LFS/bin/sh
  popd
fi

# Coreutils
if [ ! -f $LFS/usr/sbin/chroot ]; then
  echo "Building Coreutils"
  src=$(ls -d $SOURCES/coreutils*)
  pushd $src \
  && autoreconf -fv \
  && automake -af || exit 5
  popd
  rm -rf build && mkdir -p build && pushd build && \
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
fi

# Diffutils
if [ ! -f $LFS/usr/bin/diff ]; then
  echo "Building Diffutils"
  rm -rf build && mkdir -p build && pushd build && \
  $SOURCES/diffutils*/configure \
    --prefix=/usr \
    --host=$LFS_TGT \
    --build=$(sh $SOURCES/diffutils*/build-aux/config.guess) \
    && make $PROCS \
    && make DESTDIR=$LFS install || exit 1
  popd
fi

# File
if [ ! -f $LFS/usr/bin/file ]; then
  echo "Building File"
  rm -rf build && mkdir -p build && pushd build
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
fi

# Findutils
if [ ! -f $LFS/usr/bin/find ]; then
  echo "Building Find"
  rm -rf build && mkdir -p build && pushd build && \
  $SOURCES/findutils*/configure \
    --prefix=/usr \
    --host=$LFS_TGT \
    --build=$($SOURCES/findutils*/build-aux/config.guess) \
    --localstatedir=/var/lib/locate \
    && make $PROCS \
    && make DESTDIR=$LFS install || exit 1
  popd
fi

# Gawk
if [ ! -f $LFS/usr/bin/gawk ]; then
  echo "Building Gawk"
  src=$(ls -d $SOURCES/gawk*)
  cp -a $src/Makefile.in $src/Makefile.in.orig
  sed -i 's/extras//' $src/Makefile.in
  rm -rf build && mkdir -p build && pushd build && \
  $src/configure \
    --prefix=/usr \
    --host=$LFS_TGT \
    --build=$($SOURCES/gawk*/build-aux/config.guess) \
    && make $PROCS \
    && make DESTDIR=$LFS install || exit 1
  popd
fi

# grep
if [ ! -f $LFS/usr/bin/grep ]; then
  echo "Building Grep"
  rm -rf build && mkdir -p build && pushd build && \
  $SOURCES/grep*/configure \
    --prefix=/usr \
    --host=$LFS_TGT \
    --build=$($SOURCES/grep*/build-aux/config.guess) \
    && make $PROCS \
    && make DESTDIR=$LFS install || exit 1
  popd
fi

# gzip
if [ ! -f $LFS/usr/bin/gzip ]; then
  echo "Building Gzip"
  rm -rf build && mkdir -p build && pushd build && \
  $SOURCES/gzip*/configure \
    --prefix=/usr \
    --host=$LFS_TGT \
    && make $PROCS \
    && make DESTDIR=$LFS install || exit 1
  popd
fi

# Make
if [ ! -f $LFS/usr/bin/make ]; then
  echo "Building Make"
  rm -rf build && mkdir -p build && pushd build && \
  $SOURCES/make*/configure \
    --prefix=/usr \
    --host=$LFS_TGT \
    --build=$($SOURCES/make*/build-aux/config.guess) \
    --without-guile \
    && make $PROCS \
    && make DESTDIR=$LFS install || exit 1
  popd
fi

def_install() {
  pkg=$1
  if [ ! -f $LFS/usr/bin/$pkg ]; then
    echo "Building $pkg"
    src=$(ls -d $SOURCES/$pkg*)
    rm -rf build && mkdir -p build && pushd build && \
    $src/configure \
      --prefix=/usr \
      --host=$LFS_TGT \
      --build=$($src/build-aux/config.guess) \
      && make $PROCS \
      && make DESTDIR=$LFS install || exit 1
    popd
  fi
}

# Patch
def_install patch

# Sed
def_install sed

# Tar
def_install tar

# Xz
if [ ! -f $LFS/usr/bin/xz ]; then
  echo "Building Xz"
  rm -rf build && mkdir -p build && pushd build && \
  $SOURCES/xz*/configure \
    --prefix=/usr \
    --host=$LFS_TGT \
    --build=$($SOURCES/xz*/build-aux/config.guess) \
    --disable-static \
    --docdir=/usr/share/doc/$(basename $SOURCES/xz*) \
    && make $PROCS \
    && make DESTDIR=$LFS install || exit 1
  popd
  rm -v $LFS/usr/lib/liblzma.la
fi

# Binutils
if [ ! -f $LFS/usr/bin/as ]; then
  echo "Building Binutils"
  src=$(ls -d $SOURCES/binutils*)
  cp -a $src/ltmain.sh $src/ltmain.sh.orig
  sed '6031s/$add_dir//' -i $src/ltmain.sh
  rm -rf build && mkdir -p build && pushd build && \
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
  rm -v $LFS/usr/lib/lib{bfd,ctf,ctf-nobfd,opcodes,sframe}.{a,la}
fi

# gcc pass 2
if [ ! -f $LFS/usr/bin/gcc ]; then
  echo "Building Gcc pass 2"
  src=$(ls -d $SOURCES/gcc*)
  cp -a $src/libgcc/Makefile.in $src/libgcc/Makefile.in.orig
  cp -a $src/libstdc++-v3/include/Makefile.in $src/libstdc++-v3/include/Makefile.in.orig
  sed '/thread_header =/s/@.*@/gthr-posix.h/' \
    -i libgcc/Makefile.in libstdc++-v3/include/Makefile.in
  rm -rf build && mkdir -p build && pushd build && \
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
  ln -sv gcc $LFS/usr/bin/cc
fi
