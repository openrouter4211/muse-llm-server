#!/bin/bash
# The API key is passed as the first argument.
./llama.cpp/build/bin/llama-server -m models/model.gguf --host 0.0.0.0 --port 8080 -c 4096 --api-key "$1"

