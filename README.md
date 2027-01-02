# Nad hřebeny

Letecká hra nad skutečnými horami a městy pro Lenovo Legion Go S se systémem SteamOS. Běží i na jiném Linuxu x86_64 s podporou Vulkanu.

- Sedm oblastí podle skutečných výškových a satelitních dat: Hallstatt a Dachstein, Großglockner v zimě, Geirangerfjord, Zion v Utahu, Eiger s údolím Lauterbrunnen, Yosemite s El Capitanem a Patagonie s Fitz Royem. Každá měří 24,6 × 24,6 km.
- New York a Dubaj podle skutečných půdorysů a výšek budov, ve dne i v noci, se šesti misemi.
- Kampaň s 18 misemi: průlety kaňony, tratě s kruhy, závody, letecký den, doprovod, útok na pozemní cíle, vzdušné souboje a závěrečná vzducholoď.
- Bitvy pro jednoho nebo dva hráče na jedné obrazovce: letecký souboj, zabírání bodů, souboj armád, vlny protivníků a závod kruhy. Proti sobě i společně, s letouny řízenými počítačem.
- Čtrnáct časovek s duchem nejlepší jízdy, vlny protivníků, výcvik a volný let s objevováním míst.
- Akrobacie s rozpoznáním prvků a násobičem bodů.
- Osm letadel, vylepšení a zbarvení. Experimentální Rorýs s otočnými křídly a lasery přesahuje s posílením 2 500 km/h a poškození mu za letu opravuje robot Šroubek. Vážka natáčí křídla, ocas i motory podle řízení, umí zastavit ve vzduchu a otočit se na místě. Stíhačka F-35B „Poštolka“ startuje a přistává svisle.
- Lety v mracích se ztrátou viditelnosti, turbulencí a námrazou.
- Počasí, denní doba, turbulence, stoupavé proudy, přetížení a fotorežim.

## Instalace na Legion Go S

V režimu plochy otevřít Konsole a vložit:

```
curl -fL https://github.com/zarybjir/Poh-dka-/releases/download/nad-hrebeny/instalace.sh | bash
```

Stahuje se přibližně 1,7 GB. Skript nepotřebuje práva správce. Hru uloží do `~/Games/nad-hrebeny` a přidá ji do knihovny Steamu, pokud to systém umožňuje. Jinak se přidá ve Steamu přes **Hry > Přidat hru mimo Steam**. Opětovné spuštění hru aktualizuje, uložený postup zůstává.

Obrázky a ikonu do knihovny Steamu přidá samostatně tento příkaz, také v režimu plochy:

```
curl -fsSL https://raw.githubusercontent.com/zarybjir/Poh-dka-/claude/stoic-pasteur-45gakj/balicek/steam/obrazky.sh | bash
```

Vydání se aktualizuje ručním spuštěním běhu **Sestavení** (Actions > Sestavení > Run workflow).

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
| Křídelník: útok na cíl nebo krytí, podržení: formace | stisk pravé páčky | 1 krytí, 2 útok, 3 formace |
| Dýmovnice | Y | G |
| Rozhlížení | pravá páčka | I J K L |
| Kamera | kříž vpravo | B |
| Fotorežim | kříž vlevo | P |
| Pauza | Menu | Esc |

V nastavení lze zvolit míru pomoci s řízením, obrácení výškovky, kvalitu obrazu a cílovou snímkovou frekvenci.

Podvozek se ovládá sám. Vysune se při pomalém letu u letiště nebo lodi a po vzletu se zasune. Po dosednutí brzdí stisk levé páčky nebo X.

### Přehrávání záznamu

Záznam se otevírá z pauzy a z obrazovky s výsledkem. Ovládání je popsané přímo na obrazovce.

### Tažení

Na mapě se volí úsek na frontě. Útokem se úsek získává, obranou drží. Červená šipka ukazuje chystaný útok protivníka, vidět je se stanicí nebo po zaplacení průzkumu. Zásoby se dají použít na posilu, rakety navíc nebo opevnění. Útok na velitelství protivníka je možný od sedmi obsazených úseků.

### Dva hráči

V nabídce **Bitva** se zvolí režim a potom **Výběr ovladačů**. Místo hráče obsadí stisk tlačítka A na kterémkoli připojeném ovladači nebo Enter na klávesnici. Vestavěné ovládání konzole nemá přednost. Každý hráč má vlastní letoun, barvu, směr osy Y a rozložení tlačítek. Místa se dají prohodit a ovladače vyměnit i v pauze. Odpojení ovladače hru zastaví a otevře výběr.

Obrazovka se dělí pod sebe nebo vedle sebe. Hra ve dvou má vlastní nastavení grafiky, nastavení pro jednoho hráče zůstává beze změny.

## Vývoj

Hra používá Godot 4.7.1 a GDScript. Zadání a technické dohody jsou v `SPEC.md`, příkazy v `CLAUDE.md`, zdroje a licence v `CREDITS.md`.
