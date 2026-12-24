"""Malý klient Gemini API (hudba, hlasy, přepis). Každé volání zapisuje do calls.jsonl kvůli nákladům."""
import base64, json, os, subprocess, sys, time
TMP = os.environ.get("AUDIO_TMP", "/tmp/claude-0/s/607502375828/scratchpad/audio")
BASE = "https://generativelanguage.googleapis.com/v1beta/models/"

def call(model, body, out, tag, timeout=600):
    """Vrátí (cesta k audiu | None, text). Hotový výsledek se znovu neplatí."""
    d = f"{TMP}/gem"; os.makedirs(d, exist_ok=True)
    rj = f"{d}/{out}.json"
    if not os.path.exists(rj):
        req = f"{d}/{out}.req.json"; json.dump(body, open(req, "w"))
        r = subprocess.run(["curl", "-sS", "-m", str(timeout), "-H", "Content-Type: application/json",
                            "-w", "\n%{http_code}", "-d", "@" + req, BASE + model + ":generateContent"],
                           capture_output=True, text=True)
        txt, _, code = r.stdout.rpartition("\n")
        ok = code == "200"
        with open(f"{d}/calls.jsonl", "a") as f:
            u = json.loads(txt).get("usageMetadata", {}) if ok else {}
            f.write(json.dumps({"t": time.time(), "tag": tag, "model": model, "code": code, "usage": u}) + "\n")
        if not ok:
            print("ERR", out, code, txt[:600], r.stderr[:300]); return None, ""
        open(rj, "w").write(txt)
    j = json.load(open(rj)); text = ""; path = None
    for p in (j.get("candidates") or [{}])[0].get("content", {}).get("parts", []):
        if "text" in p and not p.get("thought"): text += p["text"]
        if "inlineData" in p:
            mt = p["inlineData"]["mimeType"]; raw = base64.b64decode(p["inlineData"]["data"])
            ext = "mp3" if "mpeg" in mt or "mp3" in mt else "wav" if "wav" in mt else "pcm"
            path = f"{d}/{out}.{ext}"; open(path, "wb").write(raw)
            if ext == "pcm":
                rate = mt.split("rate=")[1].split(";")[0] if "rate=" in mt else "24000"
                w = f"{d}/{out}.wav"
                subprocess.run(["ffmpeg", "-y", "-v", "error", "-f", "s16le", "-ar", rate, "-ac", "1", "-i", path, w], check=True)
                path = w
    if path is None and not text: print("EMPTY", out, json.dumps(j)[:500])
    return path, text
