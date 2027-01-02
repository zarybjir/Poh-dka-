# Nad hřebeny

## Účel
Letecká hra s fotorealistickou krajinou pro Lenovo Legion Go S (jen Linux / SteamOS). Let nad skutečnými horami,
průlety kruhy, akrobacie a vzdušné souboje.

## Prostředí
- Godot 4.7.1, Forward+ (Vulkan), GDScript. Nativní běh na Linuxu x86_64 bez Protonu, bez závislostí.
- Cílové zařízení: 1920×1200 (16:10), AMD RDNA2/RDNA3 iGPU, sdílená paměť. Cíl 60 fps na výchozí předvolbě s FSR2.
- Ovládání: vestavěný gamepad (Xbox rozložení). Klávesnice je druhá možnost.

## Data
- Výšky: AWS Terrain Tiles (Mapzen terrarium). Satelitní barvy: Sentinel-2 L2A. Krytí: ESA WorldCover. Budovy a cesty: Overture Maps.
- Modely: vlastní (Blender skripty v `tools/`), Poly Haven (CC0), Objaverse (jen CC0 / CC-BY s uvedením autora).
- Všechny zdroje a licence jsou v `CREDITS.md`. NC a ND licence se nepoužívají.
- Postup hráče: `user://`.

## První verze
- 2 města: New York a Dubaj, den i noc.
- 7 horských oblastí: Hallstatt a Dachstein (léto), Großglockner (zima), Geirangerfjord (večer, fjordy), Zion (kaňony), Eiger a Lauterbrunnen, Yosemite (El Capitan, Half Dome), Patagonie (Fitz Roy, Cerro Torre).
- Občasná hejna ptáků a paraglidisté (`birds.gd`). Ptáci nemají vliv na hru.
- Kampaň s misemi: kruhy, závod, boj, akrobacie, doprovod, útok na pozemní cíle, závěrečný souboj.
- Bitvy pro 1–2 hráče na rozdělené obrazovce: souboj, zabírání bodů, souboj armád, vlny, závod. Proti sobě i společně, libovolné přiřazení ovladačů.
- Výcvik, volný let, časovka s duchem nejlepší jízdy, vlny nepřátel.
- Rozpoznávání akrobatických prvků (přemet, výkrut, Immelmann, půlvýkrut s půlpřemetem, nožový let, let na zádech, souvrat, nízký průlet) a násobič.
- Hangár: více letadel, vylepšení, zbarvení.
- Počasí, denní doba, objemové mraky, turbulence, stoupavé proudy, přetížení, pád, poškození.
- Fotorežim, nastavení grafiky a ovládání, automatické přizpůsobení kvality.

## Mimo rozsah
- Hra více hráčů, Windows a Android.

## Hotovo znamená
- [ ] Exportovaná hra pro Linux x86_64 se spustí a projde automatickým testem všech misí.
- [ ] Každou misi lze dokončit (ověřeno autopilotem) a prohrát.
- [ ] Hru lze celou ovládat gamepadem.
- [ ] Snímky ze všech oblastí a menu bez viditelných chyb.
- [ ] Instalace na SteamOS jedním skriptem.

