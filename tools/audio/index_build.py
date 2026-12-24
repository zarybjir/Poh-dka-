"""Vytvoří game/audio/index.json: klíč -> soubory, typ, smyčka, hlasitost, titulky, licence a autoři."""
import glob, html, json, os, re, sys
import soundfile as sf
from dsp import ROOT, TMP
from voice_lines import L, SPEAKER
LU = {"CC0": "https://creativecommons.org/publicdomain/zero/1.0/"}
OGA = {  # název, autor, licence
 "the-pilgrimage-0": ("The Pilgrimage", "Viktor Kraus", "CC-BY 3.0"), "beyond-the-clouds-orchestral-theme": ("Beyond The Clouds (Orchestral Theme)", "Matthew Pablo (www.matthewpablo.com)", "CC-BY 3.0"),
 "unforgiving-himalayas-looping": ("Unforgiving Himalayas (Looping)", "Eric Matyas (www.soundimage.org)", "CC-BY 3.0"), "rpg-misty-mountains": ("RPG - Misty Mountains", "Hitctrl", "CC-BY 3.0"),
 "determined-pursuit-epic-orchestra-loop": ("Determined Pursuit (epic orchestra loop)", "Emma_MA", "CC0"), "boss-battle-music": ("Epic Boss Battle", "Juhani Junkala (SubspaceAudio)", "CC0"),
 "dream-raid-cinematic-action-soundtrack": ("Dream Raid (Cinematic Action Soundtrack)", "Matthew Pablo (www.matthewpablo.com)", "CC-BY 3.0"), "uncatchable": ("Uncatchable", "Alexandr Zhelanov", "CC-BY 4.0"),
 "colossal-boss-battle-theme": ("Colossal Boss Battle Theme (Blackmoor Colossus)", "Matthew Pablo (www.matthewpablo.com)", "CC-BY 3.0"),
 "you-were-my-brother-live-orchestra": ("You Were My Brother (Live Orchestra)", "Matthew Pablo (www.matthewpablo.com)", "CC-BY 3.0")}
def src(i):
    if isinstance(i, str):
        k = i[4:]; t, a, l = OGA[k]; page = html.unescape(open(f"{TMP}/oga/{k}.html", errors="ignore").read()); assert l in page, (k, l)
        u = f"https://opengameart.org/content/{k}"
    else:
        m = json.load(open(f"{TMP}/fs/{i}.json")); u = m["url"]; t, a = m["name"], m["username"]; x = m["license"]
        l = "CC0" if "publicdomain/zero" in x else "CC-BY " + x.rstrip("/").split("/")[-1]; assert "/by/" in x or l == "CC0", x
    return dict(title=t, author=a, license=l, license_url=LU.get(l) or f"https://creativecommons.org/licenses/by/{l.split()[-1]}/", source=u, modified=True)
OWN = dict(title="Vlastní syntéza (tools/audio)", author="projekt", license="vlastní", license_url="", source="tools/audio/sfx_build.py", modified=False)
TTS = dict(title="Syntetický hlas, text a rádiový efekt projektu", author="projekt; hlas gemini-3.8-flash-tts", license="vygenerováno", license_url="https://ai.google.dev/gemini-api/terms", source="tools/audio/voice_gen.py", modified=True)
if __name__ == "__main__":
    M = {**json.load(open(f"{TMP}/sfx_meta.json")), **json.load(open(f"{TMP}/music_meta.json"))}; I = {}; cr = {}
    ORD = [k for k in M]; ORD.sort(key=lambda k: (M[k]["type"], k))
    for k in ORD:
        m = M[k]; b = re.sub(r"_\d$", "", k) if m["type"] != "music" else k; e = I.setdefault(b, dict(files=[], type=m["type"], loop=m["loop"], volume_db=m["db"], durations=[], credits=[]))
        assert os.path.exists(f"{ROOT}/{m['file']}"), m["file"]; e["files"].append(m["file"]); e["durations"].append(m["dur"])
        for i in m["src"] or [None]:
            s = src(i) if i else OWN
            if s not in e["credits"]: e["credits"].append(s)
            if s["license"].startswith("CC"): cr.setdefault((s["license"], s["author"], s["title"], s["source"]), set()).add(b)
    for k, w, t in L:
        b = re.sub(r"_\d$", "", k); f = f"voice/{k}.ogg"; e = I.setdefault(b, dict(files=[], type="voice", loop=False, volume_db=0, durations=[], subtitles=[], speakers=[], credits=[TTS]))
        e["files"].append(f); e["durations"].append(round(sf.info(f"{ROOT}/{f}").duration, 2)); e["subtitles"].append(t); e["speakers"].append(SPEAKER[w])
    I["ring_pass"]["note"] = "Pořadí = rostoucí výška pro sérii."; I["vo_medal"]["note"] = "Pořadí: bronz, stříbro, zlato."; I["vo_boss"]["note"] = "Pořadí odpovídá fázím souboje."
    lines = [f'"{t}" – {a}, {l}, {u} (upraveno)' for (l, a, t, u) in sorted(cr)]
    json.dump({"_credits": lines, **I}, open(f"{ROOT}/index.json", "w"), ensure_ascii=False, indent=1)
    have = {os.path.relpath(p, ROOT) for d in ("sfx", "music", "voice") for p in glob.glob(f"{ROOT}/{d}/*") if p.endswith((".ogg", ".wav"))}; used = {f for e in I.values() for f in e["files"]}
    print(len(I), "klíčů,", len(used), "souborů; navíc na disku:", have - used, "chybí:", used - have)
    for l in lines:
        if "CC-BY" in l: print(l)
