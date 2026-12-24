# Stav práce
Stav: ROZPRACOVÁNO (až bude vše ověřené, změnit na HOTOVO a zrušit naplánovanou úlohu)

## Hotovo
- Jádro hry, 1. svět (u11–u13): automatický hráč ho dohraje na obtížnostech 0, 1 i 2.
- Terén, stínování, obrysy, panely rozhraní.

## Zbývá
- Světy 2–5 (u21–u53), každý ověřit automatickým hráčem na 3 obtížnostech a snímky.
- Drak: hozený krystal musí volat BossDrak.crystal().
- Ikony (`game/ui/ikony`), ilustrace (`game/ui/obrazky`), ikona aplikace.
- Hlasy pro všechny věty v `game/audio/hlasy.json` (nástroj `tools/zvuk/hlasy.py`).
- Kontrola titulu, knihy, šatny, příběhu, pauzy, hádanek.
- Výkon, export, instalace na SteamOS, README, zdroje, nezávislá kontrola.

## Nástroje
- `botrun u11 0`, `foto`, `snim`, `gdcheck` jsou pomocné příkazy v kontejneru; spouštějí `godot --headless --path game -- --bot=u11 --obtiznost=0`, `--uroven=u11 --snimek=x.png --mista=x:z,x:z --barva=1`.