## Technické dohody
- Souřadnice: metry, Y nahoru, +X východ, +Z jih. Střed oblasti je (0,0). Rozměr oblasti je 24576 m.
- Letadla: nos míří do -Z, vršek +Y, počátek v těžišti, měřítko 1:1.
- `game/regions/<id>/` (`hallstatt`, `glockner`, `geiranger`, `zion`, `eiger`):
  - `height.zst`: zstd, 4096×4096 uint16 LE, řádky od severu, sloupce od západu, vzorek (i,j) leží na
    x=(i+0.5)*6-12288, z=(j+0.5)*6-12288. Výška = h_min + v/65535*(h_max-h_min).
  - `far_height.zst`: totéž 2048×2048 pro čtverec 98304 m (48 m/px), stejný střed a stejné h_min/h_max.
  - `albedo.png/webp` (4096², sRGB, odstíněné stíny), `far_albedo` (2048²), pokrývají stejné čtverce.
  - `masks.png` 4096² RGBA: R hustota lesa, G ledovec/trvalý sníh, B voda jako SDF, A cesty jako SDF.
    SDF: 0.5 = hranice, větší = uvnitř, rozsah ±48 m (voda), ±24 m (cesty).
  - `buildings.bin`: int32 počet, pak float32 ×7 na budovu: x, z, délka, šířka, otočení rad (kolem Y), výška, typ.
  - `steny_*.zst` + `steny.json`: skutečné skalní stěny jako trojúhelníkové sítě ve čtyřech stupních podrobnosti
    (formát popisuje `balik()` v `tools/terrain/steny.py`, čte je `scripts/steny.gd`). `steny_zona.zst` (2048², R8) říká,
    kde za ně ustoupí terén. Srážky počítají dál s výškovou mapou.
  - `meta.json`: h_min, h_max, seznam jezer/hladin, názvy vrcholů a míst se souřadnicemi, zdroje.

  - Volitelně `vscale` (převýšení kolem hladiny údolí) a `routes` (tratě v kaňonech: x, z, výška nad zemí).
- Města (`newyork`, `dubaj`): formát záznamů budov, silnic a světel popisuje `tools/city/ROZHRANI.md`.
  Pořadí sestavení: `naip.py`, `teren.py`, `cesty.py`, `budovy.py`, `zeme.py`, `meta.py`, `trasy.py`, `palmy.py`, `styly_dopln.py`.
  `mesto_vyska.zst` jsou výšky střech, používají je stíny, odrazy, nárazy i vyhýbání (`Region.obstacle`).
- `game/textures/relief_*.png`: normála (RG), prohloubení (B) a výška (A) skutečných stěn ze swissALTI3D 0,5 m.
- `t_gi`: předpočítané odražené světlo a zakrytí oblohy horami, počítá se při načtení oblasti.

