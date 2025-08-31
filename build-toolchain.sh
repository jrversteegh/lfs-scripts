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

def_make_tools() {
  make $PROCS && make install
}

def_make_lfs() {
  make $PROCS && make DESTDIR=$LFS $1 install
}

# Binutils pass 1
if [ ! -f $TOOLS/bin/$LFS_TGT-as ]; then
  echo "Building Binutils"
  enter_build && \
  $SOURCES/binutils*/configure \
    --prefix=$TOOLS \
    --target=$LFS_TGT \
    --disable-nls \
    --enable-gprofng=no \
    --disable-werror \
    --enable-new-dtags \
    --enable-default-hash-style=gnu \
    && def_make_tools || exit 1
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

  enter_build && \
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
    && def_make_tools || exit 1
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
  case $(uname -m) in
    i?86) ln -sfv ld-linux.so.2 $LFS/lib/ld-lsb.so.3
      ;;
    x86_64) ln -sfv ../lib/ld-linux-x86-64.so.2 $LFS/lib64
            ln -sfv ../lib/ld-linux-x86-64.so.2 $LFS/lib64/ld-lsb-x86-64.so.3
      ;;
  esac
fi

# glibc
if [ ! -f $LFS/usr/lib/libc.so ]; then
  enter_build && \
  echo "rootsbindir=/usr/sbin" > configparms && \
  $SOURCES/glibc*/configure \
    --prefix=/usr \
    --host=$LFS_TGT \
    --build=$($SOURCES/glibc*/scripts/config.guess) \
    --enable-kernel=5.4 \
    --with-headers=$LFS/usr/include \
    --disable-nscd \
    libc_cv_slibdir=/usr/lib \
    && def_make_lfs || exit 1
  popd
  touch $LFS/.tmp-glibc
  sed '/RTLDLIST=/s@/usr@@g' -i $LFS/usr/bin/ldd
fi

# Test if we can compile a program
echo "Checking if compiler works"
echo 'int main(){}' | $LFS_TGT-gcc -xc - || exit 2
readelf -l a.out | grep ld-linux || exit 3
rm -v a.out

# libstdc++
if [ ! -e $LFS/usr/lib/libstdc++.so ]; then
  echo "Building libstdc++"
  enter_build && \
  $GCC/libstdc++-v3/configure \
    --prefix=/usr \
    --host=$LFS_TGT \
    --build=$($GCC/config.guess) \
    --disable-multilib \
    --disable-nls \
    --disable-libstdcxx-pch \
    --with-gxx-include-dir=/tools/$LFS_TGT/include/c++/14.2.0 \
    && def_make_lfs || exit 1
  popd
  touch $LFS/.tmp-libstdc++
fi
