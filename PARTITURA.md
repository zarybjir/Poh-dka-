# Partitura: jak má každá úroveň hrát

Svět je kniha, kterou někdo právě píše. Tři pravidla, ze kterých roste všechno ostatní:

1. **Písmeno mění věc.** Kdo vymění písmeno ve slově, změní svět (KOST → MOST).
2. **Vypravěč určuje, co se stane.** První tři světy mluví pravdu. Od Rampoucha lže a hráč se učí dělat opak.
3. **Co visí na nitce, to neposlouchá samo sebe.** Nitky jde přestřihnout.

Obtížnost nemění jen čísla: Pohádka = jedna myšlenka, jedna možnost, hrozba čeká na hráče. Dobrodružství = přibude klamná možnost. Hrdina = dvě myšlenky najednou a hrozba nečeká.

| Úroveň | Vlastní nápad | Napínavá pasáž | Příběh | Světlo |
|---|---|---|---|---|
| 1-1 Na kraji lesa | KOST → MOST | přestřižené nitky, ruka z nebe | děti jsou loutky, Kaňkal stříhá | ráno |
| 1-2 Muchomůrková stezka | rozcestí se třemi cestami, z nichž každá dokreslí kus mostu; vypravěčova věta se přepíše a most zmizí; ROSA → KOSA | **Ruka hledá**: stín obří ruky přejíždí stezku, schovat se jde jen pod klobouk muchomůrky | Kaňkal vypadá jako zloděj | odpoledne |
| 1-3 Perníková chaloupka | tvary, vybarvené dlaždice | Velká kaňka na nitkách | ježibaba chce varovat a zkamení na nitkách | podvečer |
| 2-1 Leknínová tůň | mlýnské kolo jako výtah | déšť žab, lekníny se pod dopady potápějí | vypravěč píše nesmysly, protože spěchá | ráno |
| 2-2 Mlýnský náhon | cesta nakreslená přes vodu; VLK → VLAK, kterému děti nakreslí kola | **Jízda vlakem**, za ním guma maže koleje, větve a klády | poprvé je vidět, že stránku někdo maže | odpoledne |
| 2-3 Vodníkův dvůr | odražené bubliny stříhají nitky | vodník usne uprostřed věty | záchrana prvního kamaráda | podvečer |
| 3-1 Dračí brána | HORA → NORA | **Balvan** v úzké chodbě, výklenky | hora se brání | tma |
| 3-2 Krystalový sál | paprsky, světlo jako klíč; **barevné světlo**: paprsek si z obarveného zrcadla odnese barvu | **Láva stoupá**: výstup po schodech před stoupající lávou | Kaňkal beze slova rozsvítí celý sál motýly | krystaly |
| 3-3 Škvárkovo hnízdo | DRAK → RAK | souboj, kde se zlo zmenší na raka | drak se bál, že bude zapomenut | láva |
| 4-1 Zasněžená pláň | LED → MED | **Lavina** | medvěd | ráno |
| 4-2 Klouzavý labyrint | **Obrys**: hráč se nechá obkreslit a obrys drží desku; **RYBA → VELRYBA** převeze děti přes moře | vypravěč přepíše slunce na vánici | Vypravěč poprvé otevřeně zuří a prozradí, že se bojí tmy; velrybu, kterou „vůbec nikdo neviděl“, si děti vrátí do příběhu | vánice |
| 4-3 Palác krále Rampoucha | nitky drží i lustry, ustřižený lustr spadne | souboj | **zvrat**: král prozradí, kdo drží nitky, záchrana druhého kamaráda | podvečer |
| 5-1 Zakletá knihovna | **Vypravěč lže**: dveře, které doporučí, jsou past; HAD → HRAD | **Cukr, káva, limonáda**: Vypravěč odříkává se zavřenýma očima, pak se nikdo nesmí hnout | hráč poprvé neposlechne | okna |
| 5-2 Věž s hodinami | **Den a noc**: ručička přepíná, na hvězdy se dá šlapat jen v noci; NIC → NOC | věž se pod hráčem maže | **zvrat**: na první stránce jsou podpisy dětí, knihu nakreslily ony | den a noc |
| 5-3 Inkoustový trůn | KONEC → NEKONEC | písmena jako obři, ruce loutkaře | Vypravěč je slovo KONEC | tma, pak úsvit |

