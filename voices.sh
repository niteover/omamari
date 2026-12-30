#!/bin/bash
# Omamari's invented Russian voices. Optional: without them the standard voice from setup-speech.sh speaks.
# Puts the Shtorm-PocketTTS-RU model (438 MB) and its libraries (about 1 GB) in ~/.local/share/omamari-shtorm.
set -euo pipefail
umask 077
here=$(cd "$(dirname "$0")" && pwd)
home=~/.local/share/omamari-shtorm
from=https://huggingface.co/ArtShtorm/Shtorm-PocketTTS-RU/resolve/33f6c328d62c4da5c1227bbe081e89b574a6183a
for need in uv ffmpeg curl flock; do command -v "$need" >/dev/null || { echo "Missing program: $need" >&2; exit 1; }; done
mkdir -p "$home/golosa"

exec 9>"$home/setup.lock"
flock --nonblock 9 || { echo "It is being installed already." >&2; exit 1; }
# What a download leaves unfinished is removed, however the script ends.
parts=$(mktemp -d "$home/parts.XXXXXX")
trap 'rm -rf "$parts"' EXIT
trap 'exit 1' INT TERM HUP

# requirements-voices.txt has the version and the checksums of every library, and nothing is built from source.
echo "Libraries…"
[[ -x $home/venv/bin/python ]] || timeout 120 uv venv --quiet --python /usr/bin/python3 "$home/venv"
# No single file may grow over 1 GB.
( ulimit -f 1048576
  timeout 1800 uv pip install --quiet --python "$home/venv/bin/python" --torch-backend cpu --only-binary :all: \
    --require-hashes --requirements "$here/requirements-voices.txt" )

right() { echo "$1  $2" | sha256sum --check --status 2>/dev/null; }

# No file may be larger than it should be, stall for 30 seconds or take longer than an hour.
# curl's own limit trusts the size the server names; head stops the rest.
fetch() {
  local name=$1 size=$2 sum=$3
  if right "$sum" "$home/$name"; then return; fi
  echo "Downloading $name…"
  curl --fail --location --progress-bar --proto "=https" --proto-redir "=https" --max-filesize "$size" \
    --connect-timeout 30 --speed-limit 1000 --speed-time 30 --max-time 3600 "$from/$name" | head -c "$((size + 1))" > "$parts/$name" ||
    { echo "$name: the download failed, run this again" >&2; return 1; }
  right "$sum" "$parts/$name" || { echo "$name: wrong checksum, run this again" >&2; return 1; }
  mv "$parts/$name" "$home/$name"
}
fetch config.yaml 1219 846a765376d4482997950a8493b30dfd6a54ccfd1ac8831ae23e674469781ff2
fetch tokenizer.model 316834 95d0b8e61951408c7744e09fb5b87ff8e318612b0c8168cc593ea0a812f34f81
sed "s#hf://ArtShtorm/Shtorm-PocketTTS-RU/#$home/#" "$home/config.yaml" > "$home/local.yaml"
install -m644 -t "$home/golosa" "$here"/golosa/*.wav
# Last: the plugin takes this file as the sign that the voice is ready.
fetch model_fast.safetensors 438033312 de8ad576d3d549372a34b40df03d6e6b8f668e857dac32f61934e9c5c1da8d52
touch "$home/ready"
echo "The voices are ready. Now run: omarchy restart shell"
