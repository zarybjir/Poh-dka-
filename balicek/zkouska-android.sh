#!/usr/bin/env bash
# V emulátoru Androidu bez obrazovky vyzkouší postupně APK z parametrů, snímky a protokoly uloží do dist/zkouska/.
# APK musí projít dotykovou zkouškou (scripts/ladeni.gd, _dotyk). Zkouší se přes OpenGL: Vulkan emulátor na serveru nezobrazí ani u prázdného
# projektu (Couldn't present to Vulkan queue, 26. 12. 2026). Vydaná verze používá Vulkan. V OpenGL jsou postavy černé (limit proměnných instancí).
set -uo pipefail
D="$(cd "$(dirname "$0")/.." && pwd)/dist/zkouska"; mkdir -p "$D"; T="$ANDROID_HOME/cmdline-tools/latest/bin"; O="system-images;android-34;default;x86_64"; H=cz.ztracenebarvy.hra
(yes 2>/dev/null || true) | "$T/sdkmanager" --install emulator platform-tools "$O" > "$D/sdk.log" 2>&1 || { tail -5 "$D/sdk.log"; exit 1; }
export ANDROID_AVD_HOME="$HOME/.android/avd" PATH="$ANDROID_HOME/platform-tools:$PATH"; mkdir -p "$ANDROID_AVD_HOME"
echo no | "$T/avdmanager" create avd -n z -k "$O" -d pixel_6 --force > "$D/avd.log" 2>&1 || cat "$D/avd.log"
C="$ANDROID_AVD_HOME/z.avd/config.ini"; sed -i "/^hw.lcd\|^hw.cpu.ncore\|^skin\|^hw.ramSize/d" "$C"; printf "hw.lcd.width=432\nhw.lcd.height=960\nhw.lcd.density=160\nhw.cpu.ncore=4\nhw.ramSize=6144\nskin.name=432x960\nskin.path=_no_skin\n" >> "$C"
pip install -q pillow 2>/dev/null
"$ANDROID_HOME/emulator/emulator" -avd z -no-window -no-audio -no-boot-anim -no-snapshot -gpu lavapipe -memory 6144 -partition-size 3072 > "$D/emulator.log" 2>&1 &
E=$!; sleep 15; kill -0 $E 2>/dev/null || { echo "emulátor nenaběhl"; tail -20 "$D/emulator.log"; exit 1; }
timeout 180 adb wait-for-device || { tail -40 "$D/emulator.log"; exit 1; }
for _ in $(seq 60); do [ "$(adb shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')" = 1 ] && break; sleep 3; done
adb root > /dev/null; sleep 3; adb wait-for-device; adb logcat -G 8M; adb shell settings put secure immersive_mode_confirmations confirmed; sleep 25
zkus() {
  local g L ok=1 max=60 start=1 act i p; g="$(basename "$1" .apk)"; L="$D/$g.txt"; echo "=== $g"
  adb uninstall $H > /dev/null 2>&1; adb install "$1" | grep -iE "success|fail"; act="$(adb shell cmd package resolve-activity --brief $H | tail -1 | tr -d '\r')"
  adb logcat -c; adb shell am start -W -n "$act" | grep WaitTime
  for i in $(seq $max); do
    sleep 5; adb exec-out screencap -p > "$D/$g-$(printf %02d "$i").png"; adb logcat -d > "$L"
    grep -q "stránku příběhu" "$L" && { ok=0; break; }
    # Android těsně po startu systému okno občas založí znovu a hra při tom skončí
    if [ -z "$(adb shell pidof $H)" ]; then [ $start -lt 3 ] || break; echo "start $start skončil sám"; start=$((start + 1)); adb shell am start -W -n "$act" | grep WaitTime; fi
    [ "$i" != 24 ] || grep -q "res://dot" "$L" || { echo "dvě minuty bez výsledku"; break; }
  done
  sleep 8; p=$(adb shell pidof $H | tr -d '\r'); echo "proces po konci: ${p:-žádný}"
  grep -E " [VDIWEF] (godot|Godot)" "$L" | grep -v "RID\|leaked" | grep -E "Vulkan|OpenGL|res://|ERROR|SCRIPT|SHADER|at:|MainLoop" | cut -c32-250 | awk '!v[$0]++' | head -60
  grep -E "FATAL EXC|Fatal signal" "$L" | head -5
  grep -qE "CHYBA|FATAL EXC|Fatal signal|SCRIPT ERROR|SHADER ERROR" "$L" && ok=1
  python3 - "$D/$g" << 'P'
import sys, glob, io, base64
from PIL import Image
f = sorted(glob.glob(sys.argv[1] + "-[0-9]*.png")); print("snímků", len(f)); o = []
for q in f:      # do protokolu jen snímky, které se liší
    try:
        b = io.BytesIO(); Image.open(q).convert("RGB").resize((720, 324)).save(b, "JPEG", quality=50); v = b.getvalue()
        if v not in o: o.append(v)
    except Exception as e: print("snímek nejde přečíst", q[-6:], e)
for i, v in enumerate(o[::max(1, len(o) // 6)][:8]): print("SNIMEK", f"{i:02d}", base64.b64encode(v).decode())
P
  return $ok
}
V=0; for a in "$@"; do zkus "$a" || V=1; done
adb emu kill > /dev/null 2>&1; wait $E 2>/dev/null; exit $V