## Každý svět se hýbe jinak
Hmota světa určuje i to, jak se v něm dítě pohybuje. Pohyb se nikde nevysvětluje předem: první úsek je bezpečný a má jen jednu novinku, druhý ji zopakuje těžší nebo spojí s něčím dalším. Kód je v `game/scripts/pohyb/`, úseky ve `game/scripts/useky.gd`.

| Svět | Hmota | Co je jinak | Na začátku úrovně | Na konci úrovně | Před bossem |
|---|---|---|---|---|---|
| 1 dort | želé | odráží; druhý a třetí odraz bez dotyku země je vyšší (2,2 / 3 / 4 m) | 1-2 schody z želé | 1-1 tři lekce, 1-2 řetěz po želé, které po odrazu roztaje | 1-3 studna |
| 2 porcelán | talíře na tyčkách | praskají pod nohama: přeběhnout; tenké unesou jen dřep | 2-1 přeběh, 2-2 pole s volbou cesty | 2-1 klikatá, 2-2 dvě cesty (tiše, nebo skokem) | 2-3 talíře nahoru |
| 3 škrabací obrázek | černá vrstva | cestu přes tmu je třeba vyškrábat štětcem, po chvíli zčerná | 3-1 čárkovaný obrys napovídá, 3-2 vzhůru | 3-1 bez obrysu, vedou jen kapky, 3-2 mezi dílky se skáče | 3-3 spěch |
| 4 peřiny | hladká látka | na ledu a hladké peřině rozběh a dřep = skluz po břiše, zahání kaňky, mimo ni skluz hned dobrzdí; skok ze skluzu doletí 4 až 5 m | 4-1 první skluz, 4-2 tunelem | 4-1 tři skoky po sobě, 4-2 let dolů | 4-3 kuželky |
| 5 knihy | listy | každý skok otočí listy, sudé a liché se střídají; po stejných se přechází | 5-1 střídání, 5-2 schody | 5-1 dvojice, 5-2 vír | 5-3 před trůnem |

- Ve více hráčích by si děti otáčely listy navzájem pod nohama. Proto se tam otáčejí samy po 3,2 s, předem zašustí a zavírají se se zpožděním 1 s.
- Podle stupně dítěte se mění, jak dlouho talíř vydrží (1,5 / 1,05 / 0,8 s) a cesta svítí (14 / 9 / 6,5 s) a jak široké jsou mezery. Nejmenším se odraz i skok ze skluzu navádí sám.
- Před každým úsekem je kontrolní bod.

## Kde se dokresluje
Každá postava přišla o věc, kterou jí kdysi někdo z dětí nakreslil. Nitky jí dorostou, dokud ji nemá zpátky.

Výkres (`Predloha`) leží přímo na cestě před postavou, nejde ho minout. Děti ho nesou s sebou (malá kresba pod štětcem) a postavě ho dají samy: vyletí a ukáže, co na obrázku chybí.

| Úroveň | Kdo | Co chybí | Nápověda |
|---|---|---|---|
| 1-1 | zajíc | kapsa na mrkev | dětská kresba u cesty |
| 1-2 | sova | brýle | kresba, sova nevidí na hádanku |
| 1-3 | ježibaba | kuchařská čepice | chce péct, ne strašit |
| 2-2 | vlak | kola | kresba u přístavu; bez kol sedí na kolejích |
| 3-1 | permoník | plamen v lucerně | kresba objevená světlem na skále |
| 4-1 | sněhulák | šála | klepe se, i když led roztál |
| 4-3 | král Rampouch | srdce | uprostřed souboje, hned po prvním dějství |
| 5-3 | děti samy | cokoli | prázdná stránka na konci, kresba zůstane v knize |

