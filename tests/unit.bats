#!/usr/bin/env bats

# Unit tests for the pure product/release mapping helpers in commands/web/.utils.
# These need no DDEV/Docker: they source .utils in a subshell and assert on stdout.
#
# Run with bats-core; point BATS_LIB_PATH at the vendored libs, e.g.:
#   BATS_LIB_PATH=tests/libs bats tests/unit.bats

setup() {
  bats_load_library bats-assert
  bats_load_library bats-support

  DIR="$(cd "$(dirname "${BATS_TEST_FILENAME}")/.." >/dev/null 2>&1 && pwd)"
  export UTILS="${DIR}/commands/web/.utils"
}

# Call a helper in an isolated subshell so .utils' `set -e`/trap stay contained.
call() { run bash -c "source '${UTILS}'; $*"; }

@test "cohesivo releases are 6.0 only" {
  call 'release_options_for cohesivo'
  assert_success
  assert_output --partial "6.0 LTS:~6.0.0"
  assert_output --partial "6.0.x dev:~6.0.x-dev"
  assert_output --partial "6.0.x release:6.0.x release"
  refute_output --partial "5.0"
  refute_output --partial "4.6"
}

@test "legacy editions offer 4.6/5.0 and never 6.x" {
  for e in oss headless experience commerce; do
    call "release_options_for $e"
    assert_success
    assert_output --partial "5.0 LTS:~5.0.0"
    assert_output --partial "4.6 LTS:~4.6.0"
    # No 6.x release may leak in. (Can't refute bare "6.0": "~4.6.0" contains it.)
    refute_output --partial "~6.0"
    refute_output --partial "6.0.x"
  done
}

@test "default version per product" {
  call 'default_version_for cohesivo'
  assert_output "~6.0.0"
  call 'default_version_for experience'
  assert_output "5.0"
}

@test "product labels" {
  call 'product_label_for cohesivo'
  assert_output "Cohesivo"
  call 'product_label_for oss'
  assert_output "Ibexa OSS"
  call 'product_label_for commerce'
  assert_output "Ibexa DXP Commerce"
}

@test "cloud config: 6.0 (Cohesivo) uses upsun" {
  call 'cloud_config_for "~6.0.0"'
  assert_output "upsun"
  call 'cloud_config_for "~6.0.x-dev"'
  assert_output "upsun"
  call 'cloud_config_for "6.0.1"'
  assert_output "upsun"
}

@test "cloud config: existing 5.0/4.6 behaviour preserved" {
  call 'cloud_config_for "~5.0.0"'
  assert_output "upsun"
  call 'cloud_config_for "5.0.6"'
  assert_output "upsun"
  call 'cloud_config_for "~4.6.0"'
  assert_output "platformsh"
}
