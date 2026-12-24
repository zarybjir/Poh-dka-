"""Stáhne hudební podklady z OpenGameArt a rozbalí archivy. Zvuky z Freesoundu stahuje fs.py (d <id ...>)."""
import os, re, subprocess, urllib.parse
from dsp import TMP
from index_build import OGA
for s in OGA:
    d = f"{TMP}/oga/{s}"; p = d + ".html"; os.makedirs(d, exist_ok=True)
    if not os.path.exists(p): subprocess.run(["curl", "-sS", "-m", "60", "-o", p, "https://opengameart.org/content/" + s], check=True)
    fs = sorted(set(re.findall(r'href="(https://opengameart.org/sites/default/files/[^"]+\.(?:mp3|ogg|wav|flac|zip))"', open(p, errors="ignore").read())))
    f = next((x for e in (".wav", ".flac", ".ogg", ".zip", ".mp3") for x in fs if x.endswith(e)), None)
    o = f"{d}/" + re.sub(r"[^\w.-]", "_", urllib.parse.unquote(f.split("/")[-1]))
    if not os.path.exists(o): subprocess.run(["curl", "-sS", "-m", "1200", "-o", o, f], check=True)
    if o.endswith(".zip"): subprocess.run(["unzip", "-qoj", o, "-d", o[:-4] + "_x"], check=True)
    print(s, os.path.basename(o))