## Vedlejší postavy jdou s dětmi
Kdo se zbaví nitek, nezůstane stát (`scripts/pruvodce.gd`, parametr `jde` u `Npc`). Přidá se k dětem a vydrží s nimi i do další úrovně (`ODKUD`). Vždy jde jen jedna postava, nová vystřídá starou.
- Drží se stopy hráče po pevné zemi, takže nikam nespadne a nepřekáží. Při jízdě a útěku se schová, při souboji fandí zdálky.
- Pomáhá třemi způsoby: hodí po kaňce, co má po ruce (mrkev, jablko, sníh…), a ta se chvíli motá; při posledním srdci hodí srdíčko; ukáže „!“ na schovanou stránku nebo slabiku.
- Než děti přijdou, postavy bez nitek přecházejí kolem svého místa a na příchozí zamávají. Zavřené a zavěšené postavy stojí.
- V 5-3 přijdou všechny vysvobozené postavy na pomoc.

## Zlaté slabiky a dětský pokoj
V každé úrovni jsou tři zlaté slabiky a složí jedno slovo (`scripts/zlata.gd`). Slovo nad hlavou ožije, věc se nakreslí a chvíli něco dělá. Slova jsou stopy k tomu, kdo knihu nakreslil: všechna patří do dětského pokoje. Ten se v albu (tlačítko Slova) postupně zaplňuje a celý se ukáže u závěrečného „Dobrou noc“.

| Úroveň | Slovo | Co udělá | Úroveň | Slovo | Co udělá |
|---|---|---|---|---|---|
| 1-1 | PEŘINA | skáče se po ní | 3-3 | KAMARÁD | přiběhnou postavy, kterým děti pomohly |
| 1-2 | MEDVÍDEK | jde kus cesty s dětmi | 4-1 | KAKAO | zahřeje, srdíčka |
| 1-3 | PASTELKA | sama maluje | 4-2 | POLŠTÁŘE | zaženou kaňky |
| 2-1 | BATERKA | posvítí na schovanou stránku | 4-3 | LAMPIČKA | svítí; mluví o ní Vypravěč sám |
| 2-2 | MAŠINKA | krouží kolem dětí | 5-1 | POHÁDKA | tři kresby ze začátku knihy |
| 2-3 | LODIČKA | krouží kolem dětí | 5-2 | PODPISY | A, K a L |
| 3-1 | SVĚTÝLKO | svítí ve tmě | 5-3 | ZAČÁTEK | protějšek slova KONEC |
| 3-2 | MOTÝLEK | vyletí hejno motýlů | | | |

## Každý úkol jednou
Tentýž druh úkolu se vrací, jen když v něm přibyl nový nápad.
- Zvonky: 1-2 (naučit se), 2-3 (žabí ukolébavka), 5-3 (tatáž ukolébavka jako pečeť, tentokrát ji děti znají). Ve 4-2 už nejsou, dál pustí ježek, kterému se vrátí barva jablek.
- Páky podle obrázků: nikde. Ve 2-3 se místo nich házejí žabky.
- Zrcadla: 3-2, první sál (natočit paprsek) a třetí (barevné světlo). Druhý sál jsou prasátka.
- Ledová bedna na desku: jen první místnost 4-2; kamenná jen u obrysů tamtéž a pod horu ve 3-1.
- Tvary a kvízy s výběrem ze tří obrázků: nikde. Místo nich jsou hry ze dvorka (níže).
- Bedna do vody: jen 1-2. Ve 2-2 se přes vodu kreslí.
- Obří ruka: jen 1-2. V 5-1 se místo ní hraje Cukr, káva, limonáda.

