#!/usr/bin/env bash
set -euo pipefail
. "$(dirname "$0")/../../lib/common.sh"
load_settings

lang=${ALICE_TTS_LANGUAGE:-English}
url=TTS_MODEL_URL_${lang^^} sum=TTS_MODEL_SHA256_${lang^^}
[ -n "${!url:-}" ] || die "no text-to-speech model for $lang"
fetch "${!url}" "${!sum}" "$ALICE_DATA_DIR/tts/models/$(basename "${!url}")"
build_crispasr
info "tts module built"
