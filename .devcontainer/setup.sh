#!/bin/bash
# Runs once at codespace creation: installs Ollama and downloads the model.
set -e
curl -fsSL https://ollama.com/install.sh | sh
pip install -q aiohttp