## Hry ze dvorka
Vypravěč je z knihy vyškrtl, protože „do pohádky nepatří“. Postavy je hrají dál a děti je s nimi vracejí. Hraje se celým tělem: běháním, skokem, dřepem, štětcem, nikdy výběrem z nabídky. Základ je `scripts/hry/hricka.gd`.

| Úroveň | Hra | S kým | Co dítě dělá | Nahradila |
|---|---|---|---|---|
| 1-2 | Zamotaná klubka | sova | jde po nitce, kterou sova drží, a ta se mu pod nohama vybarvuje; klubko nakonec cukne a zmizí k nebi (předzvěst nitek) | kvíz |
| 1-3 | Slepá bába | Perníček | skáče a mává, Perníček se zavázanýma očima jde za zvukem; dovést ho domů kolem kaluží polevy | tvary na podstavcích |
| 2-1 | Kutálení obruče | – | největší kolo mlýna neunese nikdo, žene se před sebou štětcem i tělem ze schodů až na hřídel | nošení kola |
| 2-2 | Škatulata, hejbejte se | mlýnské myšky | běhá za hudby, po ztichnutí si stoupne na volné kolo | řadu tvarů |
| 2-3 | Házení žabek | – | kamínek skáče po vodě a dítě ho v rytmu odráží, až cinkne o zvon a zvedne most | tři páky podle obrázků |
| 2-3 | Samá voda, přihořívá, hoří | žába | hledá schovanou tečku, kruh pod nohama mění barvu | kvíz |
| 3-1 | Na opičky | vlastní stín | opakuje po stínu skok, dřep a mávnutí | dvě bedny na desky |
| 3-2 | Házení prasátek | motýli | zrcátkem vrhá světelné prasátko, motýli za ním letí přes lávu ke krystalu | druhá místnost se zrcadly a bednou |
| 3-3 | Kámen, nůžky, papír | permoník | vybere věc rukou, stín na plachtě prozradí, co má soupeř | kvíz |
| 4-2 | Kreslení bruslemi | – | projede na ledě tečky, vyryje obrázek a ten ožije; ve dvou se čára kreslí z obou konců | druhá místnost s ledovou bednou |
| 4-3 | Koulovačka | sněhuláci a princezna | nabírá sníh a hází po těch, kdo vykukují; pravá koruna hřeje | výběr koruny ze tří |
| 5-1 | Honěná s písmenky | písmena | písmena dostanou nohy a utíkají; chycené skočí na podstavec, od střední obtížnosti popořadě | nošení písmen |
| 5-1 | Čáp ztratil čepičku | sova | dotkne se zavolané barvy včas, chybějící si namíchá | kvíz a druhé barevné dveře |
| 5-2 | Houpačky a zvon | – | zazvoní a čas se zastaví, jen je třeba počkat, až budou houpačky v řadě | zrcadla |
| 5-2 | Kukačkové hodiny | kukačka | spočítá zakukání a dotlačí obří ručičku | ozubená kola |
| 5-3 | Loutkové divadlo | loutka | vede loutku vlastní chůzí a skoky | pečeť s dlaždicemi |

- Prohra nic nebere, kolo se jen zopakuje. Nejmenšímu se ve škatulatech kolo nepočítá a sněhuláci na něj neházejí.
- Lustr s tajnou stránkou ve 4-3 sjede, až když princezna dostane korunu, aby při koulovačce nepřekážel (`kdyz` u `Lustr`).
- Ve více hráčích hrají všichni, kdo jsou v místnosti. Na opičky předvádí ten, kdo stojí ve světle.

## Rady
Jiskra na sebe čeká: další rada zazní, až domluví předchozí (`Level.ticho()`). Větu, která navazuje na událost, pouští `jiskra_pak()`.

## Zvraty

