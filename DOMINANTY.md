# Dominanty: jeden nezapomenutelný obraz na úroveň

Vlněné děti v papírovém světě, kde je inkoust živel. Krajina jsou natržené vrstvy papíru, kaňky mokrý lesklý inkoust, obloha je vidět v odrazech a na vyhlídkách. Každá úroveň má **jednu věc, kterou by dítě druhý den popsalo jednou větou**. Musí být obří, mít nápad, světlo a pohyb, a patřit do příběhu.

## Hmoty světů

| Svět | Stěny | Zem | Cesta | Brána, kašna, lampa, bedna | Porost |
|---|---|---|---|---|---|
| les | patra dortu, krém, stékající poleva | pistáciový krém se zdobením | sušenky | cukrové hole, čokoládová fontána, vafle | lízátka, cukrová vata, dortíky, želé |
| mlyn | naskládané talíře, cibulák | porcelán s modrou malbou | krajka na modrém ubrusu | komíny ze šálků, čajník, lžičky, plechovka na čaj | šálky, konvice, lžičky, kostky cukru |
| jeskyne | černá plocha s duhovými vrypy | klikyháky | vyškrábaná duha | voskovky a pastelky, kelímek se štětci, krabička pastelek | obří pastelky, hobliny z ořezávátka (ne v aréně, mají barvu ohně) |
| led | naskládané peřiny s kanafasem | prošívaná deka s knoflíky | led, záplaty | pletené sloupky a jehlice, hrnek kakaa, dárek | pletené smrky, polštáře, klubka |
| zamek | hřbety a ořízky knih | popsané stránky | červená stužka | stohy knih a pera, kalamář, balík knih | knihy, papírky |

- Povrch a stěny počítá `shaders/hmoty.gdshaderinc` z polohy ve světě, tvar řezu stěny je v `Teren.REZ`. Svět si hmotu volí v `Styly.S.<svět>.hmota`.
- Věc s vlastní podobou pro svět se jmenuje `<věc>__<svět>.glb`, `Mats.model` ji najde sám. Modely: `tools/modely/svety.py`.
- V jeskyni nesmí být zem úplně černá, jinak na ní zmizí kaňky.

| Úroveň | Věta, kterou si hráč odnese | Kde |
|---|---|---|
| 1. svět (`u10`) | „Zapálili jsme svíčky na dortu velkém jako hora a letěli vzducholodí.“ | dort na severu je vidět z výšiny, každé místo má vlastní velkou věc, viz PARTITURA |
| 1-1 | „Za kopcem stálo pero velké jako věž a z něj kapal inkoust.“ | vyhlídka na schodech |
| 1-2 | „Šli jsme pod houbou velkou jako dům a zespodu svítila jako lampa.“ | obří muchomůrky nad stezkou, svítící lupeny, zlatý prach, vyhlídka na houbový les |
| 1-3 | „Chaloupka se rozložila z knížky.“ | vystřihovací perníková chaloupka vyskočí ze stránky, cukrová glazura se leskne |
| 2-1 | „Ve vodě byl hrad, ale nahoře nebyl.“ | hrad existuje jen v odrazu hladiny (vrstva `Odraz.VRSTVA`) |
| 2-2 | „Mlýnské kolo bylo z knih a vysoké jako kopec.“ | obří kolo z knih se točí na obzoru, z lopatek padají stránky |
| 2-3 | „Vodník měl hrnečky velké jako domy a v nich svítily dušičky.“ | porcelánové hrníčky s pokličkami, pod kterými bliká světlo |
| 3-1 | „Hora otevřela oko.“ | brána je hlava spícího draka, oko se při průchodu otevře a sleduje hráče, z nozder jde pára |
| 3-2 | „Rostl tam strom z křišťálu a házel duhy.“ | obří krystalový strom, duhové skvrny na zemi |
| 3-3 | „Šli jsme mezi žebry a dole tekla láva.“ | oblouky žeber, lávopády, poklad |
| 4-1 | „Kopec dýchal. Byl to medvěd.“ | zasněžený kopec se zvedá a klesá, vidět uši a čenich, polární záře |
| 4-2 | „Pod ledem plavala velryba.“ | velryba v hloubce pod čirým ledem (hotová v teren.gdshader), její ocas nebo hřbet na obzoru; na konci úrovně se z RYBY stane VELRYBA a děti na ní jedou |
| 4-3 | „Palác měl ledové varhany a hrály, když jsme šli kolem.“ | zamrzlý vodopád jako varhany, píšťaly se rozsvěcejí podle hráče |
| 5-1 | „Knihy tam létaly jako ptáci.“ | věže knih do oblak, hejno knih máchajících deskami |
| 5-2 | „Měsíc byl ciferník.“ | obří ciferník jako měsíc, ručičky jdou, ozubená kola v mlze |
| 5-3 | „Obrovská ruka psala u lampy velké jako slunce.“ | stolní lampa jako slunce, moře inkoustu, ruka s perem |

## Nástroje
- `vyhled(x, z, r, {"luna": Vector4(vpravo, výška, poloměr, síla), "volno", "sklon": 7, "odstup": 34, "zdvih": 3.6, "amp", "hory": 5})` v `build()`: v okruhu r kolem místa kamera klesne z 38° a ukáže obzor (papírové hory, malovaná obloha). Volit místa bez hádanek, skoků nad propastí a soubojů. V `volno` ustoupí okolí; kulisy s `plocha` tam nechávají sloupy, proto je přesunout.
- `obr(model, x, z, vpravo, dál, y_paty, měřítko, otočení)` vrátí uzel obří věci na obzoru (vidět jen při snížené kameře, `dál` 16–30; první hory stojí 17 m za místem).
- `kulisa(...)` pro obří věci přímo u cesty (vidět z 38°; nesmí zakrýt hráče ani hádanku, vysoké věci patří dozadu = směr `Kamera.up_dir()` (.707, 0, -.707), nebo pod cestu do hloubky).
- Pohyb a světlo: malý skript ve `scripts/dominanty/`, aktualizovat jen blízko hráče.
- Materiály v modelech podle názvu: `lesk.kov`, `lesk.krystal`, `lesk.glazura`, `lesk.inkoust`, `vlna.plst`, `hladka.ciste`, `hladka.svit` (svítí), `papir`, `kura`, `drevo`… viz `scripts/mats.gd`. Modely z `tools/modely/dominanty_*.py` (vzor `prostredi_stavby.py`, `postavy_lib.py`: sit/SDF, hadice, plocha).

## Pravidla
- Hratelnost se nemění: rozmístění podlah, hádanek a postup bota zůstává. Po změně musí bot projít úroveň na obtížnostech 0 a 2.
- Hráč a hádanka musí být vždy čitelní. Záře a duhy nesmí přesvítit cestu.
- Výkon: do 25 tisíc trojúhelníků na velký model, žádná nová světla se stíny, nejvýš 4 OmniLight blízko hráče.
- Není hotovo, dokud snímek z hry neobstojí vedle nejlepších her svého druhu. Dívat se na vlastní snímky přísně, opravit, znovu vyfotit.
