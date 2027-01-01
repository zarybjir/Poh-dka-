**Ztracené barvy** je pohádková 3D plošinovka s hádankami pro děti od 6 let, s mladším sourozencem i od 3, pro jednoho až tři hráče u jedné obrazovky. Skřítek Kaňkal rozlil v knize pohádek inkoust a barvy zmizely. Anička, Kubík a Lucinka je vracejí kouzelným štětcem.

5 světů, každý z jiné hmoty (dort, porcelán, škrabací obrázek, peřiny, knihy), a v každém se hraje jinak: po želé se skáče stále výš, porcelán praská a je třeba přeběhnout, cesta tmou se vyškrábe štětcem, po peřinách se klouže po břiše a listy knih se otáčejí s každým skokem. Postavám chybí věci, které jim někdo z příběhu vyškrtl: děti je najdou na kresbě a samy dokreslí. Mezi hádankami čeká šestnáct her ze dvorka, které Vypravěč z knihy vyškrtl: slepá bába, škatulata, samá voda, čáp ztratil čepičku, koulovačka a další. 15 úrovní, 5 soubojů s bossy, tajná místa, krámek se zvířátky a 4 obtížnosti. Každé dítě má svou.

## Instalace (SteamOS, Lenovo Legion Go S, Steam Deck, jiný Linux x86_64)
V režimu plochy otevřít Konsole a vložit:

```
curl -fL https://github.com/zarybjir/Poh-dka-/releases/download/ztracene-barvy/instalace.sh | bash
```

Skript hru nainstaluje do `~/Games/ztracene-barvy` a přidá ji do Steamu mezi hry mimo Steam. Uložený postup zůstává i při nové instalaci. Obrázky do knihovny Steamu si hra doplní při prvním spuštění, zobrazí se po dalším startu Steamu.

## Aktualizace
Hra se aktualizuje sama. Při startu zjistí, zda je nová verze, stáhne ji (asi 180 MB, průběh je vidět) a rovnou ji spustí. Tlačítkem „Hrát hned“ se dá pokračovat ve staré, nová se pak převezme na úvodní obrazovce. Kdyby se nová verze nespustila, vrátí se předchozí. Vypnout to lze v Nastavení → Automatické aktualizace.

Verze vydané před 25. 12. 2026 to ještě neumějí, je potřeba je jednou znovu nainstalovat příkazem výše.

## Windows
Pro 64bitový Windows 10 a 11 a grafickou kartu s Vulkanem nebo DirectX 12.

1. Dole na této stránce stáhnout `ztracene-barvy-windows.zip` (asi 170 MB) a rozbalit ho.
2. Spustit `ztracene-barvy.exe`. Hra není podepsaná, Windows proto může zobrazit modré okno „Systém Windows ochránil váš počítač“. Pokračuje se přes „Další informace“ a „Přesto spustit“.

Nic se neinstaluje. Nová verze se stáhne a rozbalí přes starou, postup zůstane. Automatické aktualizace se Windows netýkají.

## Ovládání
| | Ovladač | Klávesnice |
|---|---|---|
| Pohyb | levá páčka, směrový kříž | WASD, šipky |
| Skok, potvrzení | A | mezerník |
| Skrčení | B, LT | Ctrl, C |
| Štětec: obarvit věc nebo z ní barvu vzít | X, RT | F, J |
| Použít, zvednout, položit, chytit bednu (tlačit i táhnout) | Y | E, K |
| Paleta barev: stisknout a páčkou vybrat, mezi dvěma barvami se míchá | LB, RB | Q, L |
| Nápověda | View | H, Tab |
| Rozhlédnutí | pravá páčka | |
| Pauza | ☰ | Esc, P |

Tabulka platí pro rozložení Xbox (A dole). V rozložení Nintendo je A vpravo, B dole, X nahoře a Y vlevo. Ovladač i rozložení si každý hráč zvolí v Ovládání, rozložení také tlačítkem X nebo Y při výběru postavy.

## Víc dětí různého věku
Na obrazovce „Kdo bude hrát?“ se další hráč přidá tlačítkem A na svém ovladači, na klávesnici mezerníkem (WASD) nebo klávesou Enter (šipky). Doleva a doprava mění postavu, nahoru a dolů obtížnost:

| Stupeň | Co znamená |
|---|---|
| Nejmenší (od 3 let) | srdíčka neubývají, postava skáče přes mezery sama a na kraji se zastaví |
| Pohádka (od 6 let) | 5 srdíček, pád nic nestojí |
| Dobrodružství (od 8 let) | 4 srdíčka, pád jedno stojí |
| Hrdina (od 10 let) | 3 srdíčka, nejtěžší hádanky |

Hádanky a nepřátelé se řídí nejstarším hráčem. Starší může mladšího nést: u kamaráda podržet Y, menší se vyhoupne na záda. Seskočí skokem. Krátké Y je plácnutí, kterým se míchají barvy.

## Android (zkušební verze)
Pro telefon nebo tablet se 64bitovým Androidem 7 a novějším a s Vulkanem. Jen k soukromé instalaci, v obchodě hra není.

1. V telefonu otevřít v prohlížeči tuto stránku a dole stáhnout `ztracene-barvy-android.apk` (asi 150 MB).
2. Otevřít stažený soubor. Android se zeptá na povolení instalovat z prohlížeče, to je potřeba jednou zapnout. Ochrana Play Protect může hlásit neznámého vývojáře.
3. Hra se drží na šířku. Levá půlka obrazovky je páčka, vpravo jsou tlačítka Skok, Dřep, Štětec, Ruka a Barvy, nahoře nápověda a pauza. Funguje i ovladač přes Bluetooth.

Obraz je proti Linuxu zjednodušený: méně rostlin, hrubší modely, bez zrcadlení ve vodě. Hra si sama snižuje rozlišení, když nestíhá. Naměřený počet snímků za sekundu je dole v okně Přestávka. Laděná je zatím hlavně první úroveň, další jdou hrát také. Automatické aktualizace se Androidu netýkají, nová verze se nainstaluje přes starou a postup zůstane. Kdyby ji telefon odmítl, je potřeba starou nejdřív odebrat a postup se tím smaže.

## Co není vyzkoušené
Hra zatím neběžela na skutečném Legion Go S. Plynulost, ovladač a zvuk jsou ověřené jen na počítači bez grafické karty, a to platí i pro Windows. Zrychlené spouštění pro Android zatím nebylo vyzkoušené na telefonu. Plynulosti pomůže Nastavení → Obraz → úsporný.