1. Kaňkal není zloděj: na začátku přestřihne nitky a celou dobu pomáhá (1-1, 3-2, 5-2).
2. Vypravěč, který radil, drží nitky a začne lhát (4-3, 5-1).
3. Knihu nakreslily Anička, Kubík a Lucinka. Na první stránce najdou vlastní podpisy a pochopí, proč v ní umějí všechno dokreslit (5-2). Do té doby postavy mluví jen o „zvědavé holce“, „klukovi, který se bál tmy“ a „vzteklé holčičce“; stopy jsou i ve zlatých slovech.
4. Vypravěč pověsí na nitky i hrdinu: postava jde sama, ovladač jen škube. Přestřihne je Kaňkal (5-3). Vypravěč za to chytí jeho a souboj je Kaňkalovo vysvobozování.
5. Vypravěč je slovo KONEC (5-3). Nebyl zlý, bál se tmy, do které se kniha zavře (náznaky ve 4-2, 4-3 u lampičky a v 5-2).
6. Jiskra není víla, je začátek. Konec se bál, protože začátek neznal (náznak v 5-1, odhalení po 5-3). Dostane od ní práci: každý večer říct „pokračování příště“.

Povahy: Anička je zvědavá a kouká, kdo za čím stojí. Kubík se bojí tmy a nakonec do ní pro písmeno dojde sám. Lucinka se vzteká a kouše. Poznat jsou z vět při únosu, po záchraně i u podpisů.

## Jak se rozvíjí barvy
1. Svět 1: jedna barva, jeden účinek (červená pruží).
2. Svět 2: dvě barvy na paletě, míchání u postavy (modrá + žlutá = zelená), barva i na bednu.
3. Svět 3: světlo odhalí, co obarvit. Fialová a oranžová.
4. Svět 4: Vypravěč věci přemaloval, barva se z nich bere. 4-1: z fialového gejzíru červená na oheň. 4-3: čtyři věci a žádný kalíšek, barvy se mezi nimi přelévají a vyjdou přesně (`u43.gd`, pole T).
5. Svět 5: 5-2 dvě patra, kde se z jedné věci bere a do druhé přidává. Různé barvy dají i jiné cesty nahoru, to je v pořádku.

Vysvětlení barev a kreslení cesty:
- Po prvním namíchání Jiskra řekne, co barva umí (`umi_g`, `umi_o`, `umi_p`). Pod ikonou věci, která chce smíchanou barvu, je recept: jablko + kapka = obláček. Na Hrdinovi recept není.
- Nový způsob kreslení podlahy se nejdřív předvede (parametr `ukaz`): v 1-1 a 2-2 si Jiskra namočí v kalamáři a proletí trasu, ve 3-1 odškrábne první kus cesty. Pevný je až inkoust od dítěte.
- Inkoust je modročerný, aby se nepletl s fialovou. Ikona fialového obláčku patří jen k věcem, které fialovou opravdu chtějí.

Místnost s pijákem musí mít v přemalovaných věcech přesně tolik barev, kolik jich řešení potřebuje. Zahnané kaňky v ní barvu neupustí.

## Souboje s bossy
Každý souboj má tři dějství (`Boss.faze()`), v Pohádce změní pravidla každý zásah. Nové dějství ohlásí Jiskra.

| Boss | 1. dějství | 2. dějství | 3. dějství |
|---|---|---|---|
| Velká kaňka | skáče za hrdinou, po třech skocích se unaví | rozdělí se na tři, pravá je jen ta na nitkách | vyskočí do nebe a její stín hrdinu honí |
| Brčál | hází bubliny, štětec je vrátí | bublinu odpálí zpátky, hraje se tenis | vrací dvakrát a ze země tryská voda |
| Škvárek | ze stropu padají krystaly, ty se po něm hází | rozžhaví pruhy země, jeden nehoří | zhasne světlo a dupe dvakrát |
| Rampouch | rozjede se a narazí do zdi, pak platí oranžová | od zdi se jednou odrazí | celý zamrzne a zima (modrá) se z něj musí vzít |
| Kaňkal | visí na nitkách a Vypravěč s ním hýbe; bublina v barvě, kterou je třeba namíchat, každý zásah přestřihne nitku | rychlejší střídání | drží ho poslední nitka, sedne si a inkoust hází Vypravěč sám |

