# Ztracené barvy

## Účel
Pohádková izometrická 3D plošinovka s hádankami pro děti od 6 let, s volitelnou vyšší obtížností. Lenovo Legion Go S (jen Linux / SteamOS).

## Příběh
Skřítek Kaňkal rozlil v kouzelné knize pohádek inkoust a barvy z ní zmizely. Tři děti, Anička, Kubík a Lucinka, vstoupí do knihy s kouzelným štětcem,
provází je světluška Jiskra. Barvy se vracejí stránku po stránce. Kaňkal je tečka, která nechtěla udělat za pohádkou konec, a hodný Vypravěč je slovo KONEC. Děti ho přepíšou na NEKONEC. Jiskra je začátek.
Každá postava visí na nitkách role, kterou jí Vypravěč napsal. Děti ji vysvobodí a dostanou střípek, dětskou kresbu s kouskem příběhu, a postava pak jde kus cesty s nimi. Patnáct střípků (album) dohromady vypráví, kdo pohádku nakreslil a proč se nikdy nedočkala konce.

## Prostředí
- Godot 4.7.1, Forward+ (Vulkan), GDScript. Nativní Linux x86_64, bez závislostí.
- 1920×1200 (16:10), iGPU AMD RDNA2/3, cíl 60 fps. Gamepad (Xbox rozložení) i klávesnice. Celou hru lze ovládat gamepadem.
- Vzhled: vlněné děti v papírovém světě, kde je inkoust živel. Krajina z vrstveného papíru, kaňky z mokrého lesklého inkoustu, voda odráží oblohu i stavby. Svět se před hráčem dokresluje a Vypravěč ho odkresluje. Nevybarvená místa jsou tužkový náčrt, barva se rozlévá od hráče a od vyřešených hádanek.

