#!/usr/bin/env bash
# Ollama listens on every interface; firewall.sh lets only Open WebUI in.
set -euo pipefail
. "$(dirname "$0")/../../lib/common.sh"
load_settings

pull() { for m in $1; do info "pulling $m"; curl -sf "$ALICE_OLLAMA_URL/api/pull" -d "{\"model\":\"$m\",\"stream\":false}" >/dev/null || die "could not pull $m"; qwen_format "$m"; done; }
# Hugging Face models of the Qwen 3.5 and Qwen4 families get Ollama's own renderer and parser, which their GGUF chat
# template does not replace for tool calls, and Qwen's sampling for thinking mode.
qwen_format() {
  [[ $1 == hf.co/* ]] || return 0
  arch=$(curl -sf "$ALICE_OLLAMA_URL/api/show" -d "{\"model\":\"$1\"}" |
    python3 -I -c 'import json, sys; print(json.load(sys.stdin)["model_info"].get("general.architecture", ""))') \
    || die "could not read the format of $1"
  case $arch in qwen35 | qwen35moe) format=qwen3.5 ;; qwen4*) format=qwen4 ;; *) return 0 ;; esac
  params='{"stop":["<|im_end|>"],"temperature":1,"top_k":20,"top_p":0.95,"min_p":0}'
  curl -sf "$ALICE_OLLAMA_URL/api/create" -d "{\"model\":\"$1\",\"from\":\"$1\",\"renderer\":\"$format\",\"parser\":\"$format\",
    \"parameters\":$params,\"stream\":false}" >/dev/null || die "could not set the $format format on $1"
}
models="bge-m3 $(preset_models | xargs)"
if [ "$ALICE_OLLAMA_MODE" = external ]; then
  curl -sf -m 5 "$ALICE_OLLAMA_URL/api/version" >/dev/null || die "no Ollama answers at $ALICE_OLLAMA_URL"
  pull "$models"
  info "using the existing Ollama at $ALICE_OLLAMA_URL"
  exit 0
fi
[ "$ALICE_OLLAMA_MODE" = native ] || die "ALICE_OLLAMA_MODE must be native or external"
changed=
if [ "$(ollama --version 2>/dev/null | grep -o '[0-9][0-9.]*' | tail -1)" != "$OLLAMA_VERSION" ]; then
  changed=1
  info "installing Ollama $OLLAMA_VERSION"
  fetch "https://raw.githubusercontent.com/ollama/ollama/v$OLLAMA_VERSION/scripts/install.sh" "$OLLAMA_INSTALL_SHA256" \
    "$ALICE_DATA_DIR/ollama/install-$OLLAMA_VERSION.sh"
  sh "$ALICE_DATA_DIR/ollama/install-$OLLAMA_VERSION.sh"
fi
# systemd applies drop-ins in name order, the last value winning: this one comes last.
dropins=/etc/systemd/system/ollama.service.d
mkdir -p "$dropins"
rm -f "$dropins/alice-harness.conf"
conf=$(sed -e "s/{{MAX_LOADED_MODELS}}/$ALICE_OLLAMA_MAX_LOADED_MODELS/" -e "s/{{NUM_PARALLEL}}/$ALICE_OLLAMA_NUM_PARALLEL/" \
  -e "s/{{CONTEXT_LENGTH}}/${ALICE_OLLAMA_CONTEXT_LENGTH:-65536}/" "$ALICE_ROOT/core/ollama/ollama.conf")
if [ "$conf" != "$(cat "$dropins/zz-alice-harness.conf" 2>/dev/null)" ]; then
  changed=1
  printf '%s\n' "$conf" > "$dropins/zz-alice-harness.conf"
fi
for f in "$dropins"/*.conf; do
  [ "$f" = "$dropins/zz-alice-harness.conf" ] || ! grep -q OLLAMA_ "$f" || info "note: $f also sets Ollama values; the harness's win"
done
systemctl daemon-reload
systemctl enable --now ollama >/dev/null
# A restart unloads every model and cuts the chats in progress: only when something changed.
if [ -n "$changed" ] || ! curl -sf -m 2 http://127.0.0.1:11434/api/version >/dev/null; then systemctl restart ollama; fi
for _ in $(seq 1 30); do curl -sf -m 2 http://127.0.0.1:11434/api/version >/dev/null && break; sleep 1; done

info "models"
pull "$models"
info "Ollama is ready"
