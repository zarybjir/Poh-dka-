# Stav prací
Stav: vydaná verze 202701020826 má přestavěných všech pět světů a hlas u všech 558 vět.

Poslední změna: první svět je znovu po stránkách 1-1 až 1-3 jako **cesta na oslavu** (viz PARTITURA a SPEC). V celé hře přibyl štítek úkolu, stopy po zemi, obrázky nad bránami a obyvatelé; průsvitné je jen to, co stojí před postavou. Potom kontrola prvního světa a štítků celé hry (asi 60 nálezů: obcházení bran, hosté ve vzduchu, neplatné rady, nesmyslné štítky), nálezy jsou opravené. Čeká na namluvení: dávky 80 až 82 v `gemini.py`, do té doby jen titulky.

## Proměna vzhledu (rozhodnutí)
Vlněné děti v papírovém světě, kde je inkoust živel. Děti = plst, příze, pletenina, šála podle barvy hráče. Kaňky = mokrý lesklý inkoust.
- [x] Postavy: `shaders/vlna.gdshader`, `lesk.gdshader`, `scripts/sala.gd`, `tools/modely/mekke*.py`
- [x] Živý inkoust: svět se před hráčem dokresluje (prázdná stránka → linka → barva), Vypravěč ho odkresluje (přání uživatele)
- [x] Papírová krajina: vrstvené stěny, světlo, rovinné odrazy oblohy
- [x] Každá úroveň má jednu dominantu a vyhlídku (kamera klesne a ukáže obzor)
- [x] Zkoušky, obrázky a ikony, dokumentace
- [x] Automatické aktualizace: `balicek/spustit.sh`, `balicek/aktualizace.sh`, `scripts/aktualizace.gd`; při chybné verzi se vrátí předchozí
- [x] Hlasy: délka samohlásek, pauzy, tempo a melodie konců vět podle měření (`tools/zvuk/prednes.py`, `vyslovnost.py`); poslech je na uživateli, slabé věty vylepší `hlasy.py --slabe 60`

Hotovo: 15 úrovní s vlastním nápadem a napínavou pasáží, finále KONEC → NEKONEC, 22 slov z překlepů, 15 stránek, album, 6 bonusů, 2 bonusové úrovně (u61, u62), hra pro 1 až 3 hráče, postavy, světlo, ikony, obrázky, hlasy, hudba.

