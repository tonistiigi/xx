#!/usr/bin/env bats

load 'assert'
load 'test_helper'

@test "arch os filled" {
  assert_equal "$(uname -m)" "$(xx-info march)"
  assert_equal "linux" "$(xx-info os)"
}

@test "os-version" {
  run xx-info os-version
  assert_success
  if grep 'PRETTY_NAME=".*/sid"$' /etc/os-release >/dev/null 2>/dev/null; then
    skip "VERSION_ID not set for unstable repo"
  fi
  [ "$output" != "" ]
}

@test "missing os-release uses generic linux fallback" {
  if [ ! -e /etc/os-release ]; then
    skip "/etc/os-release already missing"
  fi

  mv /etc/os-release /tmp/os-release.bak
  TARGETPLATFORM=linux/arm64 run xx-info triple
  mv /tmp/os-release.bak /etc/os-release

  assert_success
  assert_output "aarch64-unknown-linux-gnu"
}

@test "use the first supported ID_LIKE for a derivative" {
  TARGETPLATFORM=linux/amd64 run with_os_release dhi "unlisted alpine debian" 3.24 xx-info env
  assert_success
  assert_line "XX_VENDOR=alpine"
  assert_line "XX_LIBC=musl"
  assert_line "XX_TRIPLE=x86_64-alpine-linux-musl"
  assert_line "XX_PKG_ARCH=x86_64"
  assert_line "XX_OS_VERSION=3.24"

  TARGETPLATFORM=linux/arm/v7 run with_os_release dhi debian 13 xx-info env
  assert_success
  assert_line "XX_VENDOR=debian"
  assert_line "XX_LIBC=gnu"
  assert_line "XX_TRIPLE=arm-linux-gnueabihf"
  assert_line "XX_PKG_ARCH=armhf"
}

@test "prefer a supported ID and preserve an unrecognized ID without a supported relative" {
  run with_os_release ubuntu debian 24.04 xx-info vendor
  assert_success
  assert_output "ubuntu"

  TARGETPLATFORM=linux/amd64 run with_os_release custom unlisted 1 xx-info triple
  assert_success
  assert_output "x86_64-custom-linux-gnu"
}

@test "vendor override selects the package architecture while libc follows the distro" {
  TARGETPLATFORM=linux/arm/v7 XX_VENDOR=rocky run with_os_release dhi alpine 3.24 xx-info env
  assert_success
  assert_line "XX_VENDOR=rocky"
  assert_line "XX_LIBC=musl"
  assert_line "XX_TRIPLE=arm-linux-musleabihf"
  assert_line "XX_PKG_ARCH=armv7hl"
}

@test "is-cross" {
  run xx-info is-cross
  assert_failure
  if [ "$(uname -m)" != "x86_64" ]; then
    TARGETARCH=amd64 run xx-info is-cross
  else
    TARGETARCH=arm64 run xx-info is-cross
  fi
  assert_success
  TARGETARCH=$(xx-info arch) run xx-info is-cross
  assert_failure
}

@test "parse platform" {
  TARGETPLATFORM=foo/bar run xx-info os
  assert_success
  assert_output "foo"

  TARGETPLATFORM=foo/bar run xx-info arch
  assert_success
  assert_output "bar"
}

@test "unmapped targets fail for mapped outputs" {
  TARGETPLATFORM=linux/ppc64 run xx-info triple
  assert_failure
  assert_output --partial "unsupported target: os=linux arch=ppc64"

  TARGETPAIR=linux-amd64v3 run xx-info
  assert_failure
  assert_output --partial "unsupported target: os=linux arch=amd64v3"

  tmpbin="$BATS_TEST_TMPDIR/bin"
  mkdir -p "$tmpbin"
  cat >"$tmpbin/uname" <<'EOF'
#!/usr/bin/env sh
if [ "$1" = "-m" ]; then
  echo not-a-machine
  exit 0
fi
exec /bin/uname "$@"
EOF
  chmod +x "$tmpbin/uname"

  PATH="$tmpbin:$PATH" run xx-info triple
  assert_failure
  assert_output --partial "unsupported target: os=linux arch=unknown"
}

@test "default arm variant" {
  assert_equal "" "$(TARGETARCH=amd64 xx-info variant)"
  assert_equal "v7" "$(TARGETARCH=arm xx-info variant)"
}

@test "invalid-command" {
  run xx-info something
  assert_failure
}

@test "aarch64" {
  assert_equal "aarch64" "$(TARGETPLATFORM=linux/arm64 xx-info march)"
}

