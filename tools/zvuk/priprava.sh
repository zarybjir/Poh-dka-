#!/usr/bin/env bash
# Připraví nástroje na zvuk do $ZVUK_TMP (výchozí ~/.cache/ztracene-barvy-zvuk). Lze pouštět opakovaně, hotové kroky přeskočí. Vše zdarma, bez účtu.
#   bash tools/zvuk/priprava.sh          české hlasy (asi 10 GB, z toho většina PyTorch a kontrolní modely; při práci potřebuje 6 GB paměti); potřebuje curl, ffmpeg, uv nebo python3-venv
#   bash tools/zvuk/priprava.sh vse      navíc nástroje a zdroje pro hudbu a efekty (Freesound chce klíč zdarma v FREESOUND_KLIC)
set -euo pipefail
Z="$(cd "$(dirname "$0")" && pwd)"; export ZVUK_TMP="${ZVUK_TMP:-$HOME/.cache/ztracene-barvy-zvuk}"; T="$ZVUK_TMP/tts"; M="$ZVUK_TMP/super"; mkdir -p "$T/whisper" "$M/onnx" "$M/voice_styles" "$ZVUK_TMP/fonemy"
prostredi() { [ -x "$ZVUK_TMP/$1/bin/python" ] || { if command -v uv >/dev/null; then uv venv -q -p 3.12 "$ZVUK_TMP/$1"; else python3 -m venv "$ZVUK_TMP/$1"; fi; }; }
instaluj() { local e="$1"; shift; if command -v uv >/dev/null; then UV_HTTP_TIMEOUT=300 uv pip install -q -p "$ZVUK_TMP/$e/bin/python" "$@"; else "$ZVUK_TMP/$e/bin/pip" install -q "$@"; fi; }
stahni() { [ -s "$2" ] || { echo "stahuji $(basename "$2")"; curl -fsSL -C - --retry 5 -o "$2.part" "$1"; mv "$2.part" "$2"; }; }
H=https://huggingface.co
prostredi env; "$ZVUK_TMP/env/bin/python" -c "import numpy, scipy, soundfile, pyloudnorm, librosa" 2>/dev/null || instaluj env numpy scipy soundfile pyloudnorm librosa
prostredi hlasy; "$ZVUK_TMP/hlasy/bin/python" -c "import torch, transformers, supertonic, piper, parselmouth, soundfile, pyloudnorm, librosa, faster_whisper" 2>/dev/null || instaluj hlasy torch==2.8.0 transformers==5.27.1 supertonic==1.3.1 piper-tts==1.9.2 praat-parselmouth==0.4.7 numpy scipy soundfile pyloudnorm librosa faster-whisper==1.2.1
for f in duration_predictor.onnx text_encoder.onnx tts.json unicode_indexer.json vector_estimator.onnx vocoder.onnx; do stahni "$H/Supertone/supertonic-3/resolve/main/onnx/$f" "$M/onnx/$f"; done
for f in M1 M2 M3 M4 M5 F1 F2 F3 F4 F5; do stahni "$H/Supertone/supertonic-3/resolve/main/voice_styles/$f.json" "$M/voice_styles/$f.json"; done
for f in config.json preprocessor_config.json pytorch_model.bin special_tokens_map.json tokenizer_config.json vocab.json; do stahni "$H/facebook/wav2vec2-lv-60-espeak-cv-ft/resolve/main/$f" "$ZVUK_TMP/fonemy/$f"; done
for f in model.bin config.json preprocessor_config.json tokenizer.json vocabulary.json; do stahni "$H/deepdml/faster-whisper-large-v3-turbo-ct2/resolve/main/$f" "$T/whisper/$f"; done
if [ "${1:-}" = vse ]; then
  if [ ! -d "$ZVUK_TMP/vsco/Percussion" ]; then
    git clone -q --filter=blob:none --no-checkout --depth 1 https://github.com/sgossner/VSCO-2-CE "$ZVUK_TMP/vsco"
    git -C "$ZVUK_TMP/vsco" sparse-checkout set --no-cone --stdin < "$Z/vsco.txt"; git -C "$ZVUK_TMP/vsco" checkout -q
  fi
  "$ZVUK_TMP/env/bin/python" "$Z/zdroje.py"
fi
echo "připraveno v $ZVUK_TMP"
