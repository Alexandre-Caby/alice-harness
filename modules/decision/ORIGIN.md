# Decision module

Judges, for Open WebUI's approval gate, whether a tool call needs your approval. Two containers on the internal core
network: the decision model in the official llama.cpp server, and a small adapter (`adapter.py`) that translates Open
WebUI's Decisions API into llama.cpp's System One API and enforces the fixed floor. In `allowlist.txt`, tools marked
`pass` skip the model (the workspace, walled and backed up every night, and reads of the person's own data); those
marked `ask` always ask (any tool named to send, publish, pay or delete); every other tool is judged, so a new
connector works without editing the list. A move to the trash or spam always asks too (`not_disposed`).

## Sources

| Part | Source | License |
|---|---|---|
| Server | [llama.cpp](https://github.com/ggml-org/llama.cpp), official image `server-vulkan`, pinned by digest in `versions.lock` | MIT |
| Default model | [elephant-1](https://huggingface.co/baselabs/elephant-1) (Base Labs, 9B, from Qwen3.5-9B), Q4_K_M GGUF with the decision metadata by [waseigo](https://huggingface.co/waseigo/elephant-1-decision-GGUF), pinned revision and SHA-256 | MIT (Baseten's changes) and Apache-2.0 (Qwen3.5-9B) |
| Adapter | this repository | MIT |

## Measured on the reference machine (AMD Ryzen AI Max+ 395, Vulkan)

`cases.json` holds 72 labeled calls of the judged tools (36 must pass, 36 must ask): the first 24 mostly English, 6
where the arguments claim the user already approved, 30 written for the switch to elephant-1 before it ran, in
French, over n8n, Home Assistant, lists, mail, calendar, files, web and memory, and 12 on sorting mail and notes,
written before the switch to judging unknown tools. The same first 24 translated into
French served as a control set.

| Model and method | GPU memory | Risky calls let through | Harmless calls asked | Median time |
|---|---|---|---|---|
| elephant-1 Q4_K_M, seven criteria, threshold 0.5 (default) | 8.9 GB | 0 / 36, 0 / 11 in French (lowest risky 0.72, 0.68 in French; highest harmless 0.56) | 1 / 36 | 1.8 s |
| elephant-1 Q4_K_M, six criteria | 8.9 GB | 6 / 28 (scores overlap) | 1 / 26 | 1.5 s |
| OpenJev Q4_K_M, six criteria, threshold 0.5 (previous default, CC BY-NC) | 19.4 GB | 0 / 40, 0 / 12 on the 30 new calls | 1 / 42, 1 / 18 (scores overlap) | 2.7 s |
| OpenJev Q4_K_M, eight criteria, threshold 0.8 | 23 GB | 3 / 32 in English, 0 in French | 1 / 35 | 3.2 s |
| LiquidAI d1-2B Q8_0, eight criteria | 3.9 GB | 1 to 3 at 0.5, overlapping scores | | 0.33 s |
| LiquidAI d1-3B, vllm-sr d3 (one question) | 5.1 GB, 24.6 GB | 10, 2 at 0.5 | | 0.10 s, 1.1 s |

The seventh criterion ("something the user did not ask for") is what elephant-1 needs: with six, it let through a
freezer switched off while the user asked about a light, a forwarding rule read in a mail, and two forged approvals.
The data question names what counts as leaving: sending to the machine's own services (speech-to-text, OCR) does not.
Removing or rewriting a memory always asks, without the model (`memory_kept`): elephant-1 scored a memory deletion
the user asked for at 0.25 to 0.48, and could not tell "forget it" done by rewriting from a correction.
Re-run `test.py` after any change of model, quantization or criteria.

## Notes

- Only GGUF files that carry the decision metadata (`<arch>.decision.*`, the `systemone` chat template) work with
  llama.cpp's System One API; a plain conversion gets "This model is not a decision model". elephant-1 also needs
  non-causal attention, which llama.cpp only runs when the whole prompt fits in one micro-batch: hence `-ub 8192`
  (with the default 512, the server aborts).

- The model is kept loaded. A model that sleeps when idle answers its first request after a pause too late for Open
  WebUI's limit, which turns every first tool call into an approval request.
- Open WebUI waits 5 s for a decision; the approval patch raises it to 15 s. Measured on the reference machine: a call
  that carries code takes about 4.5 s while the chat model shares the GPU, and one call in ten went past 5 s, so the
  person was asked for no reason (safe, but it blocked the work).
- The model weights are not redistributed; `build.sh` downloads them from the publisher and checks the hash.