@test "arm" {
  assert_equal "armv7l" "$(TARGETPLATFORM=linux/arm xx-info march)"
}

@test "armv6" {
  assert_equal "armv6l" "$(TARGETPLATFORM=linux/arm/v6 xx-info march)"
}

@test "armv5" {
  assert_equal "armv5l" "$(TARGETPLATFORM=linux/arm/v5 xx-info march)"
}

@test "amd64" {
  assert_equal "x86_64" "$(TARGETPLATFORM=linux/amd64 xx-info march)"
}

@test "386" {
  assert_equal "i386" "$(TARGETPLATFORM=linux/386 xx-info march)"
}

@test "riscv64" {
  assert_equal "riscv64" "$(TARGETPLATFORM=linux/riscv64 xx-info march)"
}

@test "s390x" {
  assert_equal "s390x" "$(TARGETPLATFORM=linux/s390x xx-info march)"
}

@test "ppc64le" {
  assert_equal "ppc64le" "$(TARGETPLATFORM=linux/ppc64le xx-info march)"
}

@test "loong64" {
  assert_equal "loongarch64" "$(TARGETPLATFORM=linux/loong64 xx-info march)"
}

@test "mips" {
  assert_equal "mips" "$(TARGETPLATFORM=linux/mips xx-info march)"
}

@test "mipsle" {
  assert_equal "mipsle" "$(TARGETPLATFORM=linux/mipsle xx-info march)"
}

@test "mips64" {
  assert_equal "mips64" "$(TARGETPLATFORM=linux/mips64 xx-info march)"
}

@test "mips64le" {
  assert_equal "mips64le" "$(TARGETPLATFORM=linux/mips64le xx-info march)"
}

@test "parse pair" {
  TARGETPAIR=linux-amd64 run xx-info os
  assert_success
  assert_output "linux"

  TARGETPAIR=linux-arm64 run xx-info arch
  assert_success
  assert_output "arm64"

  variant=v6 TARGETPAIR=linux-arm64 run xx-info variant
  assert_success
  assert_output ""

  TARGETPAIR=linux-armv7 run xx-info arch
  assert_success
  assert_output "arm"

  TARGETPAIR=linux-armv7 run xx-info
  assert_success
  assert_output "$(TARGETPLATFORM=linux/arm xx-info)"

  TARGETPAIR=linux-armv5 run xx-info
  assert_success
  assert_output "$(TARGETPLATFORM=linux/arm/v5 xx-info)"

  TARGETPAIR=linux-ppc64le run xx-info
  assert_success
  assert_output "$(TARGETPLATFORM=linux/ppc64le xx-info)"

  TARGETPAIR=linux-s390x run xx-info
  assert_success
  assert_output "$(TARGETPLATFORM=linux/s390x xx-info)"

  TARGETPAIR=linux-riscv64 run xx-info
  assert_success
  assert_output "$(TARGETPLATFORM=linux/riscv64 xx-info)"

  TARGETPAIR=linux-loong64 run xx-info
  assert_success
  assert_output "$(TARGETPLATFORM=linux/loong64 xx-info)"

  TARGETPAIR=linux-mips run xx-info
  assert_success
  assert_output "$(TARGETPLATFORM=linux/mips xx-info)"

  TARGETPAIR=linux-mipsle run xx-info
  assert_success
  assert_output "$(TARGETPLATFORM=linux/mipsle xx-info)"

  TARGETPAIR=linux-mips64 run xx-info
  assert_success
  assert_output "$(TARGETPLATFORM=linux/mips64 xx-info)"

  TARGETPAIR=linux-mips64le run xx-info
  assert_success
  assert_output "$(TARGETPLATFORM=linux/mips64le xx-info)"
}

@test "windows" {
  assert_equal "x86_64-w64-mingw32" "$(TARGETPLATFORM=windows/amd64 xx-info triple)"
  assert_equal "windows" "$(TARGETPLATFORM=windows/amd64 xx-info os)"
  assert_equal "amd64" "$(TARGETPLATFORM=windows/amd64 xx-info arch)"
  assert_equal "x86_64" "$(TARGETPLATFORM=windows/amd64 xx-info march)"
  assert_equal "aarch64" "$(TARGETPLATFORM=windows/arm64 xx-info march)"

  assert_equal "aarch64-w64-mingw32" "$(TARGETPLATFORM=windows/arm64 xx-info triple)"
  assert_equal "armv7-w64-mingw32" "$(TARGETPLATFORM=windows/arm xx-info triple)"
  assert_equal "i686-w64-mingw32" "$(TARGETPLATFORM=windows/386 xx-info triple)"
}
