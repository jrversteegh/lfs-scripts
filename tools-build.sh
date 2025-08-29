#!/bin/sh

test -z $TOOLS && exit 1
test -z $SOURCES && exit 1

mkdir -p $TOOLS
GCC=`ls -d $SOURCES/gcc*`

# binutils
if [ ! -f $TOOLS/bin/$LFS_TGT-as ]; then
  rm -rf build && mkdir -p build && pushd build && \
  $SOURCES/binutils*/configure \
    --prefix=$TOOLS \
    --target=$LFS_TGT \
    --disable-nls \
    --enable-gprofng=no \
    --disable-werror \
    --enable-new-dtags \
    --enable-default-hash-style=gnu \
    && make \
    && make install || exit 1
  popd
fi

rsync -a $SOURCES/gmp*/ $GCC/gmp/
rsync -a $SOURCES/mpc*/ $GCC/mpc/
rsync -a $SOURCES/mpfr*/ $GCC/mpfr/

# gcc
if [ ! -f $TOOLS/bin/$LFS_TGT-gcc ]; then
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
    && make \
    && make install || exit 1
  popd
fi
cat $GCC/gcc/limitx.h $GCC/gcc/glimits.h $GCC/gcc/limity.h > \
  `dirname $($LFS_TGT-gcc -print-libgcc-file-name)`/include/limits.h
 
# kernel headers
if [ ! -f $LFS/usr/include/asm/errno.h ]; then
  pushd $SOURCES/linux*
  make mrproper
  make headers
  find usr/include -type f ! -name '*.h' -delete
  cp -rv usr/include $LFS/usr
  popd
fi

# LSB compliance
if [ ! -L $LFS/lib/ld-lsb-x86-64.so.3 ]; then
  ln -sfv ld-linux-x86-64.so.2 $LFS/lib/ld-lsb-x86-64.so.3
fi

# glibc
if [ ! -f $LFS/usr/lib/libc ]; then
  rm -rf build && mkdir -p build && pushd build && \
  $SOURCES/glibc*/configure \
    --prefix=/usr \
    --host=$LFS_TGT \
    --build=$($SOURCES/glibc*/scripts/config.guess) \
    --enable-kernel=5.4 \
    --with-headers=$LFS/usr/include \
    --disable-nscd \
    libc_cv_slibdir=/usr/lib \
    && make \
    && make DESTDIR=$LFS install || exit 1
  popd
  sed '/RTLDLIST=/s@/usr@@g' -i $LFS/usr/bin/ldd
fi

echo 'int main(){}' | $LFS_TGT-gcc -xc - || exit 2
readelf -l a.out | grep ld-linux || exit 3
rm -v a.out
