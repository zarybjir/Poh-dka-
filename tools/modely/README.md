# Modely
Spuštění: `/opt/bl/bin/python tools/modely/<soubor>.py [název...]`, pomůcky v `lib.py`. Výstup `game/models/<název>.glb`.
Po změně: `godot --headless --path game --import`, pak náhled skutečným stínováním:
`MODELY=a,b,c STYL=les ROZESTUP=2 OTOC=0 UHEL=38 VYSKA=0 snim res://tests/nahled.tscn /cesta/x.png` (asi 15 s). OTOC otáčí modely, UHEL=8 je pohled skoro zepředu.

## Pravidla vzhledu
- Styl: ručně malovaná kniha pohádek. Oblé, trochu nafouklé tvary, výrazná silueta, nadsazené proporce, žádná ostrá technická hrana. Obrysy a stínování dělá hra sama.
- Hra se hraje z izometrického pohledu na 8" displeji: detail musí být čitelný, raději méně větších tvarů než drobnosti.
- Barvy syté, ale malované (ne čistě #ff0000). Barevné přechody ve vrcholech (spodek tmavší, líce růžové) dělají hodně práce.
- Blender: Z nahoru, předek do -Y, levá strana postavy +X. 1 jednotka = 1 m. Počátek na zemi uprostřed. Otočení a měřítko uzlů nech nulové, jen posun do kloubu.
- Název materiálu = `<textura>[.<příznak>]`: drevo kura listi latka srst hladka kov tasky kamen cihla skala pernik snih led trava papir; příznaky svit, vitr (stromy a keře), trs (tráva, uhýbá hráči), ciste (oči), sklo.
- Sítě pod jedním uzlem se stejným materiálem slučuj do jednoho objektu (výkon).

## Uzly postav (počátek = kloub, vše pod `koren`)
`koren` > `telo` (boky) > `hlava` (krk), `ruka_l`, `ruka_p` (ramena) > `predlokti_l`, `predlokti_p` (lokty) > `dlan_p` (prázdný, úchop štětce); `koren` > `noha_l`, `noha_p` (kyčle, noha i s botou míří dolů).
Pod `hlava`: `oko_l`, `oko_p` (počátek ve středu oka, mrká se změnou výšky), `usta` (volitelné), `klobouk` (prázdný, vršek hlavy). Dále podle postavy: `kridlo_l`, `kridlo_p`, `ocas`, `celist`, `usi_l`, `usi_p`.
Kaňky bez končetin: `koren` > `telo` (počátek u země, hra ho mačká a natahuje) > `oko_l`, `oko_p`, `usta`.

## Měkké postavy (platí pro všechny)
Pokyn uživatele: **méně detailů, žádná strnulost.** Vzor: `mekke.py` (kubik, anicka, lucinka). Pohyb dělá `game/scripts/mekky.gd`: pánev, krk, hlava, ruce a nohy jsou na pružinách, končetiny jsou gumové trubice, které kreslí hra.
- Málo velkých oblých dílů, čistá barva s jemným přechodem (`hladka.ciste`), žádné textury, záhyby, knoflíčky navíc. Každá postava se pozná podle siluety a jedné věci.
- Tvary spojovat hladce (`un(.03–.06, ...)`), žádné ostré hrany.
- Obličej: tmavé oválné oči s odleskem, smějící se oči `rad_l/p`, tváře, pusa `usta` (výška = otevření).
- Vše, co může vlát (vlasy, uši, ocas, cíp, sukně, plášť, vousy, čepice), je vlastní uzel `v_<jméno>` s počátkem v místě uchycení. Hra ho rozhýbe sama.
- Uzly: `telo` (počátek pánev), `hlava` (krk), `oko_*`, `rad_*`, `usta`, `klobouk`, `cupryna`, `dlan_*` (zápěstí), `bota_*` (kotník).
- `svety.py`: brány, kašny, lampy, bedny a porost z hmoty daného světa. Název `<věc>__<svět>` nahradí ve světě obecnou věc bez změny kódu. Porost má řidší síť (tabulka `POROST`), protože se opakuje stokrát.
- `oslava.py`: 1. svět, oslava na konci 1-3 a hosté po cestě: dort, kolotoč, vláček, hostina, gramofon, dárky, svíčky, porost. Některé modely jsou jen z dřívější otevřené mapy a ve hře nejsou.
