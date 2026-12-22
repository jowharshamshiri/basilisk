#!/bin/bash
# Copyright 2026 The basilisk contributors
# SPDX-License-Identifier: Apache-2.0

# Runs the Bazel of an installed RattleRack SDK in the current folder's module, for what `rack` does not
# build: the conformance program and the examples, which take basilisk from this repository.
#
#   tools/bazel.sh COMMAND [ARGUMENTS...]
#
# RATTLE_SDK names the SDK's folder. The default is SDK 0.1.0 where `rack sdk install 0.1.0` puts it.

set -euo pipefail
sdk=${RATTLE_SDK:-${XDG_DATA_HOME:-$HOME/.local/share}/rattlerack/sdks/0.1.0}
[ -x "$sdk/bin/bazel" ] || { echo "error: $sdk is no installed SDK: run \`rack sdk install 0.1.0\`, or set RATTLE_SDK" >&2; exit 1; }
[ $# -gt 0 ] || { echo "usage: $0 COMMAND [ARGUMENTS...]" >&2; exit 2; }
[ -f MODULE.bazel ] || { echo "error: $PWD has no MODULE.bazel" >&2; exit 1; }

command=$1
shift
flags=(
  "--override_module=rattle=$sdk/rattle"
  "--registry=file://$sdk/bootstrap-registry"
  "--distdir=$sdk/distfiles"
  "--lockfile_mode=off"
)
case $command in
  build | run | test | cquery)
    flags+=(
      "--@rattle//bazel:antt=@rattle//:prebuilt_antt"
      "--define=checked=take"
      "--incompatible_strict_action_env"
      "--sandbox_default_allow_network=false"
    )
    ;;
esac
exec "$sdk/bin/bazel" --nosystem_rc --nohome_rc "$command" "${flags[@]}" "$@"
