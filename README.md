# Ztracené barvy

Pohádková 3D plošinovka s hádankami pro děti od 6 let a pro 1 až 3 hráče, s vlastní obtížností pro každé dítě. Pro Lenovo Legion Go S (SteamOS), jiný Linux x86_64 a Windows.

![Ikona](game/ui/ikona.png)

| | |
|---|---|
| ![1-2](game/ui/obrazky/svet_1.jpg) | ![3-1](game/ui/obrazky/svet_3.jpg) |
| ![4-2](game/ui/obrazky/u42.jpg) | ![5-1](game/ui/obrazky/svet_5.jpg) |

Tato větev je samostatná hra. Ostatní větve repozitáře obsahují jiný projekt.

- Instalace a ovládání: [balicek/vydani.md](balicek/vydani.md)
- Zadání: [SPEC.md](SPEC.md), postup prací: [STAV.md](STAV.md), místa v úrovních: [DOMINANTY.md](DOMINANTY.md), pravidla: [CLAUDE.md](CLAUDE.md)
- Zdroje a licence: [CREDITS.md](CREDITS.md)

## Sestavení
Vyžaduje Godot 4.7.1 s exportními šablonami.

```
cd game && godot --headless --import && cd ..
balicek/sestavit.sh        # dist/ztracene-barvy-linux.tar.gz
balicek/sestavit-windows.sh # dist/ztracene-barvy-windows.zip, jde sestavit i na Linuxu
balicek/instalace.sh       # instalace z balíčku vedle skriptu, nebo z vydání
```
