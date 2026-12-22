#!/bin/bash
# Copyright 2026 The basilisk contributors
# SPDX-License-Identifier: Apache-2.0

# Shows that basilisk's tests and proofs find defects: breaks one thing at a time in a copy of the package,
# and checks that the test named for it fails, and that the package's proofs refuse the code as well.
#
#   tools/mutants.sh [--tests | --proofs] WORK [NAME...]
#
# WORK, which must not exist, gets the copies and the logs. The tests run with proofs off, or the proofs would
# stop each build before a test ran; --tests and --proofs do only that half, and NAMEs only those
# mutants.

set -euo pipefail
root=$(dirname "$(dirname "$(realpath "$0")")")
half=both
case ${1:-} in --tests) half=tests; shift ;; --proofs) half=proofs; shift ;; esac
[ $# -ge 1 ] || { echo "usage: $0 [--tests | --proofs] WORK [NAME...]" >&2; exit 2; }
[ ! -e "$1" ] || { echo "error: $1 exists" >&2; exit 1; }
mkdir -p "$1"
work=$(realpath "$1")
shift
names=" $* "
missed=0
ran=0

# in_copy LOG COMMAND...: runs the SDK's Bazel in the copy.
in_copy() {
  local log=$1
  shift
  (cd "$work/basilisk" && "$root/tools/bazel.sh" "$@") > "$work/$log.log" 2>&1
}

# mutant NAME TEST OLD NEW: OLD must be in the source exactly once. `tests_only=1 mutant ...` breaks what the
# contracts leave open, an error's position or its message, which only the tests can find.
mutant() {
  local name=$1 test=$2 old=$3 new=$4 source rest
  source=$(cat "$root/basilisk/src/lib.rt"; echo .)
  source=${source%.}
  rest=${source#*"$old"}
  [ "$rest" != "$source" ] || { echo "error: $name: the source has no such text" >&2; exit 1; }
  [ "${rest#*"$old"}" = "$rest" ] || { echo "error: $name: the source has that text more than once" >&2; exit 1; }
  [ "$names" = "  " ] || [[ $names == *" $name "* ]] || return 0
  ran=$((ran + 1))
  printf '%s' "${source/"$old"/"$new"}" > "$work/basilisk/src/lib.rt"

  if [ $half != proofs ]; then
    cp "$work/BUILD.unproved" "$work/basilisk/BUILD.bazel"
    if in_copy "$name.tests" test --test_output=all //:basilisk_test; then
      echo "MISSED  $name: every test passes"
      missed=1
    elif grep -E "$test.*(FAILED|failed)|(FAILED|failed).*$test" "$work/$name.tests.log" > /dev/null; then
      echo "found   $name: the test $test fails"
    else
      echo "MISSED  $name: $test does not fail, or the code does not compile: see $work/$name.tests.log"
      missed=1
    fi
  fi
  if [ $half != tests ] && [ -z "${tests_only:-}" ]; then
    cp "$root/basilisk/BUILD.bazel" "$work/basilisk/BUILD.bazel"
    if in_copy "$name.proofs" build //:basilisk; then
      echo "MISSED  $name: every proof checks"
      missed=1
    elif grep -F 'goal' "$work/$name.proofs.log" > /dev/null; then
      echo "found   $name: a goal is left open"
    else
      echo "MISSED  $name: the build fails for another reason: see $work/$name.proofs.log"
      missed=1
    fi
  fi
}

mkdir "$work/basilisk"
(cd "$root/basilisk" && cp -r MODULE.bazel BUILD.bazel src specs proofs lemmas "$work/basilisk/")
sed -E 's/^(rattle_library|rattle_test)\($/&\n    proved = False,/' "$root/basilisk/BUILD.bazel" > "$work/BUILD.unproved"

mutant last-group encodes_and_decodes_the_rfcs_vectors \
  'text.push(digit(encoding.url_safe, b % 16 * 4));' 'text.push(digit(encoding.url_safe, b % 16 * 2));'
mutant full-group encodes_and_decodes_the_rfcs_illustrations 'b % 16 * 4 + c / 64' 'b % 16 * 4 + c / 128'
mutant digits has_the_rfcs_alphabets "(b'0' + (value - 52)) as char" "(b'9' - (value - 52)) as char"
mutant alphabet pads_or_does_not "if url_safe { '-' } else { '+' }" "if url_safe { '+' } else { '-' }"
mutant append appends_to_a_text 'text.reserve(bytes.len() / 3 * 4 + 4);' 'text.truncate(0);'
tests_only=1 mutant position refuses_a_byte_outside_the_alphabet \
  'saturating_add(text.len() - rest.len())' 'saturating_add(text.len() - text.len())'
mutant after-padding refuses_padding_in_the_wrong_place \
  $'if self.is_closed {\n            return' $'if self.is_closed && self.count > 0 {\n            return'
mutant one-character refuses_a_text_that_ends_inside_a_group \
  $'if self.count == 1 {\n            return Err(Base64Error::InvalidLength);' \
  $'if self.count == 1 {\n            return Ok(());'
mutant padding refuses_missing_and_unwanted_padding 'if self.rules.needs_padding || self.has_pad {' 'if self.has_pad {'
mutant unused-bits refuses_unused_bits 'if !rules.is_forgiving && c % 4 != 0 {' 'if !rules.is_forgiving && c % 2 != 0 {'
mutant whitespace forgives_whitespace_padding_and_unused_bits "character == b'\\t' || " ''
mutant not-whitespace forgives_nothing_else 'character == 0x0c' 'character == 0x0c || character == 0x0b'
mutant pieces pieces_give_what_the_whole_gives \
  $'            self.count = 0;\n        } else {\n            self.held[self.count] = byte;' \
  $'            self.count = 1;\n        } else {\n            self.held[self.count] = byte;'
mutant take-back a_decoder_keeps_its_error_and_takes_back_the_pieces_bytes 'bytes.truncate(start);' ''
tests_only=1 mutant message errors_say_what_is_wrong 'wrong base64 padding' 'wrong padding'

[ $ran -gt 0 ] || { echo "error: no mutant has such a name" >&2; exit 1; }
[ $missed = 0 ] || exit 1
echo "every defect was found: $ran"
