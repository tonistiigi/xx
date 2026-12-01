#!/usr/bin/env bats

load 'assert'
load 'test_helper'

@test "no_cmd" {
  run xx-apt
  assert_failure
  assert_output --partial "Usage: apt"
}

@test "apt-get-passthrough" {
  # "check" is only implemented by apt-get, apt rejects it
  run xx-apt-get check
  assert_success

  run xx-apt check
  assert_failure
}

@test "native" {
  run xx-apt show file
  assert_success
  assert_line "Package: file"

  run xx-apt show libc6-dev
  assert_success
  assert_line "Package: libc6-dev"

  run xx-apt show gcc
  assert_success
  assert_line "Package: gcc"
}

@test "essentials" {
  run xx-apt show xx-c-essentials
  assert_success

  run xx-apt show xx-cxx-essentials
  assert_success
}

@test "essentials use default gcc version" {
  ver=$(apt-cache depends gcc | sed -n 's/^ *Depends: gcc-\([0-9][0-9]*\)$/\1/p' | head -n 1)
  run xx-apt show xx-c-essentials
  assert_success
  assert_output --partial " show libc6-dev libgcc-${ver}-dev"
}

@test "fix-source-file-deb822" {
  f="$BATS_TEST_TMPDIR/test.sources"
  cat >"$f" <<EOF
Types: deb deb-src
URIs: http://archive.ubuntu.com/ubuntu/
Suites: noble noble-updates
Components: main universe

Types: deb
URIs: http://security.ubuntu.com/ubuntu/
Suites: noble-security
Components: main universe
EOF

  run xx-apt --fix-source-file "$f" arm64
  assert_success
  # rerunning must not duplicate the fields
  run xx-apt --fix-source-file "$f" arm64
  assert_success

  run diff "$f" - <<EOF
Types: deb deb-src
Architectures: arm64
URIs: http://archive.ubuntu.com/ubuntu/
Suites: noble noble-updates
Components: main universe

Types: deb
Architectures: arm64
URIs: http://security.ubuntu.com/ubuntu/
Suites: noble-security
Components: main universe
EOF
  assert_success
}

@test "fix-source-file-classic" {
  f="$BATS_TEST_TMPDIR/sources.list"
  cat >"$f" <<EOF
deb http://archive.ubuntu.com/ubuntu/ noble main universe
deb-src http://archive.ubuntu.com/ubuntu/ noble main universe
# deb http://archive.ubuntu.com/ubuntu/ noble-backports main
deb [arch=riscv64] http://ports.ubuntu.com/ubuntu-ports/ noble main
EOF

  run xx-apt --fix-source-file "$f" arm64
  assert_success
  run xx-apt --fix-source-file "$f" arm64
  assert_success

  run diff "$f" - <<EOF
deb [arch=arm64] http://archive.ubuntu.com/ubuntu/ noble main universe
deb-src [arch=arm64] http://archive.ubuntu.com/ubuntu/ noble main universe
# deb [arch=arm64] http://archive.ubuntu.com/ubuntu/ noble-backports main
deb [arch=riscv64] http://ports.ubuntu.com/ubuntu-ports/ noble main
EOF
  assert_success
}

@test "amd64" {
  export TARGETARCH=amd64
  if ! xx-info is-cross; then skip; fi

  run xx-apt show file
  assert_success
  assert_line "Package: file:amd64"

  run xx-apt show libc6-dev
  assert_success
  assert_line "Package: libc6-dev:amd64"

  export XX_APT_PREFER_CROSS=1
  run xx-apt show libc6-dev
  assert_success
  assert_line "Package: libc6-dev-amd64-cross"
  unset XX_APT_PREFER_CROSS

  run xx-apt show gcc
  assert_success
  assert_line "Package: gcc-x86-64-linux-gnu"
}

@test "arm64" {
  export TARGETARCH=arm64
  if ! xx-info is-cross; then return; fi

  run xx-apt show file
  assert_success
  assert_line "Package: file:arm64"

  run xx-apt show libc6-dev
  assert_success
  assert_line "Package: libc6-dev:arm64"

  export XX_APT_PREFER_CROSS=1
  run xx-apt show libc6-dev
  assert_success
  assert_line "Package: libc6-dev-arm64-cross"
  unset XX_APT_PREFER_CROSS

  run xx-apt show gcc
  assert_success
  assert_line "Package: gcc-aarch64-linux-gnu"
}

@test "arm" {
  export TARGETARCH=arm
  if ! xx-info is-cross; then return; fi

  run xx-apt show file
  assert_success
  assert_line "Package: file:armhf"

  run xx-apt show libc6-dev
  assert_success
  assert_line "Package: libc6-dev:armhf"

  export XX_APT_PREFER_CROSS=1
  run xx-apt show libc6-dev
  assert_success
  assert_line "Package: libc6-dev-armhf-cross"
  unset XX_APT_PREFER_CROSS

  run xx-apt show gcc
  assert_success
  assert_line "Package: gcc-arm-linux-gnueabihf"
}