## Ověřeno
- Automatický hráč: 15 úrovní × 3 obtížnosti, u61 a u62, všechny úrovně i pro 2 nebo 3 hráče. Bot si doplňuje srdíčka, výsledek proto neříká nic o náročnosti pro děti. Po poslední kontrole znovu: u11 a u22, u52, u53 (i ve dvou a třech), u23, u42.
- Úseky s vlastním pohybem světa (13, z toho deset závěrů stránek, `scripts/useky.gd`): automat je hraje jako součást úrovní. Prošel všech 15 úrovní na obtížnosti Dobrodružství, většinu i na lehčí a těžší, všechny ve dvou nebo ve třech, a stupeň Nejmenší ve všech světech. Ve více hráčích automat v 5-2 předává barvu kamarádovi přímo, plácnutí samo nezkouší. V 4-3 na nejtěžší obtížnosti ho jednou ze tří pokusů zdržela kutálející se koule.
- Stupeň Nejmenší: bot, který jen drží směr a neskáče, projde všech 15 úrovní. Nošení na zádech: 1-1, 1-2, 1-3, 2-1, 2-3, 3-3, 4-1, 4-3 ve dvou, 4-3 i ve třech, s různými stupni.
- Vodítko (`scripts/vodic.gd`): `--bot=u12 --vod` vypíše pořadí kroků, které by Jiskra ukázala, `--vodic=1` ho ukáže hned (pro snímky). Pořadí kroků u nové věci k postupu patří do `KROKY`.
- Zlatá slova, překlepy, průvodci, velryba: `--volej=zk_zlata`, `--volej=zk_taj --taj=X`, `--pruvodce`, u42 `--volej=zk_vel`, `--obrazovka=slova [--vse]`. Výhled a písmena slov schovaná za terénem hlídá `--bot=uXY --zakryt`, místa pádů vypisuje automat (`res://pad`). Na Pohádce automat projde všech 15 úrovní bez pádu.
- Tajná místa: `--bot=u12 --tajna` (všech sedm na třech obtížnostech), `--bot=u21 --tajna`, `--bot=u22 --tajna`. Mapa: `--uroven=u12 --volej=zk_mapa`. Krámek a album: `--obrazovka=kramek`, `--obrazovka=album`. Poupě: `--volej=zk_poupata`. Víc hráčů: `--volej=zk_zatoulal`, `--volej=zk_pridan`.
- Windows (`balicek/zkouska-windows.ps1`, při každém pushi na Windows Serveru): automat v 1-1 a 1-2, snímek titulku a 1-2, zavření okna křížkem s uložením. Hra končí přes `Game.konec()`, protože úklid Godotu 4.7.1 na Windows padal. Při pádu zkouška vypíše místo z ladicího programu.
- Víc běhů téhož: `--seed=N`.
- Dokreslování: `--obrazovka=kresleni` projde čekání postavy, výběr, tah ovladačem i prstem, zavření a uložení vlastní kresby (u11, u12, u13, u31, u41, u43 a volná stránka). Automat v úrovních kreslení přeskakuje.
- Kamera: `--obrazovka=kamera [--mobil]` (ukázka brány, vyhlídka, rozhovor během nich, páčka mimo střed). Bot s `--ukazky` hraje i s ukázkami bran a vyhlídkami.
- Záchrana: `--obrazovka=zachrana` (věc puštěná do propasti, scéna uprostřed skoku, výběr po pauze, poškozený postup).
- Doba načítání: `--casy=u11 [--mobil]` vypíše jednotlivé kroky, `--otisk` součty sítě terénu.
- Ovladače: `--obrazovka=ovladace` (12 kontrol s vloženými stisky: přidání hráče, rozložení, výměna zařízení, nabídky).
- Aktualizace na místním serveru: přechod na novou verzi a návrat od verze, která se nespustí.
- Nabídky, výběr hráčů, příběh a pauza virtuálním ovladačem.
- Instalace skriptem z vydání a spuštění nainstalované hry (softwarové vykreslování).

- Android: dotyk vkládanými prsty (`--mobil --obrazovka=dotyk`, 18 kontrol), stejná zkouška v emulátoru Androidu 14 při každém pushi (`balicek/zkouska-android.sh`), a to přes OpenGL. Přes Vulkan hra v emulátoru naběhne, obraz ale emulátor nezobrazí ani u prázdného projektu. Mobilní podoba na počítači: `--rendering-method mobile -- --mobil`.

- První svět jako cesta na oslavu: automat na třech obtížnostech, ve dvou i ve třech. Ostatní úrovně po přidání štítku, stop a obyvatel: automat na všech třech obtížnostech, žádná chyba skriptu. Texty a obrázky úkolů: `--obrazovka=skola`. Vyhlídky všech úrovní na snímcích: postava je vždy vidět.

