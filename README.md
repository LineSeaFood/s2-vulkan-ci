# s2-vulkan-ci

GitHub Actions builds the [mach92432/s2.cpp](https://github.com/mach92432/s2.cpp) **Vulkan**
fork of Fish Audio S2 Pro into a Docker image on stable CI hardware (the local dev box can't
compile it), and pushes it to `ghcr.io/<owner>/s2-vulkan-ci:latest`.

Why Vulkan: faster than the CUDA q8 build (~RTF 1.3 on a 3090), supports **split q4 models**
(transformer + codec), and loads the reference at startup for fast cloning. The build patches
out the coopmat shader path (`patch_coopmat.py`) to dodge a vendored-ggml codegen mismatch.

## Run (after CI publishes the image)
```bash
# put the split q4 GGUFs in ./models:
#   s2-pro-q4_k_m-transformer-only.gguf, s2-pro-q4_k_m-codec-only.gguf  (from mach9243/s2-pro-gguf)
docker compose -f run-compose.yml up -d
curl -X POST http://localhost:8081/v1/tts -H 'Content-Type: application/json' \
  -d '{"text":"[laughing] 你好,世界!","format":"wav"}' -o out.wav
```

Native API: `POST :8081/v1/tts` (Fish-compatible). Model is mounted, not baked.
