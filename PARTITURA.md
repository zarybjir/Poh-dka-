# Partitura: jak má každá úroveň hrát

Svět je kniha, kterou někdo právě píše. Tři pravidla, ze kterých roste všechno ostatní:

1. **Písmeno mění věc.** Kdo vymění písmeno ve slově, změní svět (KOST → MOST).
2. **Vypravěč určuje, co se stane.** První tři světy mluví pravdu. Od Rampoucha lže a hráč se učí dělat opak.
3. **Co visí na nitce, to neposlouchá samo sebe.** Nitky jde přestřihnout.

Obtížnost nemění jen čísla: Pohádka = jedna myšlenka, jedna možnost, hrozba čeká na hráče. Dobrodružství = přibude klamná možnost. Hrdina = dvě myšlenky najednou a hrozba nečeká.

| Úroveň | Vlastní nápad | Napínavá pasáž | Příběh | Světlo |
|---|---|---|---|---|
| 1-1 Na kraji lesa | KOST → MOST | přestřižené nitky, ruka z nebe | děti jsou loutky, Kaňkal stříhá; pozvánka na ježibabiny narozeniny | ráno |
| 1-2 Muchomůrková stezka | písnička na oslavu; vypravěčova věta se přepíše a most zmizí; ROSA → KOSA | **Ruka hledá**: stín obří ruky přejíždí stezku, schovat se jde jen pod klobouk muchomůrky | Kaňkal vypadá jako zloděj | odpoledne |
| 1-3 Perníková chaloupka | slepá bába, vybarvené dlaždice, svíčky na dortu | Velká kaňka na nitkách | ježibaba chce varovat a zkamení na nitkách, děti jí vrátí oslavu, kterou Vypravěč nenapsal | podvečer, pak noc |
| 2-1 Tichá tůň | hlasy svítí a plavou po proudu; mlýnské kolo jako výtah | kaňky spolkly žabí hlasy a samy kvákají | Vypravěč všem upře hlas; ticho mu Kaňkal škrtne deštěm žab, jenže i ty jsou němé | ráno |
| 2-2 Mlýn, který neklape | cesta nakreslená přes vodu; VLK → VLAK, kterému děti nakreslí kola | **Jízda vlakem**, za ním guma maže koleje; **skořápky** s vodníkem o hlas mlýna | hlasy sbírá vodník do hrnečků, našel je ve vodě | odpoledne |
| 2-3 Vodníkův dvůr | odražené bubliny stříhají nitky a otevírají obří hrnečky s hlasy | noční **ukolébavka** na hrnečky, přidá se celý dvůr | vodník hlasy schovával, protože v tichu neumí usnout; usne uprostřed věty; záchrana prvního kamaráda | podvečer, pak noc |
| 3-1 Dračí brána | HORA → NORA; lucerna ukazuje schované kameny | **Balvan** v úzké chodbě; v úplné tmě najít permoníčky podle očí | Vypravěč zhasl pod horou všechna světla, v hloubce někdo řve (a ve skutečnosti naříká) | tma |
| 3-2 Krystalový sál | paprsky, světlo jako klíč; **barevné světlo**: paprsek si z obarveného zrcadla odnese barvu | **Láva stoupá**: výstup po schodech před stoupající lávou; **Zhasínač** na krystalech | Kaňkal beze slova rozsvítí celý sál motýly; křišťálový strom svítí na cestu k drakovi | krystaly |
| 3-3 Škvárkovo hnízdo | DRAK → RAK | souboj, kde se zlo zmenší na raka; pak se tma seškrábne ze skal a poletí **drak ze samého světla** | drak se bojí tmy a toho, že bude zapomenut | láva, pak duha |
| 4-1 Zasněžená pláň | LED → MED | **Lavina**, po ní vyhrabat zvířátka ze sněhu a zahřát je u ohně | všechno mrzne, protože král přišel o srdce; medvěd mu slíbí med | ráno |
| 4-2 Klouzavý labyrint | **Obrys**: hráč se nechá obkreslit a obrys drží desku; **RYBA → VELRYBA** převeze děti přes moře; **stavba sněhuláka**, který děti pustí do paláce | vypravěč přepíše slunce na vánici | Vypravěč poprvé otevřeně zuří a prozradí, že se bojí tmy; velrybu, kterou „vůbec nikdo neviděl“, si děti vrátí do příběhu | vánice |
| 4-3 Palác krále Rampoucha | nitky drží i lustry, ustřižený lustr spadne | souboj; pak **tání**: kamarádi donesou králi něco teplého a palác roztaje v louku | **zvrat**: král prozradí, kdo drží nitky, záchrana druhého kamaráda | podvečer, pak jaro |
| 5-1 Zakletá knihovna | **Vypravěč lže**: dveře, které doporučí, jsou past; HAD → HRAD | **Cukr, káva, limonáda**: Vypravěč odříkává se zavřenýma očima, pak se nikdo nesmí hnout; **Vzpomínka**: vygumované postavy z předchozích světů | hráč poprvé neposlechne | okna |
| 5-2 Věž s hodinami | **Den a noc**: ručička přepíná, na hvězdy se dá šlapat jen v noci; NIC → NOC | věž se pod hráčem maže; stránka končí a děti si **samy vyberou, kdo je odveze dál** | **zvrat**: na první stránce jsou podpisy dětí, knihu nakreslily ony | den a noc |
| 5-3 Inkoustový trůn | KONEC → NEKONEC | písmena jako obři, ruce loutkaře | Vypravěč je slovo KONEC | tma, pak úsvit |

