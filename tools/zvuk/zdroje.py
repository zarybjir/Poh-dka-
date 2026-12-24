"""Stáhne převzaté zdroje do $ZVUK_TMP (nepatří do repozitáře). Bez klíče vypíše, co chybí.
Hudba: opengameart.org. Efekty: náhledy ve vysoké kvalitě z freesound.org přes API (klíč v proměnné FREESOUND_KLIC, nebo ho doplňuje proxy)."""
import html, json, os, re, subprocess, sys, urllib.parse, urllib.request
from dsp import TMP
import hudba
E = os.path.join(os.path.dirname(os.path.abspath(__file__)), "efekty.py")
def stahni(u, cil, hlav=()): os.makedirs(os.path.dirname(cil), exist_ok=True); subprocess.run(["curl", "-fsSL", "-m", "900", *hlav, "-o", cil + ".part", u], check=True); os.replace(cil + ".part", cil)
def freesound(i):
    k = os.environ.get("FREESOUND_KLIC"); h = ["-H", f"Authorization: Token {k}"] if k else []; j = f"{TMP}/fs/{i}.json"
    if not os.path.exists(j): stahni(f"https://freesound.org/apiv2/sounds/{i}/?fields=id,name,username,license,url,duration,previews", j, h)
    if not os.path.exists(f"{TMP}/fs/{i}.ogg"): stahni(json.load(open(j))["previews"]["preview-hq-ogg"], f"{TMP}/fs/{i}.ogg")
def opengameart(s, vzor):
    import fnmatch
    d = f"{TMP}/oga/{s}"
    if os.path.isdir(d) and any(fnmatch.fnmatch(f, vzor) for f in os.listdir(d)): return
    q = urllib.request.urlopen(f"https://opengameart.org/content/{s}", timeout=60).read().decode("utf-8", "ignore")
    F = {re.sub(r"[^\w.-]", "_", urllib.parse.unquote(u.split("/")[-1])): u for u in map(html.unescape, re.findall(r'href="(https?://opengameart\.org/sites/default/files/[^"]+\.(?:mp3|ogg|wav|flac))"', q))}
    f = sorted(f for f in F if fnmatch.fnmatch(f, vzor))[0]; stahni(F[f], f"{d}/{f}")
def efekty(): return sorted(i for i in {int(i) for i in re.findall(r"\b(\d{5,6})\b", open(E).read().split("def postav")[0])} if i % 1000)
if __name__ == "__main__":
    for i in efekty(): freesound(i); print("freesound", i, flush=True)
    for s, v, *_ in hudba.HUDBA.values(): opengameart(s, v); print("opengameart", s, flush=True)
