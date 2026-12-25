"""CREDITS.md a game/credits.txt z CREDITS_zvuk.md. python3 tools/credits.py"""
import os, re
R = os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."); z = open(f"{R}/CREDITS_zvuk.md").read()
uvod = """# Zdroje a licence

Převzaté soubory použité ve hře Ztracené barvy. Soubor vytváří `tools/credits.py`.

## Obraz

Modely, textury, ikony, úrovně a ilustrace: vlastní práce, vznikají skripty v `tools/`.

## Písma

- Baloo 2, Ek Type, SIL Open Font License 1.1, https://github.com/EkType/Baloo2
- Berkshire Swash, Astigmatic, SIL Open Font License 1.1, https://fonts.google.com/specimen/Berkshire+Swash
- Dráha psacího písma v úrovni 5-3 (`game/scripts/dominanty/rukopis.gd`): Hershey Fonts, Dr. A. V. Hershey, U.S. National Bureau of Standards, formát dat James Hurt, Cognition Inc.; volné užití s uvedením autorů. Převod balíčkem Hershey-Fonts (licence MIT), https://pypi.org/project/Hershey-Fonts/

## Herní jádro

- Godot Engine, Juan Linietsky, Ariel Manzur a přispěvatelé, licence MIT, https://godotengine.org/license

"""
open(f"{R}/CREDITS.md", "w").write(uvod + re.sub(r"^# .*\n+", "", z))
o = ["Ztracené barvy", "", "Modely, textury, úrovně, texty a ilustrace: vlastní práce.", "Písma: Baloo 2 (Ek Type) a Berkshire Swash (Astigmatic), SIL OFL 1.1. Psací písmo v 5-3: Hershey Fonts (A. V. Hershey, formát dat James Hurt), volné užití.", "Herní jádro: Godot Engine, licence MIT, godotengine.org/license", ""]
lic = lambda s: re.sub(r"\[([^\]]+)\]\([^)]*\)", r"\1", s)
for l in z.split("\n")[1:]:
    if l.startswith("## "): o += ["", l[3:].upper()]
    elif l.startswith("|"):
        c = [q.strip() for q in lic(l).strip("|").split("|")]
        if c[0].startswith("---") or c[0] in ("Soubor", "Použito v"): continue
        o.append(f"{c[1]} – {c[2]}, {c[3]}, {c[4].replace('https://', '')}" if len(c) >= 5 else ", ".join(c))
    elif l.strip(): o.append(lic(l).replace("**", ""))
open(f"{R}/game/credits.txt", "w").write("\n".join(o) + "\n"); print(len(o), "řádků")