- Hlasy: zajíc měl tři různé hlasy a Perníček v 1-3 slovenský přízvuk (hlášeno 31. 12. 2026). Věty vznikaly po pár kusech a model pokaždé nasadil jinou polohu. Všechny vedlejší postavy, které hlas měnily, jsou od 1. 1. 2027 namluvené celé jednou dávkou: zajíc, sněhulák, ledový král, rak, Perníček (nový hlas Callirrhoe), ježibaba, medvěd, vodník, princezna, sova. Novou větu přidat do dávky postavy a namluvit ji znovu celou. Měří `tools/zvuk/prizvuk.py` a `tools/zvuk/jeden_hlas.py`; u krátkých zvolání a u říkanky o čápovi je měření přízvuku nejisté.
- Společná hra s malým dítětem (31. 12. 2026): všech 15 úrovní prošlo automatem s `--hraci=2 --veky=1,-1`, `--obrazovka=dite` hlídá kameru, bublinu a úkoly pro dva v obou pořadích hráčů.
- Obrázky do knihovny Steamu (31. 12. 2026): hra si je při titulku sama uloží do `userdata/*/config/grid` (`scripts/steam.gd`, obrázky `balicek/steam`, výroba `tools/steam_foto.gd` a `tools/steam.py`). Zkoušeno na napodobené složce Steamu, na Legionu je třeba potvrdit.
- Aktualizace při startu (1. 1. 2027): na místním serveru vyzkoušen přechod na novou verzi s ukazatelem, vadná verze (vrátí se předchozí) a start bez internetu. První přechod z verze 202701011536 proběhne ještě postaru, její spouštěč restart neumí.
- `tools/zkousky/brany.sh u12` zkusí obejít každou zavřenou bránu chůzí i skokem. 30. 12. 2026 našla, že se dalo projít kolem bran u závěrů kapitol (chodba 4 m, brána 3 m); opraveno, všech 15 úrovní bez průchodu. Ve 2-3 je truhla nově na ostrůvku, ke kterému vede jen žlutý most.
- Detektor glitchů `tools/zkousky/glitche.sh u12` (věci pod zemí a ve vzduchu, skoky a mizení postav v záběru) nad celými běhy všech 15 úrovní ve skutečné rychlosti: v prvním světě opraveno, jinde jen záměry (dveře zajíždějící do země, vlak, velryba).
- Kontrola logiky prvního světa: vodu ani mezery nejde přeskočit, brány obejít, hosté dojdou po zemi, úkol se sovou drží od hádanky po odpověď, tajná slova jdou složit i po proměně.

- Kontrola celé hry (1. 1. 2027): čtení kódu, automat (17 úrovní, obtížnosti, 1 až 3 hráči, dítě na stupni Nejmenší), snímky. Opraveno asi 50 chyb, hlavní přehrané ve staré i nové verzi. Automat při `--bot=u53 --hraci=3 --obtiznost=2 --seed=5` neprojde melodii: druhý hráč za ním chodí přes zvonek. Je to slabina automatu, ne hry.
- Přemluvené věty `svet_2`, `zaba_3` a `sova_ano2` (2. 1. 2027). Sova a žába se namluvily celé, ve hře jsou ale jen opravené věty: nová dávka sovy byla méně vyrovnaná a říkanka o čápovi má v `capicka.gd` pevné časy.

## Neověřeno
- Výuka: jestli dětem stačí předvedení a jestli věty nejsou moc časté.
- První svět s dětmi: jestli je baví a jestli jim štítek a stopy stačí. Na skutečném zařízení plynulost.
- Windows na skutečném počítači: plynulost, ovladač, zvuk, Vulkan (server má jen DirectX 12 bez grafické karty).
- Hry ze dvorka (šestnáct, `scripts/hry/`) s dětmi: tempo, srozumitelnost a zábavnost posoudí jen děti. Automat prochází 15 úrovní na třech obtížnostech, ve dvou, ve třech a v mobilní podobě.
- Telefon: uživatel hru spustil, první verze byla pomalá při spouštění a v nastavení. Po úpravě znovu nezkoušeno: plynulost, zahřívání, velikost tlačítek, zvuk. V přestávce je vidět počet snímků a rozlišení obrazu.
- Skutečné Legion Go S: plynulost, ovladač, zvuk, přidání do Steamu.
- Černý blikající most v 5-3 (fotka z Legionu): pravděpodobná příčina nalezena na žlutém mostě v 2-1. Prkna ležela přesně ve výšce břehu a překreslovala se s ním, teď vyčnívají o 5 cm. Na skutečné kartě je třeba to potvrdit.
- Poslech hlasů, efektů a hudby (posouzeno jen měřením).
- Hra s dětmi: obtížnost, srozumitelnost hádanek.
- Víc skutečných ovladačů najednou.

