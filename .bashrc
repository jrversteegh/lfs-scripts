# append to the history file, don't overwrite it
shopt -s histappend

# for setting history length see HISTSIZE and HISTFILESIZE in bash(1)
HISTSIZE=1000
HISTFILESIZE=2000

# check the window size after each command and, if necessary,
# update the values of LINES and COLUMNS.
shopt -s checkwinsize

if [[ ${EUID} == 0 ]] ; then
  PS1='${debian_chroot:+($debian_chroot)}\[\033[01;30m\]\t-\[\033[00m\]\[\033[01;31m\]\h\[\033[01;34m\] \W \$\[\033[00m\]'
else
  PS1='${debian_chroot:+($debian_chroot)}\[\033[01;30m\]\t-\[\033[00m\]\[\033[01;32m\]\u@\h\[\033[00m\] \[\033[01;34m\]\w\[\033[00m\] \[\033[01;34m\]\$\[\033[00m\] '
fi

if ! shopt -oq posix; then
  if [ -f /usr/share/bash-completion/bash_completion ]; then
    . /usr/share/bash-completion/bash_completion
  elif [ -f /etc/bash_completion ]; then
    . /etc/bash_completion
  fi
fi

# enable color support of ls and also add handy aliases
if [ -x /usr/bin/dircolors ]; then
    test -r ~/.dircolors && eval "$(dircolors -b ~/.dircolors)" || eval "$(dircolors -b)"
    alias ls='ls --color=auto'
    alias grep='grep --color=auto'
    alias fgrep='fgrep --color=auto'
    alias egrep='egrep --color=auto'
fi

alias ll='ls -l'
alias la='ls -lA'
set +h
umask 022
#LFS=/tmp/lfs
#mkdir -p $LFS
LFS=/mnt/lfs
SOURCES=$LFS/sources
TOOLS=$LFS/tools
SANDBOX=/mnt/sandbox
LC_ALL=POSIX
LFS_TGT=$(uname -m)-lfs-linux-gnu
PATH=/usr/bin
if [ ! -L /bin ]; then PATH=/bin:$PATH; fi
PATH=$TOOLS/bin:$PATH
CONFIG_SITE=$LFS/usr/share/config.site
MAKE_FLAGS=-j`nproc`
export LFS SOURCES TOOLS LC_ALL LFS_TGT PATH CONFIG_SITE MAKE_FLAGS
