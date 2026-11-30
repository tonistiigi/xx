#!/usr/bin/env bats

load 'assert'
load 'test_helper'

bats_require_minimum_version 1.5.0

@test "no_cmd" {
  run xx-apk
  assert_failure
  assert_output --partial "apk-tools"
}

@test "list-native" {
  run xx-apk list --installed
  assert_success
  assert_output --partial "busybox"
  assert_output --partial "alpine-baselayout"
}

@test "essentials" {
  run xx-apk list xx-c-essentials
  assert_success

  run xx-apk list xx-cxx-essentials
  assert_success
}

@test "essentials can be listed together" {
  run xx-apk list xx-c-essentials xx-cxx-essentials
  assert_success
  assert_output --partial "musl-dev"
  assert_output --partial "gcc"
  assert_output --partial "g++"
}

@test "trace goes to stderr" {
  run --separate-stderr xx-apk info -e busybox
  assert_success
  assert_output "busybox"
}

cross_install() {
  target="arm64"
  if [ "$(xx-info arch)" = "arm64" ]; then target="amd64"; fi
  export TARGETARCH=$target
  [ ! -d "/$(xx-info)" ]
  run xx-apk list --installed
  assert_success
  assert_output --partial "alpine-keys"
  refute_output --partial "alpine-baselayout"
  [ -d "/$(xx-info)" ]
  run cat /$(xx-info)/etc/apk/arch
  assert_output "$(xx-info alpine-arch)"
  run xx-apk add --no-cache zlib
  assert_success
  [ -f "/$(xx-info)/lib/libz.so.1" ] || [ -f "/$(xx-info)/usr/lib/libz.so.1" ]
  run xx-apk del zlib
  assert_success
  [ ! -f "/$(xx-info)/lib/libz.so.1" ] && [ ! -f "/$(xx-info)/usr/lib/libz.so.1" ]
  run xx-apk clean
  assert_success
  [ ! -d "/$(xx-info)" ]
  unset TARGETARCH
}

@test "cross" {
  cross_install
}

@test "cross on an Alpine derivative" {
  with_os_release dhi alpine "$(xx-info os-version)" cross_install
}

@test "skip-nolinux" {
  export TARGETOS="darwin"
  export TARGETARCH="amd64"
  run xx-apk add foo
  assert_success
  unset TARGETOS
  unset TARGETARCH
}
