#!/bin/bash
# Copyright 2026 The basilisk contributors
# SPDX-License-Identifier: Apache-2.0

# Runs basilisk on the cases of web-platform-tests that this folder holds, after checking that they are the
# files SHA256SUMS pins. It fails if a file differs or a case fails.

set -euo pipefail
cd "$(dirname "$(realpath "$0")")"
sha256sum --check --strict SHA256SUMS
../tools/bazel.sh build //:conformance
bazel-bin/conformance < wpt/base64.json