## Každý svět se hýbe jinak
Hmota světa určuje i to, jak se v něm dítě pohybuje. Pohyb se nikde nevysvětluje předem: první úsek je bezpečný a má jen jednu novinku, druhý ji zopakuje těžší nebo spojí s něčím dalším. Kód je v `game/scripts/pohyb/`, úseky ve `game/scripts/useky.gd`.

| Svět | Hmota | Co je jinak | Na začátku úrovně | Na konci úrovně | Před bossem |
|---|---|---|---|---|---|
| 1 dort | koláčová cesta | obyčejný krok a skok, želé je zrušené (malé děti v pohledu shora netrefily dopad) | – | 1-1 souboj o dárky, 1-2 záchrana kapely | – |
| 2 porcelán | hlasy ve vodě | cestu ukazují svítící hlasy, které plavou po proudu; velké lekníny blízko u sebe, prasklé talíře na tyčkách jsou zrušené (přesné skákání je v pohledu shora pro malé děti těžké) | – | 2-1 žabí sbor, 2-2 skořápky | – |
| 3 škrabací obrázek | černá vrstva | cestu přes tmu je třeba vyškrábat štětcem, po chvíli zčerná; jen tam, kde se po ní chodí, nikde se neskáče | 3-1 čárkovaný obrys napovídá | 3-1 permoníčci ve tmě, 3-2 Zhasínač | – |
| 4 peřiny | hladká látka | na ledu a hladké peřině rozběh a dřep = skluz po břiše, zahání kaňky; dlouhé skoky ze skluzu jsou zrušené | 4-1 první skluz | 4-1 zvířátka u ohně, 4-2 sněhulák | 4-3 kuželky |
| 5 knihy | listy | žádný zvláštní pohyb, otáčecí listy jsou zrušené (malé děti nestíhaly) | – | 5-1 vzpomínka na postavy, 5-2 volba cesty | – |

- Podle stupně dítěte se mění, jak dlouho cesta svítí (14 / 9 / 6,5 s).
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
| 1-2 | Zamotaná klubka | sova | jde po nitce, kterou sova drží, a ta se mu pod nohama vybarvuje; klubko je odpověď na hádanku (nitka), nakonec cukne a zmizí k nebi (předzvěst nitek) | kvíz |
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

**Kapky** se utrácejí přímo na stránce. U cesty (před bossem) stojí vyschlá studánka (`studanka.gd`, místa v `KDE`), nad ní cena a srdíčko. Naplnění stojí 20, 30 nebo 40 kapek podle obtížnosti (v 1-1 12, 18, 24), všem dá srdíčko navíc a zůstane plná i příště. V 1-2 otevře i zahradu. Při nalévání nejde dítě zranit. Kapky nedávají kulisy, kaňka dá jednu. Na konci stránky je napsáno, na co kapky v krámku stačí nebo kolik jich chybí.

