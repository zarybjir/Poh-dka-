"""Freesound: hledání a stahování náhledů (jen CC0 a CC-BY). fs.py s "dotaz" [min max] | fs.py d id..."""
import json, os, subprocess, sys, time
D = os.environ.get("AUDIO_TMP", "/tmp/claude-0/s/607502375828/scratchpad/audio") + "/fs"
F = "id,name,license,username,duration,avg_rating,num_ratings,num_downloads"
def get(url, *kv):
    a = ["curl", "-sS", "-m", "60", "-G", url]
    for k, v in kv: a += ["--data-urlencode", f"{k}={v}"]
    for _ in range(8):  # limit API je 60 požadavků za minutu
        try: r = json.loads(subprocess.run(a, capture_output=True, text=True).stdout)
        except ValueError: r = {"detail": "?"}
        if "detail" not in r: return r
        time.sleep(20)
    raise SystemExit(f"{url}: {r}")
def lic(u): return "CC0" if "publicdomain/zero" in u else "CC-BY " + u.rstrip("/").split("/")[-1] if "/licenses/by/" in u else None
def search(q, lo=0, hi=300, n=8, sort="score"):
    r = get("https://freesound.org/apiv2/search/text/", ("query", q), ("fields", F), ("page_size", n), ("sort", sort),
            ("filter", f'license:("Creative Commons 0" OR "Attribution") duration:[{lo} TO {hi}]'))
    return [x for x in r.get("results", []) if lic(x["license"])]
def fetch(i):
    os.makedirs(D, exist_ok=True); m = f"{D}/{i}.json"
    if not os.path.exists(m):
        r = get(f"https://freesound.org/apiv2/sounds/{i}/", ("fields", F + ",previews,url,description,tags,samplerate,channels"))
        assert lic(r["license"]), (i, r["license"])
        subprocess.run(["curl", "-sS", "-L", "-m", "600", "--retry", "2", "-o", f"{D}/{i}.part", r["previews"]["preview-hq-ogg"]], check=True); os.replace(f"{D}/{i}.part", f"{D}/{i}.ogg")
        json.dump(r, open(m, "w"))
    return json.load(open(m)), f"{D}/{i}.ogg"
if __name__ == "__main__":
    if sys.argv[1] == "s":
        for q in sys.argv[2:]:
            q, lo, hi = (q.split("|") + ["0", "120"])[:3] if "|" in q else (q, 0, 120)
            print("##", q)
            for x in search(q, lo, hi): print(f'{x["id"]:>7} {lic(x["license"]):9} {x["duration"]:6.1f}s r{x["avg_rating"]:.1f}/{x["num_ratings"]} d{x["num_downloads"]:<6} {x["username"][:16]:16} {x["name"][:70]}')
    else:
        for i in sys.argv[2:]:
            m, p = fetch(i); print(i, lic(m["license"]), m["samplerate"], m["channels"], m["duration"], m["name"], "|", m["description"][:200].replace("\n", " "))