## Rozhodnutí
- 2026-12-29: Jeskyně (`jeskyne.gd`) jsou předem vypočítané (`tools/pobyt/jeskyne.py`): tři druhy (krápníková, štola, ledová) po čtyřech tvarech, každá má síť, mřížku podlahy, stropu a volného místa pro chůzi a místa věcí. Stojí mimo krajinu (`Jeskyne.KDE`), krajina se uvnitř nekreslí (`World.podzemi`). Vchody jsou jen ve skutečných skalách dosažitelných z vody (`tools/pobyt/mista.py` → `game/pobyt/mista.json`), v Zionu a ve městech nejsou. Postup je vždy stejný: klíč, mříž, vládce doupěte, truhla, navíc skrytá komora za dutou stěnou.
- 2026-12-29: Výroba má sedm oborů, tři stupně nářadí a stanice (oheň, pracovní stůl, tavicí pec). Postupy označené `plan` se musí najít. Pravidla a tabulky jsou v `pobyt.gd`, tvary staveb ve `stavby.gd`. Vlastní stavbu jde rozebrat sekerou, vrátí se polovina surovin.
- 2026-12-29: Tajemství (`tajemstvi.gd`) mají pevná místa a zapisují se do zápisníku. Události (`udalosti.gd`) přicházejí náhodně, nejvýš jedna najednou, a žádná neubírá nic, co hráč postavil.
- 2026-12-29: Na břeh se vystupuje z člunu tam, kde je mělčina, sklon do 51° a břeh do 2,2 m nad hladinou (`chodec.gd`), jinak šipka ukazuje nejbližší takové místo (`Rybar._hledej_pristav`). Pobyt na břehu (`pobyt.gd` pravidla a uložený stav, `tabor.gd` svět kolem hráče, `stavby.gd` tvary) je součást Rybaření a jen pro jednoho hráče. Pět potřeb ubývá pomalu: voda vydrží přes 20 minut, sytost přes 40. Po vyčerpání se hráč probere v člunu, přijde o polovinu zásob, nářadí a stavby zůstanou. V moři se pít nedá, kanystr je na člunu.
- 2026-12-29: Zvěř (`zver.gd`): jelen a laně slyší, vidí a cítí po větru, vlci krouží a bojí se ohně i pochodně, medvěd nejdřív varuje. Žije jen tam, kde ve skutečnosti je: v Yosemite a Zionu bez vlků, v Patagonii jen jeleni, ve městech nic. Krok nohou počítá hra inverzní kinematikou, modely mají jen kostru (`tools/models/zver.py`), srst jsou vrstvy nad tělem (`srst.gdshader`). Zkouší `tests/lov.tscn`, náhled bez světa `tests/zoo.tscn`.
- 2026-12-29: Místa trav a bylin počítá vedlejší vlákno po dílcích (`trava.gd`), karta dostane jen skutečně rostoucí trsy. Původní výpočet na kartě zpracoval 7 milionů trojúhelníků každý snímek, nyní je to nejvýš kolem 2 milionů včetně částí mimo pohled. Zkouší `tests/porost.tscn`. U vzrostlých stromů blízko chodce chybí větve do výšky asi 3 m, jinak by visely do pohledu.
- 2026-12-29: Výbava se vylepšuje v Dílně (`Vybava.DILY`, `MenuRyby.dilna`): prut a naviják mají čtyři díly po třech stupních, každý kus zvlášť, háčky, návazec a vábení jsou společné. Podmínkou je úroveň rybáře, kredity a u vyšších stupňů prutu a navijáku i počet ryb ulovených s daným kusem. Vlastnosti se čtou přes `Vybava.prut()`, `navijak()`, `vlasec()` a `konec()`, základní tabulky se nemění. Zkouší `tests/dily.tscn`, dopad na souboj `tests/ryby.tscn --boj --dil=3`.
- 2026-12-29: Ryba v rukou a ruce mají společný pohyb. Dlaně se kladou na spodní obrys těla spočítaný z modelu (`_bricho` v `rybar.gd`), ryby do 34 cm leží na jedné dlani, nad 125 cm zůstávají ve vodě u člunu.
- 2026-12-29: Rybu z velké hloubky vysiluje změna tlaku a unavená klade při tažení vzhůru menší odpor, zdolání ze 190 m tak trvá kolem minuty. V noci má rybář čelovku. Známá drobná vada: vpravo od vodopádu v Lauterbrunnenu prosvítá dírou ve stěně kousek hrubého terénu s pruhy, viditelný je jen zblízka.
- 2026-12-29: Za jasna je světlo tvrdší (`tvrde` v `scripts/world.gd`): slabší rozptýlené světlo, vyšší kontrast mapování tónů a menší přizpůsobení oka ve stínu, nad sněhem naopak silnější clona. Pod mraky a v noci platí původní hodnoty. Skála má patinu, světlé odlomy a teplejší a chladnější plochy (`ziva` v `teren_telo`) a ostrou kresbu i ve střední dálce, na nízké kvalitě bez ní. Na svislých plochách se barva bere z hrubší úrovně leteckého snímku, jinak se protáhne do pruhů.
- 2026-12-29: Devátý letoun je obojživelný „Ledňáček“ na plovácích s koly (`tools/models/ledna.py`), v hangáru od začátku bez kreditů. Vodu počítá `plovaky.gd` jako zvláštní druh podvozku: plavba, náběh na skluz, odskok při tvrdém dosednutí, kotvení. Rybařit jde jen s ním a jen v jednom hráči.
- 2026-12-29: Rybaření je samostatná část hry (`rybar.gd`, `rybolov.gd`, `ryby.gd`, `vybava.gd`). Výpočet ryb a souboje nemá obraz ani zvuk, takže ho zkoušejí `tests/ryby.tscn` a `tests/rybar.tscn` bez grafiky. Hloubky a jména vod jsou v `game/rybareni/dno` a vyrábí je `tools/terrain/dno.py`; hloubka vychází ze skutečné hloubky jezera a vzdálenosti od břehu, není to změřený profil. V Zionu není vhodná voda.
- 2026-12-29: Ryby jsou skutečné druhy podle oblasti. Modely vznikají ze zoologických kreseb (`tools/models/ryby.py`). Kredity za ulovené ryby jsou společné s hangárem. Za puštěnou rybu jsou zkušenosti, za ponechanou kredity, chráněné druhy se vždy pouštějí.
- 2026-12-29: Voda ve hře není průhledná. Rybu a nástrahu pod hladinou promítá shader `pod_vodou` na hladinu tam, kde je přes lom světla vidí oko.
- 2026-12-29: Letecký provoz jen ve volném letu (`provoz.gd`): dvě cvičná letadla na okruzích u letiště, trojice ve formaci, letoun, který se k hráči přidá, a kondenzační stopy. Nejsou cílem ani překážkou, hráči se vyhýbají. Letouny vzniknou při načítání a používají se opakovaně, za letu se nic nevytváří. Okruh se při načítání nanečisto obletí; v Geirangeru se do údolí nevejde, tam okruhy nejsou.
- 2026-12-29: Ptáci se objevují častěji, sedí na hladině a loukách a před nízkým průletem vzlétnou. Racci doprovázejí lodě, dravci hledají místo se skutečným stoupavým proudem.
- 2026-12-29: Voda má skutečné vlny (`scripts/vlny.gd`, `shaders/vlny.gdshaderinc`). Grafika i procesor sčítají stejných deset vln, takže člun, letoun na plovácích, lodě, splávek i ptáci leží na tom, co je vidět; při změně jednoho souboru se musí změnit i druhý. Výšku určuje vítr počasí a délka otevřené vody proti němu, u břehu vlny slábnou. Za bouře měří na otevřené vodě přes tři metry, láme se na nich pěna a po větru se táhnou pruhy. Herní výpočty rybaření zůstávají na klidové hladině, vlna posouvá jen obraz. Kontrola: `tests/vlny.tscn`.
- 2026-12-29: Převzata větev `codex/svetlo-za-letu`: expozice podle směru pohledu, světla měst a jejich odrazy na vodě a mokré vozovce, počasí déšť a místní světlo blesku. Noční tma a kontrast z ní byly slabé, proto je okolní světlo noci zhruba poloviční, svítidla 1,6krát silnější (`LIGHT`) a mapování tónů kontrastnější. Ve dne je rozptýlené světlo slabší a kontrast vyšší. Snímky pro porovnání: `tests/svetlo.tscn`.
- 2026-12-30: Noc ve městě podle skutečných leteckých fotografií: medián jasu snímku kolem 0,02 až 0,09, fasády téměř černé, světlo drží u ulic (`street_light` má mezi ulicemi tmu), nebe tmavé a neutrální bez hnědé. Záře města v mracích a u obzoru proto nemá barvu lamp. Odrazy na vodě počítá v noci `sloupce()` v `city_ground.gdshader`: najde břeh ve směru pohledu, posbírá okna, ulice a lampy a rozloží je podle sklonu vln. Náhodné paprsky se v noci nepoužívají, protože zrnily. Kde je rozptyl odrazu širší než políčko s lampou nebo dům (blízko a v bouři), platí jejich průměr, jinak by vznikaly klikaté čáry. Sklo budov zrcadlí jen svítící okna, ne střechy pod sebou (`mirror()`), jinak celé věže zbělají. Prosklené domy svítí slaběji a z boku zůstávají rozlišená tmavá a svítící patra. Blikání a čas vykreslení měří `tests/svetlo.tscn` s `--sled` a `--mer`.
- 2026-12-30: Letadla nic nezrcadlí. Odlesky krajiny a oblohy na laku, skle a budících při pohledu z kabiny rušily, proto jsou letadla matná (`matny` v `lit_body` a `glass`) a sklo vlastní kabiny se zevnitř nekreslí. Kapky a námraza na skle zůstávají, mají herní význam. V hangáru se letadla lesknou dál. Kontrola: `tests/kabina.tscn`.
- 2026-12-30: Vlastní letadlo v mraku: mlha se zředí jen v úzkém svazku od kamery k letadlu, kolem něj, pod ním i za ním zůstává hustá. Letadlo letí s kamerou, proto má mlha před ním historii na stejném místě obrazu a mlha za ním nesmí převzít historii z místa, kde bylo letadlo (`moje` a `zakryto` v `clouds.glsl`, totéž pro vektory pohybu při skládání). Bez toho letadlo táhlo průhlednou stopu a jeho obrys poskakoval. Kontrola: `tests/mrak_let.tscn`.
- 2026-12-31: Paprsky z mraků počítá průchod oparem v `clouds.glsl` (`paprsky`): vlhký vzduch pod mraky, kterým prochází světlo mezerami. Plnou sílu mají jen u počasí Po bouři (klíč `protrhané`, bez mezery kvůli spouštění testů), tam má výpočet i víc kroků. Ostatní počasí se nezdražuje.
- 2026-12-31: Noční světla lodí a letadla řídí `scripts/svetla.gd`: svítící body, paprsek ve vzduchu (`reflektor.gdshader`) a odraz na vodě (`lampy.gdshaderinc`), nejvýš 12 nejbližších zdrojů. Skutečné světlo na hladinu mají tři nejbližší lodě a letadlo pod 260 m. Ve dne nic z toho neběží.
- 2026-12-31: Polární záře svítí v noci nad Geirangerem, když nebe nezakrývá souvislý mrak. Kreslí se ve čtvrtinovém rozlišení oblohy a hýbe se přes globální hodnotu `cas_oblohy`; vestavěný TIME by při každém snímku přepočítal odlesky oblohy.
- 2026-12-31: Součet deseti pravidelných vln se z výšky opakoval jako tapeta. Každá vlna proto má po hladině jiný posun fáze a kolísavou sílu a vlny chodí ve skupinách (`vl_rozlad`, `vl_faze`, `vl_sila` ve `vlny.gdshaderinc`, táž čísla ve `scripts/vlny.gd`). Pěna se drží ve shlucích podle poryvů. Větší posun fáze už vypadá jako otisk prstu.
- 2027-01-02: Lodě v provozu mají brázdu, pěnu podél trupu a tříšť od přídě (`scripts/brazdy.gd`, `brazdy.gdshaderinc`), počítá se šest nejbližších. Jemné čeření vody kreslí `vl_ceren` ve třech velikostech, každou natočenou jinak.
- 2027-01-02: Obrázky a ikona do Steamu jsou záběry přímo ze hry (`tests/plakat.tscn`) s nápisem z písma Barlow Condensed, leží v `balicek/steam`. Do knihovny je dává `balicek/steam/obrazky.sh`, samostatně jedním příkazem nebo na konci instalace.
- 2027-01-02: Hra má vlastní repozitář `zarybjir/Nad-hrebeny`, hlavní větev `main`, a musí zůstat veřejný: spouštěč a instalace stahují bez přihlášení. Číslo verze je číslo běhu sestavení plus 300, aby navázalo na původní repozitář `Poh-dka-`. Tam zůstává jen přechodová verze, která starší instalace přesměruje sem.
- 2026-12-28: Spodní plochy letadel osvětluje zem pod letadlem, ne obloha (`shaders/odlesk.gdshaderinc`). Na nízké kvalitě je to vypnuté.
- 2026-12-28: Materiály raket, pum, záře a plechů i modely protivníků se drží po celý let. Godot zahodí shader s posledním materiálem, který ho používá, a při dalším odpalu ho překládal znovu (zásek přes 100 ms). Zákryt krajiny se promítá do čtyř snímků a příprava lesa má na snímek nejvýš zhruba milisekundu. Dlouhé snímky za letu hledá `tests/zaseky.tscn` (s oknem, `--mission=prvni --rozpad`).
- 2026-12-28: Svislé stěny ve všech horských oblastech jsou prostorové sítě, výšková mapa má na jednom místě jen jednu výšku a stěnu roztáhne. Eiger je z laserového mračna bodů swissSURFACE3D, včetně jasu odrazu, který ukazuje skutečné stékance a žíly. El Capitan a Half Dome jsou z laserového mračna USGS (kolem 86 bodů/m²). Zbytek Yosemite, Zion, Geiranger, Hallstatt a Glockner jsou z metrových výškových modelů, mračno pro ně veřejně není nebo se stahuje příliš pomalu. Podrobnost vybírá celý blok 192 m najednou, jednotlivé díly by u hranice chyběly. Terén u svislé hrany klesá až k patě, jinak by jeho hrubé trojúhelníky stěnou prorážely. Líc trojúhelníku je po směru hodin. Každá oblast má kolem 15 km² největších stěn, zbytek zůstává na výškové mapě. Parametr `--bez_sten` je vypne.
- 2026-12-28: Fitz Roy a Cerro Torre laserové měření nemají. Věže jsou vymodelované prostorově podle proporcí z fotografií (`tools/terrain/fitzroy_veze.py`), výšková mapa je k nim dorovnaná. Nahrazuje to kuželovité tvary z `fitzroy_towers.py`.
- 2026-12-24: Nativní Godot místo webu kvůli výkonu a Vulkanu na SteamOS.
- 2026-12-24: Skutečný terén místo generovaného, protože je nejvěrnější.
- 2026-12-25: Hory v původních oblastech jsou převýšené a doplněné o reliéf skutečných stěn kvůli členitosti. Výškoměr ukazuje původní nadmořskou výšku.
- 2026-12-25: Vzducholoď má slabší věže a čtyři pokusy, protože ji autopilot předtím neporazil.
- 2026-12-26: Budovy měst skládá shader ze záznamů v texturách, protože miliony stěn jako běžné sítě by se do paměti nevešly.
- 2026-12-26: Městské mise jsou přístupné od začátku, mimo postup kampaně.
- 2026-12-26: Tvar mraků počítá shader i procesor (`scripts/mrak.gd`) stejným vzorcem, aby proudění, námraza a viditelnost odpovídaly tomu, co je vidět.
- 2026-12-26: Křídelníka řídí stejný umělý pilot jako protivníky, rozkazy mu jen mění cíl a režim. Jeho sestřely se počítají veliteli bez násobku, aby zapnutý křídelník nebral medaile.
- 2026-12-26: Mise ve dvou používají běžné mise s druhým místem ve stejném týmu. Tratě, závody a časovky zůstávají pro jednoho.
- 2026-12-26: Průstřely a utržené části počítá shader z bodů a rovin řezu, modely letadel zůstávají beze změny.
- 2026-12-26: Záznam letu ukládá polohy a události dvacetkrát za sekundu a přehrává je v téže scéně, takže nevyžaduje video ani opakovaný výpočet letu.
- 2026-12-26: Podzim barví koruny a svahy přímo ve vzhledu stromů a země. Žádná oblast kvůli tomu nemá druhou sadu textur.
- 2026-12-26: Stav tažení je jeden slovník v uložené hře (`scripts/tazeni.gd`), bitvy používají stávajících pět režimů. Vyváženost hlídá `tests/tazeni.tscn`.
- 2026-12-26: Mapy tažení vznikají z herních dat nástrojem `tools/mapy_tazeni.py`.
- 2026-12-26: Šestý letoun je vlastní návrh (RX-1 „Rorýs“) a nenapodobuje stroj ze známých filmů ani jeho jméno. Je dostupný bez kreditů, denní výzvy ho nevybírají a soupeři v závodech se jeho rychlosti nepřizpůsobují.
- 2026-12-26: Laserový paprsek letí rovně a místo dopadu na zem se počítá už při výstřelu. Při 2 600 m/s by ho kontrola po snímcích v terénu minula.
- 2026-12-26: Robot chodí po trupu podle předpočítané mřížky výšek hřbetu (`rorys_hrbet.json`). Nohy počítá inverzní kinematika, model nemá kostru.
- 2026-12-26: Stromy, keře a balvany se umisťují podle viditelného sklonu terénu včetně převýšení, ne podle sklonu z původních dat.
- 2026-12-27: Sedmý letoun je vlastní návrh (RX-2 „Vážka“) podle vážky jako hmyzu. Pohyblivé části jsou samostatné uzly modelu a natáčí je skript podle skutečné úhlové rychlosti a řízení (`scripts/vazka.gd`), model nemá kostru ani uložené animace.
- 2026-12-27: Vážku pod pádovou rychlostí a při brzdění nese tah motorů, takže nepadá do vývrtky. Nos se při brzdění otáčí nezávisle na směru letu. Ostatní letouny létají beze změny.
- 2026-12-27: Vyčerpané posílení se znovu zapne až po uvolnění tlačítka. Mraky předávají zvětšování obrazu vlastní vektory pohybu, bez nich při vysoké rychlosti problikávaly.
- 2026-12-27: Osmý letoun je F-35B „Poštolka“. Povrch je vymodelovaný znovu (`tools/models/f35.py`), proporce vycházejí z modelu F-35A od WTigerTw pod licencí CC-BY 4.0. Zbarvení a znaky jsou vlastní, bez označení skutečných letectev.
- 2026-12-27: Vis Poštolky má vlastní řízení (`_hover` v `scripts/aircraft.gd`): páka určuje svislou a boční rychlost a letoun ji drží sám. Mimo dráhu a palubu vis neklesne pod sedm metrů nad terén.
- 2026-12-27: Myš vybírá položky nabídky jen při skutečném pohybu. Seznam posunutý pod stojícím, na konzoli neviditelným kurzorem dříve bral výběr zpátky. Hlídá to `tests/nabidky.tscn`, tuhle část jen při běhu s oknem.
- 2026-12-27: Omezení úhlu náběhu je spojité, předtím se v ostrých zatáčkách zapínalo a vypínalo několikrát za sekundu. Na hranici oblasti letoun řídí krátce autopilot (`_turn_back` v `scripts/seat.gd`), skok zůstal jen jako pojistka. Obojí měří `tests/plynulost.tscn`.
- 2026-12-27: Mraky se skládají s ohledem na posun snímku z FSR2 a jejich historie se do mezí okolí jen přitahuje. Obrys se vždy hýbe s mrakem.
- 2026-12-28: Skalní stěny do 1 150 m od kamery vystupují přímo v síti terénu (`vystup` v `terrain.gdshader`), podle výšky ze snímku skály a z naměřeného reliéfu. Dlaždice u kamery se kvůli tomu půlí až na krok 0,75 m. Srážky počítají s původní plochou, odchylka je nejvýš pět metrů. Na nízké kvalitě je tvarování vypnuté.
- 2026-12-28: Mapy a kresba se na stěně čtou podle původního, nevytvarovaného místa. Jinak by se na svislé stěně natáhly do pruhů.
- 2026-12-28: Barva, směr puklin, kontrast a rezavé plochy skály se nastavují pro každou oblast zvlášť (`rk` v `scripts/world.gd`) podle fotografií z Wikimedia Commons. Fotografie sloužily jen k porovnání, ve hře nejsou.
- 2026-12-28: Krajina se dá poškodit: krátery, spáleniště, vyhozená hlína, roztátý sníh a polámané ohořelé stromy (`scripts/rany.gd`, `shaders/rany.gdshaderinc`). Drží do konce letu, nejvýš 255 zásahů, starší mizí. Grafika i procesor počítají stejný tvar, takže s krátery počítají i srážky. V záznamu letu se objevují ve správný čas. Na letišti, na vodě a ve městech kráter nevznikne, zůstane skvrna. Budovy se neboří. Hlídá to `tests/rany.tscn`.
- 2026-12-28: MB.5 a F-35B nesou pumy. Shazuje je tlačítko raket, když není zaměřený cíl nebo když puma na zaměřený pozemní cíl sedí. Volné tlačítko na ovladači už není.
- 2026-12-28: Každá krajina je ve vydání samostatný soubor `oblast_<id>.pck` (`balicek/oblasti.gd`), hra je připojí při startu. Jeden společný soubor se blížil 2 GB, což je u GitHubu nejvyšší velikost.
- 2026-12-28: Nové oblasti `yosemite` (laserové měření USGS 3DEP) a `fitzroy` (Copernicus GLO-30). Třicetimetrová data věže Fitz Roye a Cerro Torre zarovnají, proto jejich tvar domodeloval `tools/terrain/fitzroy_towers.py` podle poloh a výšek z OpenStreetMap a podle fotografií.
- 2026-12-28: Vodopády s položkou `line` v `meta.json` vedou přesně podle zmapovaného toku (`tools/terrain/falls.py`), ostatní dál hledají nejprudší místo v okolí.
- 2026-12-28: Povrch kráterů má vlastní vrstvu `hlina` (hroudy a kameny, `tools/env/terrain_tex.py`), čtenou ve dvou měřítkách.
