Letecká hra nad skutečnými horami pro Lenovo Legion Go S se systémem SteamOS. Běží i na jiném Linuxu x86_64 s podporou Vulkanu.

- Pět oblastí podle skutečných výškových a satelitních dat: Hallstatt a Dachstein, Großglockner v zimě, Geirangerfjord, Zion v Utahu a Eiger s údolím Lauterbrunnen. Každá měří 24,6 × 24,6 km.
- Kampaň s 18 misemi: průlety kaňony, tratě s kruhy, závody, letecký den, doprovod, útok na pozemní cíle, vzdušné souboje a závěrečná vzducholoď.
- Devět časovek s duchem nejlepší jízdy, vlny protivníků, výcvik a volný let s objevováním míst.
- Akrobacie s rozpoznáním prvků a násobičem bodů.
- Pět letadel, vylepšení a zbarvení.
- Počasí, denní doba, turbulence, stoupavé proudy, přetížení a fotorežim.

Hratelná verze, která se ještě ladí. Na skutečném Legion Go S zatím nebyla vyzkoušena, plynulost proto není ověřená. Kvalitu obrazu lze změnit v nastavení.

## Novinky

- Kaňony Zion a Narrows, údolí Lauterbrunnen a severní stěna Eigeru se čtyřmi novými misemi a třemi časovkami.
- Povrch skal vychází ze skutečného laserového měření, hory v původních oblastech jsou členitější.
- Odražené světlo v údolích, stíny skalních výstupků, opar a nový tvar mraků.
- Hejna kavčat, racků a hus, orli, kondoři a paraglidisté.
- Vodopády s tříští.
- Větvené blesky v bouřce, hustší vánice, výbuchy s objemovým kouřem a troskami. Déšť už nedeformuje obraz.
- V dešti a vánici je vidět do dálky, kapky a námraza jsou jen na skle kabiny.
- Ostřejší obraz: rozmazání při rychlosti je vypnuté a dá se zapnout v nastavení.
- Rychlost u země: keře a balvany kolem trati, širší záběr, svist při minutí skal, tříšť nad hladinou. Tratě v kaňonech vedou níž.
- Čitelnější nabídky, popisky cílů a obrazovka s výsledkem. Vzducholoď s viditelným opláštěním.
- Pohled z kabiny a opravené ovládání nabídek gamepadem.

## Instalace nebo aktualizace

V režimu plochy otevřít Konsole a vložit:

```
curl -fL https://github.com/zarybjir/Poh-dka-/releases/download/nad-hrebeny/instalace.sh | bash
```

Stahuje se přibližně 800 MB. Skript nepotřebuje práva správce. Hru uloží do `~/Games/nad-hrebeny` a přidá ji do knihovny Steamu, pokud to systém umožňuje. Jinak se přidá ve Steamu přes **Hry > Přidat hru mimo Steam**. Opětovné spuštění hru aktualizuje, uložený postup zůstává.

## Ovládání

| Funkce | Gamepad | Klávesnice |
|---|---|---|
| Výškovka a křidélka | levá páčka | W A S D |
| Směrovka | LB / RB | Q / E |
| Tah | kříž nahoru / dolů | R / V |
| Posílení výkonu | LT | Shift |
| Brzda | stisk levé páčky | X |
| Střelba | RT | mezerník |
| Raketa | A | F |
| Světlice | B | C |
| Další cíl | X | T |
| Dýmovnice | Y | G |
| Rozhlížení | pravá páčka | I J K L |
| Kamera | kříž vpravo | B |
| Fotorežim | kříž vlevo | P |
| Pauza | Menu | Esc |

V nastavení lze zvolit míru pomoci s řízením, obrácení výškovky, kvalitu obrazu a cílovou snímkovou frekvenci.

Zdroje a licence jsou v souboru CREDITS.md v archivu.