Prohlédnutí jednoho dějství: `--uroven=u33 --boss --volej=begin --faze=1`. S `--bot=u33 --jen_boss --faze=1` bot jen bojuje, úroveň nedokončí a hlásí CHYBA.

## Závěry kapitol
Po bossovi 1. až 4. světa se otevře závěrečná stránka (`Kniha.kapitola`): obrázek světa se vybarví, přibudou tři dokončené stránky a vypravěč otiskne slovo KONEC. Pokaždé ho říká radši (věty `kap_1` až `kap_4`), protože sám tím slovem je. Po čtvrté kapitole mu ho Kaňkal škrtne a připíše „pokračování příště“. Pátý svět má vlastní závěr NEKONEC.

## Tajemství a bonusy

**Druhá slova.** Klamná písmena nejsou chyba, jsou to tajemství. Místo „špatně“ se stane něco veselého, slovo se pak vrátí a hádanka jde dořešit. Každý překlep jde zkoušet pořád dokola, kapky dá jen poprvé. Nalezená slova ukazuje album (tlačítko Slova). Seznam je v `Taj.SLOVA`.

| Slovo | Řešení | Tajné slovo | Co se stane |
|---|---|---|---|
| KOST | MOST | HOST | přijde host s motýlkem, ukloní se a nechá dárek |
| ROSA | KOSA | BOSA | hrdinovi na chvíli zmizí boty a skáče výš |
| HORA | NORA | KORA | z hory se svlékne kůra a pod ní je truhla |
| LED | MED | LEV | ledový lev zařve a rozhází kapky |
| HAD | HRAD | HLAD | had dostane hlad a vyplivne, co snědl |
| NIC | NOC | NIT | z nebe spadne nit a na ní dárek |
| VLK | VLAK | VLEK | vlk hrdinu kousek poveze |
| KOST | MOST | TOST | topinka vyskočí jako z topinkovače |
| ROSA | KOSA | VOSA | vosa hráče obletí |
| HORA | NORA | ZORA | nebe zrůžoví a rozlije se barva |
| LED | MED | LET | všichni se vznesou a obletí kolečko |
| HAD | HRAD | SAD | vyrostou jabloně a spadnou jablka |
| RYBA | VELRYBA (zlatý kus VEL) | RÝMA | Vypravěč kýchne a otřese stránkou |

**Hravá slova.** Nic neřeší, jen leží u cesty a každé písmeno s nimi udělá něco jiného.

| Úroveň | Slovo | Co z něj jde vyrobit |
|---|---|---|
| 2-1 | LOUKA | MOUKA (všichni jsou bílí), LOUTKA (tančí bez nitek) |
| 2-3 | VODA | SODA (bublinky nadnášejí), MÓDA (každý má jiný klobouk) |
| 3-2 | LÁVA | KÁVA (dvacet sekund rychlejší běh), HLAVA (velké hlavy), SLÁVA (ohňostroj) |
| 4-3 | KRÁL | KRAB (s korunou a bokem) |
| 5-3 | KONEC | KONEV (zalije kytky a Vypravěč se málem prozradí) |

**Vytržené stránky.** V každé úrovni jedna, schovaná: za vodopádem, pod kloboukem, za tajným slovem, na místě, kam se dostanou jen dva spolu (sám hráč k němu má delší cestu). Celkem 15.

**Album v knize** skládá nalezené stránky do pohádky o kaňce (věty `ka_uXY`). Patnáct stránek otevře Tři tečky (tajná úroveň, příběh Kaňkala po konci). Na nejlehčí obtížnosti prozradí stránky Jiskra cinknutím.

