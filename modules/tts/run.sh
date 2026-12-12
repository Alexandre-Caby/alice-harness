#!/usr/bin/env bash
set -euo pipefail
. "$(dirname "$0")/../../lib/common.sh"
load_settings

net=${ALICE_NET_CORE_SUBNET%.0/24}
lang=${ALICE_TTS_LANGUAGE:-English}
url=TTS_MODEL_URL_${lang^^}
[ -n "${!url:-}" ] || die "no text-to-speech model for $lang"
case $lang in
  English) code=en ;; French) code=fr ;; German) code=de ;; Italian) code=it ;; Spanish) code=es ;; Portuguese) code=pt ;;
esac
voice=() args=()
if [ -n "${ALICE_TTS_VOICE_FILE:-}" ]; then
  [ -r "$ALICE_TTS_VOICE_FILE" ] || die "voice file $ALICE_TTS_VOICE_FILE is not readable"
  # Whoever sets a voice recording attests the right to clone it.
  voice=(-v "$ALICE_TTS_VOICE_FILE:/voice.wav:ro")
  args=(--voice /voice.wav --i-have-rights)
fi

gpu_args
docker rm -f "$(name tts)" >/dev/null 2>&1 || true
docker run -d --name "$(name tts)" --restart unless-stopped \
  --network "$ALICE_NET_CORE" --ip "$net.40" --network-alias tts \
  --cap-drop ALL --security-opt no-new-privileges:true --read-only --tmpfs /tmp --memory 2g --pids-limit 256 "${GPU[@]}" \
  -v "$ALICE_DATA_DIR/tts/models:/models:ro" "${voice[@]}" "$(name crispasr):local" \
  --backend pocket-tts -m "/models/$(basename "${!url}")" -l "$code" "${args[@]}" \
  --server --host 0.0.0.0 --port 7863 >/dev/null

join_workspaces "$(name tts)" 40
wait_up "tts module" 120 answers "http://$net.40:7863/health" 200
