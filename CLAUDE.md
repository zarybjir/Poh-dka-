# Příkazy
- Import: `godot --headless --path game --import`
- Snímek bez GPU: `xvfb-run -a -s "-screen 0 1920x1200x24" godot --path game --resolution 1280x800 -- <parametry>`

# Pravidla
- Nic, co by stálo peníze navíc (pokyn z 24. 12. 2026). Už předplacené kredity použít lze, jen když jde předem ověřit zůstatek. `tools/audio/gemini.py` a `music_gen.py` se jinak nespouštějí.
- Zadání a technické dohody jsou v SPEC.md.
- Texty v aplikaci česky, neutrální tón.
- Každý převzatý soubor musí mít záznam v CREDITS.md. Jen CC0, CC-BY nebo veřejná data.
- Surová stažená data do repozitáře nepatří. Žádný soubor nad 90 MB.