**Krámek** (`Game.KRAMEK`, `kniha.gd`) prodává za kapky, stránky v něm nic neodemykají. Co si děti odemkly dřív, zůstalo jim.

| Druh | Věc | Kapky |
|---|---|---|
| Zvířátka (`mazlik.gd`, chodí s dětmi a sbírají kapky) | motýlek, kotě, štěně, kachně, dráček | 60, 90, 120, 150, 260 |
| Stopy za štětcem | hvězdičky, lístečky, vločky, duha | 50, 70, 90, 120 |
| Bonusy | velké hlavy, skákací boty, velká honička, hrát za Kaňkala | 200, 300, 350, 500 |

## Průzkum (1-2, první pokus, ve hře ho nahradil les)
Paseka uprostřed, tři cesty v libovolném pořadí: hudební houby (vlevo nahoru), voda se sovou (vpravo dolů), slovo ROSA (rovně). Každá dokreslí třetinu mostu a vrátí děti zkratkou. Jiskra ukazuje nejdřív cestu, na které děti zrovna jsou (`kroky()` v `u12.gd`).

| Tajné místo | Jak se tam dostat |
|---|---|
| Římsa se slabikou u hudebních hub | na obarvenou kaňku (červená, modrá), nebo jinou oklikou |
| Skrýš | dveře nakreslené na skále vybarvit čímkoli (`kresba_dvere.gd`) |
| Truhla za tmou nad pasekou | žlutá kaňka ukáže skryté kameny |
| Zahrada | naplnit studánku kapkami, otevře se můstek |
| Věž, ostrov, ostrov v mracích | poupě v zahradě (`poupe.gd`): červená vyhodí, žlutá je most, fialová odveze; modrá a zelená vedou na nižší římsy, u ohýnku se ukáže kresba |

Stopy mezi úrovněmi (`stopa.gd`): obrázek ve skrýši ukazuje zelené poupě u žabky (2-1), kresba u ohýnku žluté poupě u myšáka (2-2).
Tajná místa se zapisují funkcí `tajne(název, x, z, r)`, ukládají se a na mapě mají hvězdu.

## Zrušená oslava (u10, celý první svět)
Ježibaba má narozeniny, Vypravěč oslavu škrtl. Za každé místo napsal KONEC a tím ho zastavil: na velké věci visí cedule na nitkách. Po splnění úkolu nitky prasknou, cedule spadne a věc se rozjede napořád. Uprostřed je prostřený stůl, od něj vedou cesty na všechny strany. Pořadí určují děti, Jiskra napoví nejbližší věc.

| Svíčka | Místo (zem) | Co stojí a co se rozhýbe | Úkol |
|---|---|---|---|
| oranžová | louka na západě (pouťové pruhy) | kolotoč, dá se na něm jet | přitlačit bednu ke skále pro mrkev, zajíc |
| fialová | jezírko na jihu (citrony) | fontána s limonádou | kobliha na vodě vybarvená fialovou, nebo žába |
| žlutá | háj na východě (klávesy a drážky) | gramofon, točící se deska | melodie |
| hnědá | městečko na jihovýchodě (perník) | vláček dokola, dá se na něm jet | slepá bába s Perníčkem |
| modrá | výšina (nebe s mráčky) | balónky | hádanka sovy |
| růžová | skála u sovy | vzducholoď obletí celý svět | modrý vodní sloupec, nebo ji sova přinese |
| červená | severozápad (cihly) | pec s komínem | KOST → MOST |
| zelená | jihozápad (balicí papír) | hora dárků | dárek přes cestu rozbalí oranžová |

