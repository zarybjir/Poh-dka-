#!/usr/bin/env bash
# Připraví nástroje na zvuk do $ZVUK_TMP (výchozí ~/.cache/ztracene-barvy-zvuk). Lze pouštět opakovaně, hotové kroky přeskočí. Vše zdarma, bez účtu.
#   bash tools/zvuk/priprava.sh          české hlasy (asi 26 GB: PyTorch, model 9 GB a zvukový kodek 8,5 GB; při práci potřebuje 13 GB paměti); potřebuje curl, ffmpeg, uv nebo python3-venv
#   bash tools/zvuk/priprava.sh vse      navíc nástroje a zdroje pro hudbu a efekty (Freesound chce klíč zdarma v FREESOUND_KLIC)
set -euo pipefail
Z="$(cd "$(dirname "$0")" && pwd)"; export ZVUK_TMP="${ZVUK_TMP:-$HOME/.cache/ztracene-barvy-zvuk}"; T="$ZVUK_TMP/tts"; O="$ZVUK_TMP/moss-model"; K="$ZVUK_TMP/moss-kodek"; mkdir -p "$T/whisper" "$O" "$K"
prostredi() { [ -x "$ZVUK_TMP/$1/bin/python" ] || { if command -v uv >/dev/null; then uv venv -q -p 3.12 "$ZVUK_TMP/$1"; else python3 -m venv "$ZVUK_TMP/$1"; fi; }; }
instaluj() { local e="$1"; shift; if command -v uv >/dev/null; then UV_HTTP_TIMEOUT=300 uv pip install -q -p "$ZVUK_TMP/$e/bin/python" "$@"; else "$ZVUK_TMP/$e/bin/pip" install -q "$@"; fi; }
stahni() { [ -s "$2" ] || { echo "stahuji $(basename "$2")"; curl -fsSL -C - --retry 5 -o "$2.part" "$1"; mv "$2.part" "$2"; }; }
H=https://huggingface.co
prostredi env; "$ZVUK_TMP/env/bin/python" -c "import numpy, scipy, soundfile, pyloudnorm, librosa" 2>/dev/null || instaluj env numpy scipy soundfile pyloudnorm librosa
prostredi moss; "$ZVUK_TMP/moss/bin/python" -c "import torch, transformers, soundfile, pyloudnorm, librosa, faster_whisper, onnxruntime" 2>/dev/null || instaluj moss torch==2.8.0 torchaudio==2.8.0 transformers==5.27.1 accelerate numpy scipy soundfile pyloudnorm librosa faster-whisper==1.2.1 onnxruntime
for f in __init__.py added_tokens.json chat_template.jinja config.json configuration_moss_tts.py gpt2_decoder.py merges.txt modeling_moss_tts.py processing_moss_tts.py processor_config.json qwen3_decoder.py special_tokens_map.json tokenizer.json tokenizer_config.json vocab.json model.safetensors; do stahni "$H/OpenMOSS-Team/MOSS-TTS-Local-Transformer-v1.5/resolve/main/$f" "$O/$f"; done
for f in __init__.py config.json configuration_moss_audio_tokenizer.py modeling_moss_audio_tokenizer.py model.safetensors.index.json model-00001-of-00003.safetensors model-00002-of-00003.safetensors model-00003-of-00003.safetensors; do stahni "$H/OpenMOSS-Team/MOSS-Audio-Tokenizer-v2/resolve/main/$f" "$K/$f"; done
for f in model.bin config.json preprocessor_config.json tokenizer.json vocabulary.json; do stahni "$H/deepdml/faster-whisper-large-v3-turbo-ct2/resolve/main/$f" "$T/whisper/$f"; done
stahni "$H/OpenVoiceOS-Model-Exports/utmos-onnx/resolve/main/utmos22_strong.onnx" "$T/utmos.onnx"
if [ "${1:-}" = vse ]; then
  if [ ! -d "$ZVUK_TMP/vsco/Percussion" ]; then
    git clone -q --filter=blob:none --no-checkout --depth 1 https://github.com/sgossner/VSCO-2-CE "$ZVUK_TMP/vsco"
    git -C "$ZVUK_TMP/vsco" sparse-checkout set --no-cone --stdin < "$Z/vsco.txt"; git -C "$ZVUK_TMP/vsco" checkout -q
  fi
  "$ZVUK_TMP/env/bin/python" "$Z/zdroje.py"
fi
echo "připraveno v $ZVUK_TMP"
