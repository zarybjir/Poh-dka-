# Nad hřebeny

Letecká hra nad skutečnými horami pro Lenovo Legion Go S se systémem SteamOS. Běží i na jiném Linuxu x86_64 s podporou Vulkanu.

- Tři oblasti podle skutečných výškových a satelitních dat: Hallstatt a Dachstein, Großglockner v zimě, Geirangerfjord. Každá měří 24,6 × 24,6 km.
- Kampaň se 14 misemi: tratě s kruhy, závody, letecký den, doprovod, útok na pozemní cíle, vzdušné souboje a závěrečná vzducholoď.
- Šest časovek s duchem nejlepší jízdy, vlny protivníků, výcvik a volný let s objevováním míst.
- Akrobacie s rozpoznáním prvků a násobičem bodů.
- Pět letadel, vylepšení a zbarvení.
- Počasí, denní doba, turbulence, stoupavé proudy, přetížení a fotorežim.

## Instalace na Legion Go S

1. V režimu plochy otevřít na GitHubu kartu **Actions**, poslední úspěšný běh **Sestavení** a stáhnout artefakt `nad-hrebeny-linux`. Stažení vyžaduje přihlášení ke GitHubu.
2. Archiv rozbalit a v dané složce spustit v terminálu:

```
bash instalace.sh
```

Skript nepotřebuje práva správce. Hru uloží do `~/Games/nad-hrebeny` a přidá ji do knihovny Steamu, pokud to systém umožňuje. Jinak se přidá ve Steamu přes **Hry > Přidat hru mimo Steam**.

Pokud v repozitáři existuje vydání, stačí jediný příkaz:

```
curl -fL https://github.com/zarybjir/Poh-dka-/releases/latest/download/instalace.sh | bash
```

Vydání vznikne ručním spuštěním běhu **Sestavení** (Actions > Sestavení > Run workflow).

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

## Vývoj

Hra používá Godot 4.7.1 a GDScript. Zadání a technické dohody jsou v `SPEC.md`, příkazy v `CLAUDE.md`, zdroje a licence v `CREDITS.md`.
