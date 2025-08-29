#!/bin/sh

test -z $TOOLS && exit 1
test -z $SOURCES && exit 1

mkdir -p $TOOLS
GCC=`ls -d $SOURCES/gcc*`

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
