#!/usr/bin/env bash
# Připraví nástroje na zvuk do $ZVUK_TMP (výchozí ~/.cache/ztracene-barvy-zvuk). Lze pouštět opakovaně, hotové kroky přeskočí. Vše zdarma, bez účtu.
#   bash tools/zvuk/priprava.sh          české hlasy (asi 3 GB, překlad asi 10 minut); potřebuje git, cmake, ninja, g++, cargo, ffmpeg, uv nebo python3-venv
#   bash tools/zvuk/priprava.sh vse      navíc nástroje a zdroje pro hudbu a efekty (Freesound chce klíč zdarma v FREESOUND_KLIC)
set -euo pipefail
Z="$(cd "$(dirname "$0")" && pwd)"; export ZVUK_TMP="${ZVUK_TMP:-$HOME/.cache/ztracene-barvy-zvuk}"; T="$ZVUK_TMP/tts"; mkdir -p "$T/m" "$T/whisper"
if [ ! -x "$ZVUK_TMP/env/bin/python" ]; then
  if command -v uv >/dev/null; then uv venv -q -p 3.12 "$ZVUK_TMP/env"; else python3 -m venv "$ZVUK_TMP/env"; fi
fi
B="numpy scipy soundfile pyloudnorm librosa faster-whisper==1.2.1 onnxruntime"
"$ZVUK_TMP/env/bin/python" -c "import numpy, scipy, soundfile, pyloudnorm, librosa, faster_whisper, onnxruntime" 2>/dev/null || {
  if command -v uv >/dev/null; then uv pip install -q -p "$ZVUK_TMP/env/bin/python" $B; else "$ZVUK_TMP/env/bin/pip" install -q $B; fi; }
stahni() { [ -s "$2" ] || { echo "stahuji $(basename "$2")"; curl -fsSL -C - --retry 3 -o "$2.part" "$1"; mv "$2.part" "$2"; }; }
H=https://huggingface.co
for f in backbone-ptq zac-keep2 spk-encoder steer; do stahni "$H/Zyphra/ZONOS3-Mini/resolve/main/gguf/$f.gguf" "$T/m/$f.gguf"; done
for f in model.bin config.json preprocessor_config.json tokenizer.json vocabulary.json; do stahni "$H/deepdml/faster-whisper-large-v3-turbo-ct2/resolve/main/$f" "$T/whisper/$f"; done
stahni "$H/OpenVoiceOS-Model-Exports/utmos-onnx/resolve/main/utmos22_strong.onnx" "$T/utmos.onnx"
if [ ! -x "$T/z3/servers/ggml/build/zonos3-server" ]; then
  [ -d "$T/z3/.git" ] || git clone -q --filter=blob:none https://github.com/Zyphra/ZONOS3-Mini "$T/z3"
  git -C "$T/z3" checkout -q afa8e4b23138a195817116ac0ae2dc572f5e0131
  git -C "$T/z3" submodule update -q --init --depth 1 servers/ggml/ggml third_party/zyphra-textnorm
  cd "$T/z3/servers/ggml"; cmake -B build -DCMAKE_BUILD_TYPE=Release -G Ninja >/dev/null; cmake --build build -j"${ZVUK_VLAKNA:-2}" --target zonos3-server
fi
if [ "${1:-}" = vse ]; then
  if [ ! -d "$ZVUK_TMP/vsco/Percussion" ]; then
    git clone -q --filter=blob:none --no-checkout --depth 1 https://github.com/sgossner/VSCO-2-CE "$ZVUK_TMP/vsco"
    git -C "$ZVUK_TMP/vsco" sparse-checkout set --no-cone --stdin < "$Z/vsco.txt"; git -C "$ZVUK_TMP/vsco" checkout -q
  fi
  "$ZVUK_TMP/env/bin/python" "$Z/zdroje.py"
fi
echo "připraveno v $ZVUK_TMP"