## Hra
- Pohyb: chůze a běh, skok (proměnná výška), dřep a plazení, tlačení a tahání beden, zvednutí / nesení / hod, použití (páky, postavy), štětec (barvení, zahnání kaněk), dupnutí na nepřítele.
- Barvy se sbírají na paletu: červená, modrá, žlutá, od každé nejvýš 3 dávky. Tlačítko palety (Q, LB i RB, na dotyku ikona) otevře kolo už krátkým stiskem a kolo zůstane otevřené, dokud si hráč nevybere nebo ho nezavře. Barvy se míchají jen v kole a jen když si hráč míchanou barvu sám vybere: zelená = modrá+žlutá, oranžová = červená+žlutá, fialová = červená+modrá. Barva jde z věci i brát: barva, která ve věci je, se mávnutím vezme na paletu, barva, která v ní chybí, se přidá (fialová − modrá = červená). Vybrat jde i prázdná sklenička, ta jen bere. Než hráč mávne, ukáže se u něj výsledek. Od 4. světa jsou věci přemalované na špatnou barvu a bublina nad nimi ukazuje správnou. Piják na podlaze vysaje paletu, takže se místnost řeší jen barvami, které v ní jsou, a kdo je z ní vynese, tomu se vrátí do původních věcí. Každá barva má i značku kvůli barvosleposti: červená jablko, modrá kapka, žlutá hvězda, zelená list, oranžová plamen, fialová obláček.
- O tom, čím se náčrt stane, rozhoduje barva: červená pruží (muchomůrka), modrá zvedá (vodní výtah), žlutá svítí a nese (most), zelená roste (stonek), oranžová hřeje (oheň, taje led), fialová se vznáší (obláček). Barvit jde i bedny.
- Sběr: kapky barvy (běžné), v každé úrovni 3 zlaté slabiky (skryté), které složí slovo a to v úrovni ožije; za ně kloboučky v šatně a věci v kresbě dětského pokoje.
- Kaňky jsou malí nepřátelé. Skok nebo mávnutí štětcem je zažene a dají pár kapek. Přemalování kaněk na pomocníky je na přání uživatele zrušené (nefungovalo).
- Kapky mají cenu: v krámku se za ně kupují zvířátka, stopy za štětcem a bonusy, na každé stránce naplní vyschlou studánku (`studanka.gd`), která dá srdíčko navíc. Stránky skládají pohádku o kaňce a otevřou tajnou úroveň.
- Výuka je přímo v 1-1, cestou. Každý pohyb nejdřív předvede nakreslená postavička, štítek nahoře ukazuje tlačítko podle zařízení a lekce skončí, až si ho dítě samo zkusí. V přestávce a v knize je přehled Jak se hraje.
- Úkoly: nahoře je štítek s obrázky, co se má právě teď udělat a proč. Od věci k bráně, kterou otevírá, vede po zemi stopa a nad bránou visí obrázek toho, co ji otevře. Platí v celé hře.
- Příběh jde po stránkách za sebou, každá úroveň je jedna cesta. K volnému zkoumání slouží tajná místa, odbočky, které k postupu nejsou potřeba. První svět je cesta na narozeniny ježibaby: hosté u překážek předvedou, co nejde, a na konci 1-3 je oslava s dortem a ohňostrojem.
- Svět je živý: u cesty žijí obyvatelé podle světa, porost a drobnosti reagují na dotek.
- Postavy s dovedností: vysvobozená postava jde s dětmi. Sama ukáže na schovanou věc, zdrží kaňku a občas přidá srdíčko.
- Nepřátelé: kaňka, létavka (inkoustový netopýr), pichlouš (ostny, nedá se na něj dupnout), plivník (stojí a plive), tlustokaňka (rozdělí se), kalamářník (kalamář se štítem zepředu). Zahnaný nepřítel se změní v motýla nebo květinu.
- Světy, každý 3 úrovně, třetí končí bossem: 1 Pohádkový les, cesta na oslavu (Velká kaňka), 2 Vodníkův mlýn (vodník Brčál), 3 Dračí jeskyně (drak Škvárek), 4 Ledové království (král Rampouch), 5 Inkoustový zámek (Kaňkal).
- Hádanky: desky a bedny, páky v kombinaci, barvy a míchání, opakování melodie, tvary do otvorů, počítání, doplnění řady, zrcadla a paprsek, posuv po ledu, ozubená kola, vybarvení všech políček jedním tahem, slovní hádanky sovy s obrázkovou odpovědí, úkoly pro postavy.
- Obtížnost má každé dítě svou, volí se na kartě postavy a hra si ji pamatuje. Nejmenší (od 3 let): srdíčka neubývají, postava sama přeskočí mezeru i schod, na kraji propasti se zastaví, nepřátelé jdou po starších. Pohádka (od 6): 5 srdíček, pád nic nestojí, automatické nápovědy. Dobrodružství (od 8): 4 srdíčka, pád jedno stojí. Hrdina (od 10): 3 srdíčka.
- Hádanky, nepřátelé a bossové se řídí nejvyšším zvoleným stupněm (`Game.diff`), tresty a pomoc stupněm dítěte (`Hrac.um`, `Hrac.po`, `Hrac.ztrata`). Hra nikdy nekončí, návrat je ke kašně barev.
- Nošení: podržením „použít“ u kamaráda se menší vyhoupne většímu na záda. Větší s ním běhá, skáče a plazí se, má sílu dvou na těžkou bednu. Menší ze zad mává štětcem, míchá plácnutím a seskočí skokem.
- Ovládání: každý hráč si vybere ovladač a jeho rozložení (Xbox: A dole, Nintendo: A vpravo), na obrazovce Ovládání nebo při výběru postavy. Hra si rozložení pamatuje podle ovladače.
- Dva a tři hráči: každý nese jednu základní barvu, míchá se plácnutím. K tomu, kdo se zatoulá, ukazuje šipka, bublina ho vrátí po 9 s. Kdo se přidá v rozehrané hře, přetrhne si nitky sám a ruka místo něj odnese Perníčka nebo Myšáka. Dveře pro všechny, dvojité desky a těžké bedny jeden hráč nezvládne.
- Vše důležité je namluvené, protože šestileté dítě nemusí číst. Nápovědu lze vyvolat tlačítkem.

## Mimo rozsah
- Hra po síti, vydání v obchodech.