**Truhly** (`truhla.gd`): obsah vždycky viditelně vyletí, písmeno a klíč vystoupají z truhly, kapky vyskočí a doletí k dítěti. Komu chybí srdíčko, dostane ho k tomu.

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

## První svět: cesta na oslavu (1-1 až 1-3)
Ježibaba má narozeniny a zve celý les. Děti jdou jednou cestou za Kaňkalem a potkávají hosty, kteří jdou stejným směrem. U každé překážky některý uvízl, předvede, co nejde, řekne proč, a po vyřešení běží napřed. Na konci 1-3 jsou všichni na oslavě.

| Kde | Host | Co ukáže | Co se s tím udělá |
|---|---|---|---|
| 1-1 brána | malý perníček | skáče na desku, brána jen cukne, je moc lehký | bedna na desku |
| 1-1 skála | zajíc | mrkev mu padá, je to jeho dárek | přinést mrkev, přikreslit kapsu, klíč od brány |
| 1-1 rokle | perníčci s dárkem | není tu most, jen kost | KOST → MOST |
| 1-2 zeď | perníčci s dárkem | dárek je těžký, nahoru to nejde | vybarvit houbu červenou |
| 1-2 houby | malý perníček | houby zkoušejí písničku | melodie, potom hraje velký gramofon |
| 1-2 voda | perníčci s dárkem | ve vodě by se rozmočili | bedna do vody, přes plovoucí bednu přeskočit |
| 1-3 dlaždice | malý perníček | koberec pro hosty je zašedlý | vybarvit dlaždice |
| 1-3 brána | perníčci s dárkem | za branou něco dupe | ježibaba, Velká kaňka |

- Každá stránka má na konci vlastní událost, ne jen cestu ke knize (`Useky.K`):
  - 1-1 (`zlodejka`, `kanka_zlodejka.gd`): kaňka sebere hostům tři dárky a skáče s nimi po kruhu. Dotyk neublíží, na střední a těžké obtížnosti dopad pošle vlnu. Po 2 až 3 skocích se zadýchá, každý zásah vrátí jeden dárek hostům.
  - 1-2 (`kapela`, `kapela.gd`, `muzikant.gd`): Vypravěč pověsí bubeníka, trubače a houslistu na nitky. Každý odstřižený hned hraje svůj hlas a přiláká kaňky, celá kapela je rozežene a hosté tančí. V 1-3 hraje kapela u dortu. Dokud závěr nezačne, štítek ho neprozradí (`Ukoly.ted`).
- **Ježibaba:** Vypravěč jí vygumoval kuchařskou čepici a rozhlásil, že peče děti (`z12_1` v 1-2, `s13_2`). Bála se proto, že na oslavu nikdo nepřijde (`jezibaba_1`, `jezibaba_5`). Dokreslená čepice pověst vyvrátí (`jezibaba_6`, `jezibaba_3`) a přijdou všichni (`party_3`).
- Závěr 1-3: ježibaba jde s dětmi na palouk, dort má šest svíček. Zapálí se mávnutím nebo dotykem, setmí se, začne ohňostroj a otevře se cíl. Na oslavě jezdí kolotoč a vláček.
- Host je `veci/host.gd`: `dela` (skace, mava, stoji, zkousi, diriguje, tanci, spi), `rec` a `dik` = věty před a po, `kdyz` = příznak vyřešení, `cesta` = kudy odejde, `dal` = co dělá u další překážky, `kdy` = od kdy tam je, `az` = od kdy mluví, `usek` = číslo překážky. V `cesta` může být bod, funkce (místo se zjistí až při běhu, třeba plovoucí bedna) nebo příznak společných dveří, u kterých host počká. `na()` přesune hosta dál, když ho scéna potřebuje jinde. Skok v cestě = čtvrtý prvek bodu. Na konci cesty host čeká a zmizí, až není v záběru; `zustane` + `pak` + `poloz` = zůstane, tančí a odloží dárek. Kolem hosta se krajina sama načrtne, nikdo nechodí po prázdném papíru.
- Perníčci s dárkem dojdou z 1-1 až k dortu v 1-3 a dárek tam položí. Zajíc jde s dětmi po sovu v 1-2 a pak běží napřed s nimi (`odchod()` v úrovni).
- Průvodce (`pruvodce.gd`): rozdělaný skok vždy doletí, u hráče uhne stranou, před očima nemizí
- Tajná místa jsou odbočky, k postupu nejsou potřeba. 1-1: zahrádka za chalupou, ostrůvek, zajícova spíž (nora). 1-2: skrýš za dveřmi nakreslenými na skále, zahrádka za studánkou. 1-3: sklep pod chaloupkou (nora).
- Zkoušky: `--uroven=u13 --sceny=1 --volej=_svicky --serie=5 --krok=2 --priznaky=bab,dl,jezi,boss,volna` (ohňostroj), `--bot=u12 --snimky=složka --krok=5` (celý průchod po snímcích).