@test "armv6" {
  export TARGETARCH=arm
  export TARGETVARIANT=v6
  if ! xx-info is-cross; then return; fi
  if ! supportArmel; then skip "armel not supported"; fi

  run xx-apt show file
  assert_success
  assert_line "Package: file:armel"

  run xx-apt show libc6-dev
  assert_success
  assert_line "Package: libc6-dev:armel"

  export XX_APT_PREFER_CROSS=1
  run xx-apt show libc6-dev
  assert_success
  assert_line "Package: libc6-dev-armel-cross"
  unset XX_APT_PREFER_CROSS

  run xx-apt show gcc
  assert_success
  assert_line "Package: gcc-arm-linux-gnueabi"
  unset TARGETVARIANT
}

@test "s390x" {
  export TARGETARCH=s390x
  if ! xx-info is-cross; then return; fi

  run xx-apt show file
  assert_success
  assert_line "Package: file:s390x"

  run xx-apt show libc6-dev
  assert_success
  assert_line "Package: libc6-dev:s390x"

  export XX_APT_PREFER_CROSS=1
  run xx-apt show libc6-dev
  assert_success
  assert_line "Package: libc6-dev-s390x-cross"
  unset XX_APT_PREFER_CROSS

  # buster has no gcc package for arm64
  if [ "$(uname -m)" == "aarch64" ] && [ "$(cat /etc/debian_version | cut -d. -f 1)" = "10" ]; then
    return
  fi

  run xx-apt show gcc
  assert_success
  assert_line "Package: gcc-s390x-linux-gnu"
}

@test "ppc64le" {
  export TARGETARCH=ppc64le
  if ! xx-info is-cross; then return; fi

  run xx-apt show file
  assert_success
  assert_line "Package: file:ppc64el"

  run xx-apt show libc6-dev
  assert_success
  assert_line "Package: libc6-dev:ppc64el"

  export XX_APT_PREFER_CROSS=1
  run xx-apt show libc6-dev
  assert_success
  assert_line "Package: libc6-dev-ppc64el-cross"
  unset XX_APT_PREFER_CROSS

  # buster has no gcc package for arm64
  if [ "$(uname -m)" == "aarch64" ] && [ "$(cat /etc/debian_version | cut -d. -f 1)" = "10" ]; then
    return
  fi

  run xx-apt show gcc
  assert_success
  assert_line "Package: gcc-powerpc64le-linux-gnu"
}

@test "386" {
  export TARGETARCH=386
  if ! xx-info is-cross; then return; fi

  run xx-apt show file
  assert_success
  assert_line "Package: file:i386"

  run xx-apt show libc6-dev
  assert_success
  assert_line "Package: libc6-dev:i386"

  export XX_APT_PREFER_CROSS=1
  run xx-apt show libc6-dev
  assert_success
  assert_line "Package: libc6-dev-i386-cross"
  unset XX_APT_PREFER_CROSS

  run xx-apt show gcc
  assert_success
  assert_line "Package: gcc-i686-linux-gnu"
}

@test "mips cross-toolchain from the host archive" {
  export TARGETPLATFORM=linux/mipsle
  if ! xx-info is-cross; then skip; fi
  if ! apt-cache show g++-mipsel-linux-gnu >/dev/null 2>&1; then
    skip "MIPS cross-compiler unavailable in the host archive"
  fi
  arches=$(dpkg --print-foreign-architectures)
  run xx-apt-get install -y g++ xx-c-essentials xx-cxx-essentials
  assert_success
  assert_equal "$(dpkg --print-foreign-architectures)" "$arches"
  echo 'int main() { return 0; }' | mipsel-linux-gnu-g++ -x c++ - -o "$BATS_TEST_TMPDIR/main"
  run xx-verify "$BATS_TEST_TMPDIR/main"
  assert_success
}

@test "riscv64" {
  if ! supportRiscV; then
    skip "RISC-V not supported"
  fi

  export TARGETARCH=riscv64
  if ! xx-info is-cross; then return; fi

  run xx-apt show file
  assert_success
  assert_line "Package: file:riscv64"

  run xx-apt show libc6-dev
  assert_success
  assert_line "Package: libc6-dev:riscv64"

  export XX_APT_PREFER_CROSS=1
  run xx-apt show libc6-dev
  assert_success
  assert_line "Package: libc6-dev-riscv64-cross"
  unset XX_APT_PREFER_CROSS

  run xx-apt show gcc
  assert_success
  assert_line "Package: gcc-riscv64-linux-gnu"
}

@test "skip-nolinux" {
  export TARGETOS="darwin"
  export TARGETARCH="amd64"
  run xx-apt install foo
  assert_success
  unset TARGETOS
  unset TARGETARCH
}

@test "checkpkg" {
  run apt show wget
  assert_success
  run apt show wget-notexist
  assert_failure
}

@test "print-source-file" {
  run xx-apt --print-source-file
  assert_success
  assert_output --partial "/etc/apt/sources.list"

  run test -e "$(xx-apt --print-source-file)"
  assert_success
}