## Hotovo znamená
- [x] 15 úrovní s 5 bossy, každou projde automatický hráč skutečným vstupem na všech obtížnostech.
- [x] Menu, výběr stránky, šatna, nastavení, ukládání, závěr. Vše ovladatelné gamepadem.
- [x] Snímky ze všech úrovní bez viditelných chyb.
- [x] Hra pro dva a tři hráče na jedné obrazovce projde všemi úrovněmi.
- [x] Každá úroveň má jedno nezapomenutelné místo s výhledem kamery (DOMINANTY.md).
- [ ] Hlasy: klidné tempo (kolem 3,5 slabiky za sekundu), živá melodie, srozumitelnost ověřená rozpoznáním řeči. Přízvuk posoudí člověk poslechem.
- [x] Každá úroveň má vlastní nápad, napínavou pasáž a vytrženou stránku. Stránky a kapky odemykají bonusy v albu.
- [x] Exportovaná hra pro Linux x86_64 se spustí. Instalace jedním skriptem.

## Technické dohody
- 1 jednotka = 1 m. Y nahoru. Hrdina je vysoký 1,0 m, skočí 1,35 m vysoko a asi 3,5 m daleko. Průchod pro plazení je 0,6 m.
- Kamera: úhel záběru 20°, stojí směrem (-x, +y, +z) od hráče, takže +x je na obrazovce vpravo nahoru a -z vlevo nahoru. Úrovně postupují hlavně k +x.
- Modely vznikají skripty v `tools/modely/*.py` (bpy 5.3 v /opt/bl), výstup `game/models/*.glb`. Přední strana míří do **+Z** (v Godotu), počátek u země uprostřed. Bez UV a obrázků.
  - Barva je v atributu vrcholů (COLOR_0, lineárně podle glTF). Povrch určuje název materiálu: `<textura>[.<příznak>...]`.
  - Textury: drevo, kura, listi, latka, srst, hladka, kov, tasky, kamen, cihla, skala, pernik, snih, led, trava, papir. Příznaky: `svit` (svítí vlastní barvou), `vitr` (kývá se), `sklo` (průhledné), `ciste` (bez textury, pro oči).
  - Pohyblivé části jsou samostatné uzly s počátkem v kloubu. Názvy uzlů postav viz `tools/modely/README.md`.
- Texty a hlasy: `game/audio/hlasy.json` {id: {kdo, text}}, zvuk `game/audio/hlasy/<id>.ogg`.
- Úrovně: `game/levels/u<svět><číslo>.gd`, geometrie pomocí obdélníků a kruhů s absolutními souřadnicemi, součástí je i postup automatického hráče.

