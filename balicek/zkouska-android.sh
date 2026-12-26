#!/usr/bin/env bash
# Spustí zkušební APK ($1) v emulátoru Androidu bez obrazovky, počká na výsledek dotykové zkoušky a uloží snímky do dist/zkouska/.
set -uo pipefail
A="$1"; D="$(cd "$(dirname "$0")/.." && pwd)/dist/zkouska"; mkdir -p "$D"; T="$ANDROID_HOME/cmdline-tools/latest/bin"; O="system-images;android-34;google_apis;x86_64"
(yes 2>/dev/null || true) | "$T/sdkmanager" --install emulator platform-tools "$O" > "$D/sdk.log" 2>&1 || { tail -5 "$D/sdk.log"; exit 1; }
export ANDROID_AVD_HOME="$HOME/.android/avd"; mkdir -p "$ANDROID_AVD_HOME"; df -h / /mnt 2>/dev/null
echo no | "$T/avdmanager" create avd -n z -k "$O" -d pixel_6 --force > "$D/avd.log" 2>&1 || cat "$D/avd.log"
"$ANDROID_HOME/emulator/emulator" -avd z -no-window -no-audio -no-boot-anim -no-snapshot -gpu swiftshader_indirect -memory 4096 -partition-size 3072 > "$D/emulator.log" 2>&1 &
export PATH="$ANDROID_HOME/platform-tools:$PATH"
sleep 15; kill -0 $! 2>/dev/null || { echo "emulátor nenaběhl"; cat "$D/emulator.log"; exit 1; }
timeout 180 adb wait-for-device || { tail -40 "$D/emulator.log"; exit 1; }
 for _ in $(seq 100); do [ "$(adb shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')" = 1 ] && break; sleep 3; done
adb shell wm size 432x960; adb shell wm density 160; adb shell settings put global window_animation_scale 0; adb shell settings put secure immersive_mode_confirmations confirmed
adb install "$A" || exit 1
adb logcat -c; adb shell am start -W -n "$(adb shell cmd package resolve-activity --brief cz.ztracenebarvy.hra | tail -1 | tr -d '\r')"
for i in $(seq 25); do sleep 6; adb exec-out screencap -p > "$D/$(printf %02d "$i").png"; adb logcat -d > "$D/logcat.txt"; grep -q "stránku příběhu" "$D/logcat.txt" && break; done
sleep 8; echo "proces po konci: $(adb shell pidof cz.ztracenebarvy.hra || echo žádný)"
grep -E " [VDIWEF] (godot|Godot)" "$D/logcat.txt" | grep -v "RID\|leaked" | cut -c1-260 | head -150
adb shell top -b -n 1 -m 6 | tail -7; adb shell dumpsys window | grep -E "mCurrentFocus"
grep -E "FATAL|Fatal signal|ANR in" "$D/logcat.txt" | head
# malé snímky i do protokolu běhu
pip install -q pillow 2>/dev/null; python3 - "$D" << 'P'
import sys, glob, io, base64
from PIL import Image
f = sorted(glob.glob(sys.argv[1] + "/[0-9]*.png")); print("snímků", len(f))
for q in [f[i] for i in sorted({len(f) // 6, len(f) // 3, len(f) // 2, len(f) * 2 // 3, len(f) - 1}) if f]:
    try: b = io.BytesIO(); Image.open(q).convert("RGB").resize((720, 324)).save(b, "JPEG", quality=55); print("SNIMEK", q[-6:-4], base64.b64encode(b.getvalue()).decode())
    except Exception as e: print("snímek nejde přečíst", q[-6:], e)
P
! grep -qE "CHYBA|FATAL EXC|Fatal signal|SCRIPT ERROR|SHADER ERROR" "$D/logcat.txt" && grep -q "stránku příběhu" "$D/logcat.txt"
