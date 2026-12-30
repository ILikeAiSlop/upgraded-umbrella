#!/bin/bash
# Runs on every codespace start: launches Ollama and the proxy, pulls the model if missing, preloads it.
command -v ollama >/dev/null || curl -fsSL https://ollama.com/install.sh | sh
python -c "import aiohttp" 2>/dev/null || pip install -q aiohttp
command -v zstd >/dev/null || sudo apt-get install -y -qq zstd
MODEL="hf.co/ggufvault/DeepSeek-V4-Pro-Qwen3.5-4B-UNCENSORED-heretic-GGUF:Q4_K_M"
export OLLAMA_KEEP_ALIVE=-1 OLLAMA_NUM_PARALLEL=1 OLLAMA_MAX_LOADED_MODELS=1
export OLLAMA_CONTEXT_LENGTH=4096 OLLAMA_FLASH_ATTENTION=1
cd "$(dirname "$0")"
nohup ollama serve > /tmp/ollama.log 2>&1 &
nohup python proxy.py > /tmp/proxy.log 2>&1 &
command -v gh >/dev/null || sudo apt-get install -y gh 2>/dev/null || (curl -fsSL https://cli.github.com/packages/githubcli-archive-keyring.gpg | sudo dd of=/usr/share/keyrings/githubcli-archive-keyring.gpg && echo "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/githubcli-archive-keyring.gpg] https://cli.github.com/packages stable main" | sudo tee /etc/apt/sources.list.d/github-cli.list >/dev/null && sudo apt-get update -qq && sudo apt-get install -y -qq gh)
(
  for i in $(seq 1 100); do curl -s localhost:11434/api/tags >/dev/null && break; sleep 0.3; done
  ollama list | grep -q "ggufvault" || ollama pull "$MODEL"
  curl -s localhost:11434/api/generate -d "{\"model\":\"$MODEL\",\"keep_alive\":-1}" >/dev/null
) &
(
  for attempt in $(seq 1 60); do
    if GH_TOKEN="$MY_CODESPACE_TOKEN" gh codespace ports visibility 8000:public \
       -c "$CODESPACE_NAME"; then
      echo "Port 8000 is public."
      exit 0
    fi
    sleep 10
  done
  echo "Timed out waiting to make port 8000 public."
) >/tmp/make-port-public.log 2>&1 &