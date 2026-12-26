#!/usr/bin/env bash
# Spustí zkušební APK ($1) v emulátoru Androidu bez obrazovky, počká na výsledek dotykové zkoušky a uloží snímky do dist/zkouska/.
# Další parametry = softwarové ovladače grafiky emulátoru, zkusí se popořadě, dokud hra neprojde.
set -uo pipefail
A="$1"; shift; D="$(cd "$(dirname "$0")/.." && pwd)/dist/zkouska"; mkdir -p "$D"; T="$ANDROID_HOME/cmdline-tools/latest/bin"; O="system-images;android-34;default;x86_64"; H=cz.ztracenebarvy.hra
(yes 2>/dev/null || true) | "$T/sdkmanager" --install emulator platform-tools "$O" > "$D/sdk.log" 2>&1 || { tail -5 "$D/sdk.log"; exit 1; }
export ANDROID_AVD_HOME="$HOME/.android/avd" PATH="$ANDROID_HOME/platform-tools:$PATH"; mkdir -p "$ANDROID_AVD_HOME"
echo no | "$T/avdmanager" create avd -n z -k "$O" -d pixel_6 --force > "$D/avd.log" 2>&1 || cat "$D/avd.log"
C="$ANDROID_AVD_HOME/z.avd/config.ini"; sed -i "/^hw.lcd\|^hw.cpu.ncore\|^skin\|^hw.ramSize/d" "$C"; printf "hw.lcd.width=432\nhw.lcd.height=960\nhw.lcd.density=160\nhw.cpu.ncore=4\nhw.ramSize=6144\nskin.name=432x960\nskin.path=_no_skin\n" >> "$C"
pip install -q pillow 2>/dev/null
zkus() {
  local g="$1" L="$D/logcat-$1.txt" ok=1; echo "=== grafika $g"
  "$ANDROID_HOME/emulator/emulator" -avd z -no-window -no-audio -no-boot-anim -no-snapshot -gpu "$g" -memory 6144 -partition-size 3072 > "$D/emulator-$g.log" 2>&1 &
  local e=$!; sleep 15; kill -0 $e 2>/dev/null || { echo "emulátor nenaběhl"; tail -20 "$D/emulator-$g.log"; return 1; }
  timeout 180 adb wait-for-device || { tail -40 "$D/emulator-$g.log"; kill $e; return 1; }
  for _ in $(seq 60); do [ "$(adb shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')" = 1 ] && break; sleep 3; done
  adb root > /dev/null; sleep 3; adb wait-for-device
  adb shell settings put secure immersive_mode_confirmations confirmed
  sleep 25; adb install "$A" | tail -1; local act; act="$(adb shell cmd package resolve-activity --brief $H | tail -1 | tr -d '\r')"
  local tich=0 pred=0 n start=1; adb logcat -c; adb logcat -G 8M; adb shell am start -W -n "$act" | grep Time
  for i in $(seq 44); do
    sleep 5; adb exec-out screencap -p > "$D/$g-$(printf %02d "$i").png"; adb logcat -d > "$L"
    grep -q "stránku příběhu" "$L" && { ok=0; break; }
    if [ -z "$(adb shell pidof $H)" ] && [ $start -lt 3 ]; then
      echo "--- start $start skončil sám"; n=$(grep -oE "Start proc [0-9]+:$H" "$L" | tail -1 | grep -oE "[0-9]+" | head -1)
      awk -v p="$n" '$3==p' "$L" | tail -45 | cut -c20-220; grep -E "ActivityTaskManager|ActivityManager|WindowManager: .*relaunch|Config changes" "$L" | grep -E "relaunch|Config|died|ztracene" | cut -c1-260 | tail -12
      start=$((start + 1)); adb logcat -c; adb shell am start -W -n "$act" | grep Time; continue
    fi
    n=$(grep -c "res://dot" "$L"); if [ "$n" = "$pred" ]; then tich=$((tich + 1)); else tich=0; pred=$n; fi; [ $tich -ge 14 ] && break      # minuta ticha
  done
  sleep 8; local p; p=$(adb shell pidof $H | tr -d '\r'); echo "proces po konci: ${p:-žádný}"
  grep -E " [VDIWEF] (godot|Godot)" "$L" | grep -v "RID\|leaked" | grep -E "Vulkan|res://|ERROR|SCRIPT|SHADER|at:|MainLoop" | cut -c32-250 | awk '!v[$0]++' | head -70
  grep -qE "CHYBA|FATAL EXC|Fatal signal|SCRIPT ERROR|SHADER ERROR" "$L" && ok=1
  python3 - "$D/$g" << 'P'
import sys, glob, io, base64
from PIL import Image
f = sorted(glob.glob(sys.argv[1] + "-[0-9]*.png")); print("snímků", len(f)); o = set()
for q in f:      # do protokolu jen snímky, které se liší
    try:
        b = io.BytesIO(); Image.open(q).convert("RGB").resize((720, 324)).save(b, "JPEG", quality=50); v = b.getvalue()
        if v not in o and len(o) < 6: o.add(v); print("SNIMEK", q[-6:-4], base64.b64encode(v).decode())
    except Exception as e: print("snímek nejde přečíst", q[-6:], e)
P
  adb emu kill > /dev/null 2>&1; wait $e 2>/dev/null; return $ok
}
for g in "${@:-swiftshader_indirect}"; do zkus "$g" && exit 0; done; exit 1
