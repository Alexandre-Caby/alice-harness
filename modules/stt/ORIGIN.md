# Speech-to-text module

Two containers on the internal network: the CrispASR server running Cohere Transcribe 2 Nano on the GPU, and a small
shim (`shim/server.py`) that takes Open WebUI's upload, converts any audio format (browser recordings included), cuts
long recordings at silences and passes the vocabulary of `terms.txt` as hotwords.

| Part | Source | License |
|---|---|---|
| Server | [CrispStrobe/CrispASR](https://github.com/CrispStrobe/CrispASR), commit in `versions.lock`, built by `lib/crispasr` (shared with `tts`) | MIT |
| Model | [Cohere Transcribe 2 Nano](https://huggingface.co/CohereLabs/cohere-transcribe-2.0-nano), Q8_0 GGUF from [cstr](https://huggingface.co/cstr/cohere-transcribe-2.0-nano-GGUF), hash in `versions.lock` | Apache-2.0 |
| Shim | this repository | MIT |
| Audio conversion | FFmpeg (Debian package) | LGPL/GPL |

The vocabulary file (`$ALICE_DATA_DIR/stt/terms/terms.txt`, one term per line) is personal: names of people, places
and projects. It is read on every request, so editing it needs no restart. A hotword is boosted from its first token,
so a term whose first token is a single letter (such as "Qwen") gets no boost.

Transcripts are "clean" (no fillers or repeated words) and write numbers as digits.

## Measured on the reference machine (AMD Ryzen AI Max+ 395, Vulkan)

142 real dictations (57 minutes, French), against the previous model:

| Model | GPU memory | Median time per dictation | Words differing from Cohere 2B |
|---|---|---|---|
| Cohere Transcribe 2 Nano Q8_0 (default) | 0.5 GB | 0.16 s | 4.6 % |
| Cohere Transcribe 2 (2B) Q8_0 | 2.3 GB | 0.35 s | |
| Nemotron 3.5 Transcribe 30B-A4B IQ4_NL | 21.4 GB | 1.55 s | 14.7 % (8.3 % without numbers) |
