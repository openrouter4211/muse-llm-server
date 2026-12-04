#!/bin/bash
set -e
sudo apt-get update && sudo apt-get install -y build-essential cmake curl git
if [ ! -d llama.cpp ]; then git clone --depth 1 https://github.com/ggml-org/llama.cpp; fi
cd llama.cpp && cmake -B build -DGGML_NATIVE=ON && cmake --build build -j --target llama-server && cd ..
mkdir -p models
if [ ! -f models/model.gguf ]; then curl -L -o models/model.gguf "https://huggingface.co/Qwen/Qwen3-8B-GGUF/resolve/main/Qwen3-8B-Q4_K_M.gguf"; fi
echo "SETUP_DONE"
