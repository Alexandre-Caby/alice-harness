#!/usr/bin/env bash
set -euo pipefail
. "$(dirname "$0")/../../lib/common.sh"
load_settings

fetch "$STT_MODEL_URL" "$STT_MODEL_SHA256" "$ALICE_DATA_DIR/stt/models/$(basename "$STT_MODEL_URL")"
build_crispasr
docker build -q -t "$(name stt):local" --build-arg PYTHON_IMAGE="$PYTHON_IMAGE" "$ALICE_ROOT/modules/stt/shim" >/dev/null
info "stt module built"