## Druhý svět: ztracené hlasy (2-1 až 2-3)
Vypravěč napíše „U vody bylo ticho a nikdo nikoho nerušil“ a všem u vody vezme hlas. Hlasy (světýlka `dusicka`) spadnou do vody a plavou po proudu, děti jdou za nimi. Vodník Brčál je sbírá do hrnečků, protože se mu v tichu stýská a neumí v něm usnout. Není zlý, na konci mu děti místo cizích hlasů dají ukolébavku.

| Stránka | Začátek | Závěr | Co se vrátí |
|---|---|---|---|
| 2-1 | žabky na leknínech zpívají, Vypravěč jim upře hlas a ony tiše odskáčou (`_ticho`); nad prázdnou tůní pak řekne „U vody bylo ticho“ a tu větu mu Kaňkal škrtne deštěm žab (`DestZab`), spadlé žáby v tůni zůstanou | `zabi_sbor.gd`: tři kaňky s hlasy samy kvákají, zahnaná hlas pustí a žabka se ozve; hlas velké žáby má tlustá kaňka | kvákání a hudba |
| 2-2 | mlýn se točí a neklape, myšák si svůj hlas schoval | `skorapky.gd`: vodník míchá tři hrnečky (`hrnek.gd`), 2 až 3 kola; na nejlehčí obtížnosti a po dvou omylech hlas prosvítá | škatulata vrátí hudbu, skořápky klapání mlýna |
| 2-3 | na dvoře to šeptá z obřích hrnečků | každý zásah vodníka otevře jeden hrneček (`hl1`…), pak padne noc a hraje se ukolébavka (`ukolebavka.gd`), táž melodie jako na začátku stránky | všechny hlasy |

- `hlas.gd` = jeden hlas, který někam letí a vrátí se majiteli (`domu`), `Hlas.ozvi` = postava vydá zvuk a poskočí. `hlasky.gd` = proud hlasů po vodě, vždy směrem, kudy se jde dál.
- Kdo nemá hlas, nemluví: jeho přání ukazuje bublina s hlasem, komentuje Jiskra. Do návratu hlasů hraje jen hudba `ticho`.
- Kvákání a pípání (`kvak`, `pip`) jsou výstřižky z vlastních nahrávek (`tools/zvuk/hlasky.py`).

## Třetí svět: tma pod horou (3-1 až 3-3)
Vypravěč zhasl všechna světla, aby nikdo neviděl kresbu na skále. Zhasl i draka. Kdo řve v hloubce, nestraší, bojí se tmy. Na každé stránce děti kus tmy rozsvítí: permoníčkům lampičky, křišťálovému stromu krystaly, drakovi celé hnízdo.

- `tma.gd` = úplná tma na kus stránky, každé dítě má kolem sebe kruh světla (`Tma.zapni(L)`, `svetlo(k)`, `vypni()`).
- 3-1 `lampicky.gd`: čtyři permoníčci, vidět jsou jen oči a je slyšet cinkání, čím blíž, tím hlasitější. Mladším dětem stačí dojít až k nim.
- 3-2 `kanka_zhasinac.gd`: rozsvícený krystal Zhasínače přiláká; zasáhnout jde, jen když na něm sedí. Zasažený krystal už svítí napořád.
- 3-3 `duhovy_drak.gd`: z každé seškrábnuté skály (`tabule.gd`) vyletí kus světla, dohromady složí draka, který obletí hnízdo.