## Rozhodnutí
- 2026-12-24: Samostatná větev bez společné historie, protože v repozitáři je jiná hra (Nad hřebeny).
- 2026-12-24: Vlastní modely a textury generované skripty. Placené služby se nepoužívají.
- 2026-12-25: Hra pro 1 až 3 hráče na jedné obrazovce (přání uživatele).
- 2026-12-25: Proměna vzhledu: vlna, papír, inkoust jako živel, jedna dominanta v každé úrovni.
- 2026-12-25: Hlasy modelem Supertonic 3 (váhy OpenRAIL-M, zdarma, ve hře jsou jen nahrávky). MOSS-TTS zamítnut: krátké í, useknutá slova. OmniVoice zamítnut: podmínka NC. Každá věta se mluví zvlášť, vybírá a dolaďuje podle měření: délka samohlásek, konce slov, pauzy jen u interpunkce, rovné tempo, melodie konce věty.
- 2026-12-26: Paleta místo jedné barvy na štětci: barvy se sbírají, přepínají, míchají u postavy a berou zpět (přání uživatele).
- 2026-12-26: Barva se z věci dá brát po složkách a tím se věc opraví (nápad uživatele). Zavádí se v 4-1, rozvíjí v 4-3 a 5-2. Příběhový důvod: Vypravěč věci přemaloval.
- 2026-12-26: Každá kapitola má závěrečnou stránku, kde se svět vybarví a vypravěč otiskne KONEC (podnět uživatele).
- 2026-12-26: Úkoly postav vycházejí z příběhu a každý dá střípek (přání uživatele). Původní úkoly typu „najdi mrkev“ zrušeny.
- 2026-12-26: Ve více hráčích je spolupráce nutná (přání uživatele).
- 2026-12-26: Hlasy z Gemini TTS (`tools/zvuk/gemini.py`), schválené poslechem. Podmínky Gemini API (znění od 23. 3. 2026) zakazují použití v aplikacích pro děti do 18 let a neříkají, zda to platí i pro předem namluvené soubory. Uživatel o tom ví a rozhodl hlasy zveřejnit. Hra službu za běhu nevolá. Náhradní cesta: `tools/zvuk/hlasy.py` (Supertonic 3), nahrávky jsou v commitu c9c6a68.
- 2026-12-26: Každé dítě má vlastní obtížnost a starší můžou mladší nést na zádech (přání uživatele). Hádanky se řídí nejstarším, protože je řeší on; mladší dostane pomoc a netrestá se.
- 2026-12-26: Každý hráč si volí ovladač a rozložení Xbox nebo Nintendo (přání uživatele). Kdo se přidá pravým tlačítkem, má rozložení Nintendo nastavené rovnou.
- 2026-12-26: Souboj s bossem má tři dějství, každé změní pravidla. Dřív boss opakoval jeden vzorec až do konce.
- 2026-12-26: Každý svět je z jiné hmoty, kterou dítě zná z domova (podnět uživatele: „Prostředí mi připadá dost generické“): les = dort a sladkosti, mlýn = porcelán s cibulákem, jeskyně = škrabací obrázek a pastelky, led = peřiny a pletení, zámek = knihy. Dřív měly všechny stejnou trávu, stěny, bránu, kašnu a lampu, lišila se jen barva.
- 2026-12-26: Každý svět má vlastní způsob pohybu odvozený z hmoty (nápad uživatele: „prostředí by mohlo vyžadovat jiné vzorce pohybu“). 24 úseků, dva v každé běžné úrovni a jeden před bossem, v 1-1 jen jeden na konci. Tabulka v PARTITURA.md.
- 2026-12-26: Zkušební verze pro Android jako APK k soukromé instalaci, ne v obchodě (přání uživatele; hlasy z Gemini tam být nesmějí, viz výše). Obsahuje celou hru, laděná je zatím první úroveň. Úsporný obraz a dotyk zapíná `Game.mobil`, verze pro Legion se nemění. O dalším ladění rozhodne zkouška na skutečném telefonu.
- 2026-12-26: Pohádka se opravuje i kreslením, ne jen stříháním nitek (podnět uživatele: „Děti opravují pohádku tak, jak má být, a ne jen trhají provázky“). Šest postav čeká na věc, kterou jim Vypravěč z příběhu vyškrtl: přestřižené nitky dorostou, dokud ji děti nedokreslí. Co chybí, napoví dětská kresba v úrovni. Dítě vybere kartičku, barvu a objíždí obrys (`scripts/dokreslovani.gd`, `kresby.gd`, obrázky `tools/kresby/stripky.py dokresli`). V 5-3 zbude prázdná stránka na vlastní kresbu, ta se pak ukáže v závěru a v albu.
- 2026-12-26: Věc potřebná k postupu se nesmí dát ztratit ani donést pozdě. Mrkev zajíci zůstane a schová se do nakreslené kapsy; nápovědy zmizí, jakmile přestanou platit.
- 2026-12-26: Síť terénu se počítá na všech jádrech a jen tam, kde se výška opravdu mění (uživatel hlásil pomalé spouštění na telefonu). Příprava úrovně 1-1 klesla na zkušebním počítači z 6,5 s na 0,7 s a terén má méně než polovinu trojúhelníků.
- 2026-12-26: Kamera sama uhýbá jen tehdy, když ukazuje otevřenou bránu mimo obraz, a dává to najevo filmovými pruhy (uživatel hlásil, že občas divně sjede do strany). Ukázka už nepřeruší rozhovor, který mezitím začal, a pravá páčka s vůlí mimo střed obraz neposune.
- 2026-12-27: Opakované úkoly nahrazené novými nápady (rozbor hry očima šestiletého dítěte, uživatel dříve: „je to moc stejné“). Barevné světlo ve 3-2, nakreslená cesta a kola vlaku ve 2-2, Cukr, káva, limonáda v 5-1, povinný ježek ve 4-2. Přehled v PARTITURA.md, část Každý úkol jednou.
- 2026-12-27: Deset opakujících se nebo „školních“ úkolů (kvízy, tvary, bedny na desky, zrcadla, kola) nahradily hry ze dvorka (uživatel: „zaměř se na gameplay, zábavnost, kreativitu a rozmanitost úkolů“). Patří do příběhu: Vypravěč je z knihy vyškrtl, děti je vracejí. Přehled v PARTITURA.md, část Hry ze dvorka.
- 2026-12-27: Hráč má postavu v ruce od první scény: visí na nitkách a může s ní škubat. Stejně se vrátí ve finále. Úvod v knize je o jednu stránku kratší.
- 2026-12-26: Vyhlídka je krátký záběr, ne stav (uživatel: „vešel jsem na novou scénu a kamera začala snímat z boku, než jsem se pohnul“). Na každém místě se ukáže jednou, s filmovými pruhy, 2,2 s postava počká a nejpozději za 4,5 s se kamera sama vrátí. Výjimka je bonusová u61, kde je hádanka na obloze.
- 2026-12-27: Nic potřebného se nesmí ztratit. Věc puštěná při pádu do propasti se vrátí na místo, kam bublina vrátí dítě, a modrá v 5-2 má kalíšek nahoře i pro jednoho hráče. Kdo při začátku rozhovoru zrovna skáče, doletí. Poškozený postup nahradí záloha `postup.json.bak`. Hlídá to `--obrazovka=zachrana`.
- 2026-12-27: Zrychlení na telefonu (uživatel: „hra je na mobil hodně náročná“). Textury mají mipmapy a kompresi pro grafiku, obraz začíná na 50 % a naměřené rozlišení si hra pamatuje. Stíny se počítají jen tam, kam je vidět, malé rostliny stín nemají, reliéf stěn je jen v horních 2 m a postavy mimo obraz stojí. Na zkušebním počítači ubylo 28 až 41 % trojúhelníků a asi třetina grafické paměti. Na skutečném telefonu to vyzkoušené není.
- 2026-12-27: Šest dalších slabších míst dostalo vlastní hru (uživatel: „vylepši další slabá místa“): klubka v 1-2, obruč ve 2-1, žabky ve 2-3, prasátka ve 3-2, bruslení ve 4-2 a honěná ve 5-1. Ve hře už není žádný kvíz s výběrem odpovědi. Nejmenší dosáhnou štětcem dál, protože se zastavují dál od hrany a ve 3-2 kvůli tomu nešlo dojít do cíle.
- 2026-12-27: Dítě nesmí hádat, co dál (přání uživatele). Po chvíli bez postupu (9 s Nejmenší, 15 Pohádka, 30 Dobrodružství, 75 Hrdina), po chybě nebo po stisku nápovědy doletí Jiskra k věci, která je na řadě, a štítek ukáže tlačítko, barvu a co udělat. V souboji ukáže slabou chvíli bosse.
- 2026-12-27: Náčrt ukazuje barvu, kterou chce, na všech obtížnostech kromě Hrdiny. Nevybarvený most je jen obrys, aby nevypadal pochozí.
- 2026-12-27: Po několika pádech na stejném místě (2 Nejmenší, 3 Pohádka, 5 Dobrodružství) bublina přenese hráče za díru. Nesplněný úkol nikdy nepřeskočí.
- 2026-12-28: Verze pro Windows (přání uživatele „uměl bys to portnout na windows?“): jeden .exe v ZIPu, bez automatických aktualizací, zkouší se na Windows v GitHubu.
- 2026-12-28: Průzkum, obarvené kaňky, kapky s cenou, květina jako schodiště (přání uživatele: hra je lineární, kapky nemají hodnotu). Zkušební přestavba jen v 1-2, další úrovně až podle toho, jak děti baví. 1-1 zůstává jednoduchá.
- 2026-12-28: Úrovně 1-1 až 1-3 nahradila jedna otevřená mapa, kaňka se nosí jako nářadí a postavy mají vlastní dovednost (uživatel: „barvení kaněk je k ničemu a to i postavy, co jdou s tebou, pořád hrozně lineární“). Další čtyři světy až podle toho, jak les zaujme děti. Staré úrovně zůstávají v souborech, spustí je jen `--uroven=u11`.
- 2026-12-29: První svět přestavěn na jedno téma, Zrušenou oslavu (podnět uživatele: svět je generický, místa se nepoznají, málo se hýbe). Každé místo má vlastní zem, stěny, porost a jednu velkou věc, která se po vysvobození rozhýbe. Přemalování kaněk zrušeno. Další světy podle stejného vzoru (porcelánové město kolem obřího kola, spící drak, zamrzlé moře s velrybou, zámek s NEKONCEM) až po vyzkoušení prvního.
- 2026-12-29: Zpět k příběhu po stránkách (uživatel o otevřené Oslavě: „tohle se ti nepovedlo. Vrať se k lineárnímu systému vyprávění, ale oživ svět“). Otevřená mapa `u10` je zrušená, z ní zůstala tajná místa, kolotoč, vláček, svíčky a ohňostroj. V celé hře přibyl štítek úkolu, stopy po zemi, obrázky nad bránami a obyvatelé. Průsvitné je jen to, co stojí mezi kamerou a postavou, ne věci za ní.
- 2026-12-30: Stránky 1-1 a 1-2 dostaly vlastní závěr (uživatel: „v prvních dvou kapitolách se nic moc neděje, jenom jdu ke knize“): souboj o ukradené dárky a záchrana kapely. Vyschlá studánka je na každé stránce a dá srdíčko navíc, kapek zadarmo je méně (uživatel: „kapek mám řádově víc, než potřebuji“).
- 2026-12-30: Želé zrušeno (uživatel: pro děti moc těžké v izometrickém pohledu), 1-2 a 1-3 začínají rovnou příběhem. Ježibaba se bojí, že na oslavu nikdo nepřijde, protože se o ní říká, že peče děti; pověst rozhlásil Vypravěč a vyvrátí ji dokreslená kuchařská čepice.
- 2026-12-30: Druhý svět přestavěn na jedno téma, Ztracené hlasy a ukolébavku (uživatel: „vem poučení z prvního a aplikuj na druhý, vyber ústřední téma a okolo toho postav svět“). Každá stránka má důvod na začátku a vlastní závěr, zmizely talíře na tyčkách a pohyblivý leknín.
- 2026-12-30: I světy 3 až 5 mají jedno téma (uživatel: „vydej a rovnou pokračuj další světy“): tma pod horou, teplo pro zmrzlého krále, kniha, kterou píšou děti. Každá stránka má na konci vlastní událost. Zrušené pohyby, které vyžadovaly přesné skákání: želé, talíře na tyčkách, dlouhé skoky ze skluzu, otáčecí listy, neviditelná vyškrabávaná cesta.
- 2026-12-31: Když ve skupině hraje s někým starším i hráč na stupni Nejmenší, vede obraz starší (přání uživatele). Malé dítě obraz neposouvá, a jakmile z něj zmizí, přenese ho bublina ke staršímu. Úkoly pro dva v takové hře nejsou: dveře s deskami, těžká kamenná bedna ani míchání barev plácnutím; vlak a výuka čekají jen na starší. Pravidlo je v `Game.s_malym()` a `Game.spoluprace()`, hlídá ho `--obrazovka=dite`. Jinak platí, že spolupráce ve více hráčích je nutná.
- 2027-01-01: Nová verze se stáhne a spustí hned při startu, stejně jako ve hře Gravedigger (přání uživatele). Ukazatel stahování, možnost „Hrát hned“, převzetí na titulu, nikdy uprostřed hry (`scripts/nova_verze.gd`, `balicek/spustit.sh`).
- 2027-01-01: Úkol na štítku se ukáže, až když k němu vede cesta (podnět uživatele: písmeno A k vlkovi přišlo moc brzy). Kalamář je hotový až na druhém břehu, na vor upozorní vlastní krok. Prohraná škatulata začínají znovu se všemi myškami. Scéna, kterou děti viděly, se po výměně hráčů nepřehrává znovu.
- 2027-01-01: Společnou kamerou se pravou páčkou rozhlíží jen hlavní hráč (první starší), ostatní jí neuhnou (podnět uživatele). Hlídá `--obrazovka=dite`.
- 2027-01-02: Úkoly se neohlašují předem a nejdou hned za sebou (podnět uživatele). Štítek se ukáže na 9 m (boss na 15 m), po splněném úkolu a mezi radami je 2,5 s klid (`Level.ODDECH`, `volno_na_radu()`). Hned smí jen odpověď na to, co hráč právě udělal, a rada u věci, u které už stojí. Měří se průchodem automatu se scénami.
