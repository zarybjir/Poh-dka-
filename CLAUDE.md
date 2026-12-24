# Příkazy
- Import: `godot --headless --path game --import`
- Snímek bez GPU: `xvfb-run -a -s "-screen 0 1920x1200x24" godot --path game --resolution 1280x800 -- <parametry>` (parametry viz `game/scripts/ladeni.gd`)
- Modely: `/opt/bl/bin/python tools/modely/<soubor>.py [název...]` (bpy 5.3.1, Python 3.13)
- Textury: `python3 tools/textury.py [název...]`

# Pravidla
- Zadání a technické dohody jsou v SPEC.md, stav práce ve STAV.md.
- Nic, co by stálo peníze navíc.
- Texty v aplikaci česky, neutrální tón.
- Každý převzatý soubor musí mít záznam v CREDITS.md. Jen CC0, CC-BY nebo podobně volné licence. Žádné NC a ND.
- Surová stažená data do repozitáře nepatří.
