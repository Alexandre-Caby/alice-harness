# Text-to-speech module

Speech synthesis behind an OpenAI-compatible `/v1/audio/speech`, by Kyutai's Pocket TTS in the CrispASR server on the
GPU. An optional voice recording (`ALICE_TTS_VOICE_FILE`, a WAV of a few seconds) is cloned; it stays outside the
repository, and setting it attests the right to use that voice. Without it, the engine's sample voice speaks.

| Part | Source | License |
|---|---|---|
| Engine | [CrispStrobe/CrispASR](https://github.com/CrispStrobe/CrispASR), commit in `versions.lock`, built by `lib/crispasr` (shared with `stt`) | MIT |
| Model | [Kyutai Pocket TTS](https://huggingface.co/kyutai/pocket-tts), one GGUF per language from [cstr](https://huggingface.co/cstr/pocket-tts-GGUF), hashes in `versions.lock` | CC-BY-4.0, with Kyutai's use conditions |

Languages: English, French, German, Italian, Spanish, Portuguese (no Japanese). French is Kyutai's 24-layer model;
the 6-layer French one exists only in Kyutai's gated repository and spoke less clearly in a listening test.

Open WebUI sends an empty voice (`openwebui.conf`): the server then uses the voice it loaded, while a voice name would
be read as a recording to clone and refused.

## Measured on the reference machine (AMD Ryzen AI Max+ 395, Vulkan)

Four French sentences, heard back by speech-to-text:

| Model | Speech produced | Time | Words heard wrong |
|---|---|---|---|
| Pocket TTS French 24 layers, GPU (default) | 4.5-7.1 s | 1.6-2.5 s | 1.9 % |
| Pocket TTS French 6 layers, GPU | 4.2-6.6 s | 0.7-1.5 s | 4.4 % |
| Pocket TTS French 24 layers, CPU (8 threads) | 8-11 s | 36-43 s | |
| Qwen3-TTS 0.6B, CPU (previous engine) | 3.8-8.2 s | 1.8-3.7 s | 1.5 % |
