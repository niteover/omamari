#!/bin/bash
# Omamari's invented Russian voices. Optional: without them the standard voice from setup-speech.sh speaks.
# Puts the Shtorm-PocketTTS-RU model (438 MB) and its libraries (about 1 GB) in ~/.local/share/omamari-shtorm.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
home=~/.local/share/omamari-shtorm
from=https://huggingface.co/ArtShtorm/Shtorm-PocketTTS-RU/resolve/33f6c328d62c4da5c1227bbe081e89b574a6183a
for need in uv ffmpeg curl; do command -v "$need" >/dev/null || { echo "Missing program: $need"; exit 1; }; done
mkdir -p "$home/golosa"
[ -x "$home/venv/bin/python" ] || uv venv --quiet --python /usr/bin/python3 "$home/venv"
echo "Libraries…"
uv pip install --quiet --python "$home/venv/bin/python" torch --index-url https://download.pytorch.org/whl/cpu
uv pip install --quiet --python "$home/venv/bin/python" pocket-tts==4.0.1 silero-stress==1.5 numpy scipy
fetch() {
  echo "$2  $home/$1" | sha256sum --check --status 2>/dev/null && return
  echo "Downloading $1…"
  curl --fail --location --progress-bar --output "$home/$1.new" "$from/$1"
  echo "$2  $home/$1.new" | sha256sum --check --status || { echo "$1: the download was damaged, run this again"; exit 1; }
  mv "$home/$1.new" "$home/$1"
}
fetch config.yaml 846a765376d4482997950a8493b30dfd6a54ccfd1ac8831ae23e674469781ff2
fetch tokenizer.model 95d0b8e61951408c7744e09fb5b87ff8e318612b0c8168cc593ea0a812f34f81
sed "s#hf://ArtShtorm/Shtorm-PocketTTS-RU/#$home/#" "$home/config.yaml" > "$home/local.yaml"
install -m644 -t "$home/golosa" "$here"/golosa/*.wav
# Last: the plugin takes this file as the sign that the voice is ready.
fetch model_fast.safetensors de8ad576d3d549372a34b40df03d6e6b8f668e857dac32f61934e9c5c1da8d52
touch "$home/ready"
echo "The voices are ready. Now run: omarchy restart shell"