## Čtvrtý svět: teplo pro zmrzlého krále (4-1 až 4-3)
Král přišel o srdce a od té doby všechno mrzne. Komu děti cestou pomohou, ten králi něco teplého nese: sněhulák klubko, medvěd med, ježek jablko, kotě polštář.

- 4-1 `ohrivarna.gd`, `zavej.gd`: lavina zasypala zvířátka, po odhrnutí doběhnou k ohni a oheň s každým povyroste.
- 4-2 `stavba_snehulaka.gd`, `koule_kutali.gd`: koule kutálením roste, dost velká patří do zlatého kruhu. Ze tří koulí ožije sněhulák.
- 4-3 `tani.gd`, `ledovy_kamarad.gd`: po dokreslení srdce děti vysekají kamarády z ledu, s každým darem vyraší kolem krále kytky, nakonec celá louka. Teprve potom král prozradí, kdo drží nitky.

## Pátý svět: kniha, kterou píšou děti (5-1 až 5-3)
Vypravěč chce knihu dopsat a zavřít. Děti zjistí, že ji kdysi nakreslily ony, a začnou ji samy psát dál.

- 5-1 `vzpominka.gd`, `vygumovany.gd`: Vypravěč vygumuje ježibabu, vodníka, draka a krále. Dítě si u každé rozmazané postavy vybere ze tří obrázků, kdo to je, a ta se vrátí. Na koho si někdo vzpomene, toho vygumovat nejde.
- 5-2 `volba_cesty.gd`, `cesta_karta.gd`: po podpisech stránka končí a děti si vyberou velrybu, draka, nebo vlak. Správná je každá odpověď.
- 5-3: na pomoc proti slovu KONEC přijdou i vodník a rak.

## Úkoly: vždy je vidět, co a proč
- **Štítek** nahoře (`karta_ukolu.gd`, texty `ukoly.gd`): obrázky od věci k tomu, co se stane, co udělat a proč. Objeví se 15 m od úkolu, jinak ukazuje, kam se jde. Při rozhovoru, jízdě a souboji mlčí.
- **Stopa** z teček po zemi (`spoj.gd`): od věci k bráně, mostu nebo plošině, kterou otevírá, a kromě nejtěžší obtížnosti i od přenášené věci tam, kam patří. Po vyřešení zezlátne. Počítá se sama z `kdyz` a `chce`, vypne ji `bez_stopy`.
- **Obrázek nad bránou**: co ji otevře. Víc podmínek = víc obrázků, splněné odletí. Vlastní obrázek `obr`.
- Nový krok patří do `Vodic.KROKY` i do `Ukoly.U`. `?id` = promluvit s postavou, `@bedna` a `@hodiny` = zvláštní kroky. Štítek podle okamžiku (kreslení, konec úkolů, jiné pravidlo na vyšší obtížnosti) řeší `Ukoly.ted`. Že má každý krok text i obrázky a štítek se vejde vedle sbíraných písmen, hlídá `--obrazovka=skola`.

## Živý svět
`zivot.gd` rozestaví ke každé cestě obyvatele podle světa (jedí, spí, nosí, před dětmi uskočí), na vodu kachňata. Porost u cesty se při doteku zhoupne, malé věci cinknou. Kdo tam nemá co dělat, vypne je `zije = false`. `--zivot=1` vypíše, kdo kde je.

## Výuka v 1-1
Pohyb učí 1-1 cestou, žádná samostatná stránka s výukou není: chůze, skok přes potůček, podlezení kmene, kaňka, potom bedna, nošení a slovo.
- `veci/lekce.gd`: běží vždy jen jedna lekce, a to ta, v jejímž kruhu někdo stojí. Skončí skutečně provedenou věcí, ne časem. Věta se opakuje po 15 s, nejvýš čtyřikrát; nápověda ji zopakuje kdykoli. Během lekce mlčí ostatní rady (`napoveda.gd`).
- `predvadec.gd`: bílá nakreslená postavička předvádí pohyb dokola a nad hlavou má právě mačkané tlačítko.
- `navod.gd`: sedm karet Jak se hraje (přestávka, kniha), vybranou kartu přečte Jiskra. Obrázky `ui/obrazky/nav_*.jpg` jsou snímky ze hry.
- Zkoušky: `--bot=u11`, `--obrazovka=skola`.

