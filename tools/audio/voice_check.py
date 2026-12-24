"""Přepis všech vystřižených hlášek jedním voláním a porovnání s texty."""
import base64, difflib, json, os, re, subprocess, sys
import soundfile as sf
from gemini import call
from voice_lines import L
TMP = os.environ.get("AUDIO_TMP", "/tmp/claude-0/s/607502375828/scratchpad/audio")
final = "--final" in sys.argv  # kontroluje hotové soubory s rádiovým filtrem
if final: sys.argv.remove("--final")
ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "game", "audio"))
only = sys.argv[2:]; name = sys.argv[1] if len(sys.argv) > 1 else "check1"
cuts = json.load(open(f"{TMP}/gem/cuts.json")); parts = []; keys = [k for k, *_ in L if not only or k in only]
os.makedirs(f"{TMP}/chk", exist_ok=True)
for n, k in enumerate(keys, 1):
    b, a, e = cuts[k]; o = f"{TMP}/chk/{k}.mp3"
    subprocess.run(["ffmpeg", "-y", "-v", "error", *(["-i", f"{ROOT}/voice/{k}.ogg"] if final else ["-ss", str(max(0, a-.08)), "-t", str(e-a+.2), "-i", f"{TMP}/gem/vo_{b}.wav"]), "-b:a", "64k", o], check=True)
    parts += [{"text": f"Clip {n}:"}, {"inlineData": {"mimeType": "audio/mp3", "data": base64.b64encode(open(o, "rb").read()).decode()}}]
parts.append({"text": "Each clip is one short Czech radio phrase. Transcribe exactly what is audible in each clip in Czech, verbatim, do not correct or complete anything. "
  "In 'issue' note briefly if a word is cut off at the start or end, mispronounced, has wrong stress/foreign accent, or there is extra speech or noise; otherwise empty string. "
  'Return JSON array of {"n":int,"text":str,"issue":str}.'})
_, t = call("gemini-3.8-flash", {"contents": [{"parts": parts}], "generationConfig": {"responseMimeType": "application/json", "temperature": 0}}, "vo_" + name, "transcribe")
R = {r["n"]: r for r in json.loads(t)}; nz = lambda s: re.sub(r"[^\w ]", "", s.lower().replace("dvě", "dva")).split()
T = {k: x for k, _, x in L}; bad = 0
for n, k in enumerate(keys, 1):
    r = R.get(n, {"text": "??", "issue": "chybí"}); a, b = nz(T[k]), nz(r["text"])
    if a != b or r["issue"]: bad += 1; print(f"{k:24} {difflib.SequenceMatcher(None, a, b).ratio():.2f} | {T[k]} | {r['text']} | {r['issue']}")
print("odlišných", bad, "z", len(keys))
