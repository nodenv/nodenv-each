#!/usr/bin/env bats

load ../node_modules/bats-support/load
load ../node_modules/bats-assert/load

setup() {
  # Keep each test's stub executables and call history separate.
  BATS_TMPDIR="$BATS_TEST_TMPDIR" load ../node_modules/bats-mock/stub
  export PATH="$BATS_TEST_DIRNAME/../bin:$PATH"
  unset NODENV_DEBUG NODENV_VERSION
}

@test "runs the same command with its original arguments for each non-alias version" {
  stub nodenv-versions '--bare --skip-aliases : echo 20; echo 22'

  run nodenv-each -- printf '<%s>\n' "two words" -v

  assert_success
  assert_output $'<two words>\n<-v>\n<two words>\n<-v>'
  unstub nodenv-versions
}

@test "includes the system Node first when requested" {
  stub nodenv-versions '--bare --skip-aliases : echo 22'

  run nodenv-each --system printenv NODENV_VERSION

  assert_success
  assert_output $'system\n22'
  unstub nodenv-versions
}

@test "verbose mode labels each version before its output" {
  stub nodenv-versions '--bare --skip-aliases : echo 20; echo 22'

  run nodenv-each -v printenv NODENV_VERSION

  assert_success
  assert_line --index 0 --partial '===[20]'
  assert_line --index 1 '20'
  assert_line --index 2 --partial '===[22]'
  assert_line --index 3 '22'
  unstub nodenv-versions
}

@test "continues after errors and reports only the failed versions" {
  stub nodenv-versions '--bare --skip-aliases : echo 18; echo 20; echo 22'

  # The child shell must expand NODENV_VERSION on each invocation.
  # shellcheck disable=SC2016
  run nodenv-each bash -c 'echo "$NODENV_VERSION"; [[ $NODENV_VERSION == 20 ]]'

  assert_failure 1
  assert_output $'18\n20\n22\nFAILED IN: 18 22'
  unstub nodenv-versions
}

@test "skips the command when no versions are installed" {
  stub nodenv-versions '--bare --skip-aliases : true'

  run nodenv-each false

  assert_success
  assert_output ''
  unstub nodenv-versions
}

@test "delegates --help to nodenv without running a command" {
  stub nodenv-help 'each : echo help'

  run nodenv-each --help

  assert_success
  assert_output help
  unstub nodenv-help
}

@test "shows usage and fails when the command is missing" {
  stub nodenv-help '--usage each : echo usage'

  run nodenv-each -g

  assert_failure 1
  assert_output usage
  unstub nodenv-help
}

@test "rejects unknown options" {
  stub nodenv-help '--usage each : echo usage'

  run nodenv-each --invalid

  assert_failure 1
  assert_output usage
  unstub nodenv-help
}

@test "lists the options and available shims for completion" {
  stub nodenv-shims '--short : echo node; echo npm'

  run nodenv-each --complete

  assert_success
  assert_output $'--system\n--verbose\nnode\nnpm'
  unstub nodenv-shims
}
