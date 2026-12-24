# Ztracené barvy

Pohádková 3D plošinovka s hádankami pro děti od 6 let, s volitelnou vyšší obtížností. Pro Lenovo Legion Go S (SteamOS) a jiný Linux x86_64.

![Ikona](game/ui/ikona.png)

Tato větev je samostatná hra. Ostatní větve repozitáře obsahují jiný projekt.

- Instalace a ovládání: [balicek/vydani.md](balicek/vydani.md)
- Zadání: [SPEC.md](SPEC.md), postup prací: [STAV.md](STAV.md), pravidla: [CLAUDE.md](CLAUDE.md)
- Zdroje a licence: [CREDITS.md](CREDITS.md)

## Sestavení
Vyžaduje Godot 4.7.1 s exportními šablonami.

```
cd game && godot --headless --import && cd ..
balicek/sestavit.sh        # dist/ztracene-barvy-linux.tar.gz
balicek/instalace.sh       # instalace z balíčku vedle skriptu, nebo z vydání
```