- Palouk na začátku: roztržená pozvánka, po složení slova vyletí papíroví ptáci a krouží nad světem. Paseka: konvice a stůl, u kterého přibývají vysvobození hosté.
- Svíčky patří do stojanu na severu, brána k ježibabě se otevře po 4 (Pohádka) nebo 5. Zbylé jdou dohledat i potom. Po všech osmi začíná další návštěva znovu. V kódu a v uložené hře se svíčky dál jmenují `pastelky`.
- Dort (sever): tři patra, na prvním se setmí, výstup po skocích a zelených schodech, nahoře Velká kaňka. Po vysvobození ježibaby děti zapálí svíčky mávnutím (`svicka_na_dort.gd`), hosté se seběhnou, ohňostroj (`ohnostroj.gd`).
- Země a stěny míst: `shaders/oslava.gdshaderinc`, seznam `ZONY` v `u10.gd` (střed, poloměr, druh). Porost míst: `POROST`. Věci: `scripts/oslava/atrakce.gd`, modely `tools/modely/oslava.py`. Věc se rozjede příznakem `pa_<barva>`.
- Slabiky všech tří slov prvního světa jsou tady. Místa pro myšáka, permoníka a žábu otevřou až postavy z dalších světů: důvod se vrátit.
- Zkoušky: `--volej=zk_finale`, `--volej=zk_let` (vzducholoď), `--volej=zk_ohen` (ohňostroj), `--vse=1` (vše vybarvené), `--plynule=1` (kreslí i mezi snímky, jinak nejsou vidět částice).

## Výuka v prvním světě: otevírání oblastí
Samostatná stránka s výukou není. Svět se otevírá po oblastech, každá jiným způsobem, a k otevření je vždy potřeba věc, která se právě učí nebo kterou dítě získalo pomocí někomu.

| Kam | Co brání | Co otevře | Co se tím učí |
|---|---|---|---|
| palouk → paseka | trní | slovo ROSA + K = KOSA, kosa trní poseká | chůze, zvednout a donést, skok přes potůček |
| paseka → louka | vysoký sráz | nakreslená houba, vybarvená červenou | kaňka, namočit štětec, vybarvit, skok na houbu |
| skála na louce | výška | bedna přitlačená ke skále | tlačení, výskok z bedny |
| paseka → háj | zamčená branka | klíč, který dá osvobozený zajíc | pomoc postavě má odměnu |
| háj → výšina | sráz | nakreslené schody, zelená z modré a žluté | podržený skok, nápověda, paleta, ve více hráčích plácnutí |
| háj → Perníčkova louka | nízký kmen | podlezení | dřep |
| Perníčkova louka → paseka | závora zevnitř | dojít k ní z druhé strany | zkratka |
| paseka → jezírko | plot | zajíc plot podhrabe | poslat kamaráda tlačítkem |
| palouk → hora dárků | dárek přes cestu | oranžová barva ho rozbalí | přenést barvu k věci |

- Most ke svíčce za slovem KOST a cesta ke stojanu jsou otevřené od paseky.
- `Game.save.les`: otevřené oblasti a hotové lekce. Příště brány nestojí, houba a schody jsou vybarvené. Kdo hrál před výukou, má otevřeno všude. Kniha má Oslava od začátku.
- `veci/lekce.gd`: běží vždy jen jedna lekce, a to ta, v jejímž kruhu někdo stojí. Skončí skutečně provedenou věcí, ne časem. Věta se opakuje po 15 s, nejvýš čtyřikrát; nápověda ji zopakuje kdykoli. Během lekce mlčí ostatní rady (`napoveda.gd`).
- `predvadec.gd`: bílá nakreslená postavička předvádí pohyb dokola a nad hlavou má právě mačkané tlačítko.
- `navod.gd`: sedm karet Jak se hraje (přestávka, kniha), vybranou kartu přečte Jiskra. Obrázky `ui/obrazky/nav_*.jpg` jsou snímky ze hry (`--volej=zk_nav --vse=1 --plynule=1`, výřez středu).
- Zkoušky: `--bot=u10`, `--obrazovka=skola` (nová hra, uložené brány, les od začátku), snímky `--volej=zk_lekce --lekce=drep`, `--volej=zk_kosa`.
