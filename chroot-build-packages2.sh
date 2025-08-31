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

if [ -f /.tmp-sed ]; then
  pkgname=$(basename $(ls -d $SOURCES/sed*))
  EXTRA_PRE_INSTALL_COMMANDS="make html"
  EXTRA_POST_INSTALL_COMMANDS="install -d -m755 /usr/share/doc/$pkgname; install -m644 doc/sed.html /usr/share/doc/$pkgname"
  build_package_usr sed
  rm -f /.tmp-sed
fi
EXTRA_PRE_INSTALL_COMMANDS=
EXTRA_POST_INSTALL_COMMANDS=

if [ ! -x /usr/bin/killall ]; then
  build_package_usr psmisc
fi

if [ -f /.tmp-gettext ]; then
  build_package_usr_nostatic_docdir gettext
  chmod -v 0755 /usr/lib/preloadable_libintl.so
  rm -f /.tmp-gettext
fi

if [ -f /.tmp-bison ]; then
  build_package_usr_docdir bison
  rm -f /.tmp-bison
fi

if [ -f /.tmp-grep ]; then
  pushd $SOURCES/grep* || exit 1
  sed -i "s/echo/#echo/" src/egrep.sh
  popd
  build_package_usr grep
  rm -f /.tmp-grep
fi

if [ -f /.tmp-bash ]; then
  build_package_usr_docdir bash \
    --without-bash-malloc \
    --with-installed-readline
  rm -f /.tmp-bash
fi
