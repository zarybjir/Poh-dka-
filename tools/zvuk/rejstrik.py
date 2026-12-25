"""Z výsledků hudba.py a efekty.py zapíše game/audio/index.json a CREDITS_zvuk.md."""
import json, os, sys
from dsp import *
from kontrola import EFEKTY, HUDBA as KLICE, SMYCKY, VAR
from hudba import HUDBA, VLASTNI
OGA = {  # stránka: (autor, název)
 "waltz-no-i": ("KLY (Kim Lightyear)", "Waltz No. I"), "rpg-the-enchanted-forest-of-min": ("HitCtrl", "RPG - The Enchanted Forest of Min"), "fun-adventure": ("HitCtrl", "Fun Adventure"),
 "the-peculiar-habits-of-the-cave-hermits": ("HitCtrl", "The Peculiar Habits of the Cave Hermits"), "realm-of-fantasy": ("Eric Matyas, www.soundimage.org", "Realm of Fantasy"),
 "fantasy-music-the-savvy-merchant": ("HitCtrl", "Fantasy Music - The Savvy Merchant"), "the-great-mantazinis-marching-circus-theme": ("HitCtrl", "The Great Mantazini's Marching Circus Theme"),
 "trick-or-treat": ("HitCtrl", "Trick or Treat"), "rpg-the-mysterious-companion": ("HitCtrl", "RPG - The Mysterious Companion")}     # vše CC BY 3.0
def licence(u):
    for a, b in (("publicdomain/zero", "CC0 1.0"), ("licenses/by/4.0", "CC BY 4.0"), ("licenses/by/3.0", "CC BY 3.0")):
        if a in u: return b
    sys.exit(f"nepovolená licence {u}")
H = json.load(open(f"{TMP}/hudba_meta.json")); E = json.load(open(f"{TMP}/efekty_meta.json"))
I = {"hudba": {k: dict(soubor=H[k]["soubor"], smycka=H[k]["smycka"], db=0, delka=H[k]["delka"]) for k in KLICE}, "efekty": {}}
for k in EFEKTY: v = [k] if k not in VAR else [f"{k}_{i+1}" for i in range(VAR[k])]; I["efekty"][k] = dict(varianty=[E[j]["soubor"] for j in v], smycka=k in SMYCKY, db=0)
s = json.dumps(I, ensure_ascii=False, indent=1); json.loads(s); open(f"{AUDIO}/index.json", "w").write(s + "\n")
uziti = {}
for k, e in E.items():
    for z in e["zdroje"]: uziti.setdefault(z, set()).add(k[:-2] if k[-2:-1] == "_" and k[-1].isdigit() and k[:-2] in VAR else k)
R = ["# Zdroje zvuku", "", "Vše je volně použitelné i ve hře ke stažení. U CC BY je povinné uvést autora. Převzaté nahrávky jsou upravené (střih, výška, hlasitost, smyčka, smíchání).", "", "## Hudba", "", "| Soubor | Skladba | Autor | Licence | Adresa |", "|---|---|---|---|---|"]
R += [f"| hudba/{k}.ogg | {OGA[HUDBA[k][0]][1]} | {OGA[HUDBA[k][0]][0]} | [CC BY 3.0](https://creativecommons.org/licenses/by/3.0/) | https://opengameart.org/content/{HUDBA[k][0]} |" if k in HUDBA else f"| hudba/{k}.ogg | {dict(konec='vlastní pochod loutek', honicka='vlastní honička', ticho='vlastní schovávaná')[k]}; motiv je upravený ze skladby Waltz No. I (KLY), nástroje VSCO 2 CE (CC0) | KLY (Kim Lightyear), úprava tento projekt | [CC BY 3.0](https://creativecommons.org/licenses/by/3.0/) | https://opengameart.org/content/waltz-no-i |" if k in VLASTNI else f"| hudba/{k}.ogg | vlastní fanfára, nástroje VSCO 2 CE | tento projekt | CC0 1.0 | tools/zvuk/hudba.py |" for k in KLICE]
R += ["", "## Nástroje", "", "Zvonkohra, harfa, marimba, pizzicato, flétna, žestě a bicí ve fanfáře a efektech: **VSCO 2: Community Edition**, Versilian Studios (Sam Gossner, Simon Dalzell), CC0 1.0, https://github.com/sgossner/VSCO-2-CE", "", "## Efekty a prostředí (freesound.org)", "", "Efekty, které tu nejsou uvedené, vznikly výpočtem v tools/zvuk/efekty.py.", "", "| Použito v | Název | Autor | Licence | Adresa |", "|---|---|---|---|---|"]
for z in sorted((z for z in uziti if z.startswith("fs:")), key=lambda z: int(z[3:])):
    d = json.load(open(f"{TMP}/fs/{z[3:]}.json")); u = d["license"]; R.append(f"| {', '.join(sorted(uziti[z]))} | {d['name'].replace('|', '/')} | {d['username']} | [{licence(u)}]({u}) | https://freesound.org/s/{z[3:]}/ |")
R += ["", "## České hlasy", "", "Všechny věty jsou syntetické. Barva hlasů vychází ze dvou volně šířených českých hlasů Piper (natrénovaných na nahrávkách, které jejich dárci dali volně k dispozici) a pro postavy je dál upravená; žádný hlas nemá napodobovat známou ani jinou konkrétní osobu. Vytváří je tools/zvuk/hlasy.py bez internetu a zdarma.", "",
 "- Model řeči **ZONOS3-Mini**, Zyphra: váhy Apache License 2.0, program MIT, https://huggingface.co/Zyphra/ZONOS3-Mini",
 "- Základ mužských hlasů (tools/zvuk/hlasy/jirka.npy): otisk syntetické řeči **Piper cs_CZ-jirka-medium**, data hlasu CC0, https://huggingface.co/rhasspy/piper-voices/tree/main/cs/cs_CZ/jirka",
 "- Základ ženských a dětských hlasů (tools/zvuk/hlasy/kasandra.npy): otisk syntetické řeči **Piper cs_CZ-kasandra-medium**, autor Ondřej Šimek, CC BY 4.0, @KAS@",
 "- Kontrola srozumitelnosti (ve hře není): Whisper large-v3-turbo, OpenAI, MIT; UTMOS22, MIT"]
open(f"{KOREN}/CREDITS_zvuk.md", "w").write("\n".join(R).replace("@KAS@", "https://huggingface.co/rhasspy/piper-voices/tree/main/cs/cs_CZ/kasandra") + "\n"); print(len(uziti), "zdrojů")
