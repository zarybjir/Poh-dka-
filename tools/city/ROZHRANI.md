# Města: společné rozhraní modelů a textur

Souřadnice: metry, Y nahoru, +X východ, +Z jih. Sever je -Z.

## Fasády (`game/textures/city/`)
Každý styl je opakovatelný modul `bays × floors` buněk; jedna buňka = jedno okenní pole × jedno podlaží.
Rozměr souboru 1024 × 1024, u i v se opakují beze švu. Spodek obrázku = spodek podlaží. Hranice buněk jsou na hranicích polí a podlaží.
- `fas_NN_a.webp` RGB barva (sRGB, bez světel a stínů, jen lehké zašpinění), A = maska skla (1 = sklo)
- `fas_NN_n.webp` R,G normála (OpenGL, +Y nahoru), B = výška reliéfu (1 = nejvíc vpředu, 0 = `depth` metrů hluboko)
- `fas_NN_m.webp` R drsnost, G kovovost, B zakrytí (AO), A = svítící část (reklama, neon; jinak 0)
- `fasady.json`: `{"layers":[{"id":0,"name":"sklo_modre","bays":8,"floors":4,"bay_m":1.5,"floor_m":4.0,"depth":0.12}, ...]}`

| id | název | pole × podlaží, rozměr buňky (m) | popis |
|---|---|---|---|
| 0 | sklo_modre | 8×4, 1.5×4.0 | hladká modrá skleněná stěna, tenké příčky, tmavší pásy stropů |
| 1 | sklo_tmave | 8×4, 1.5×3.9 | tmavý bronz, svislé I profily (Seagram) |
| 2 | sklo_pasy | 8×4, 1.5×3.9 | pásová okna a světlé hliníkové parapety |
| 3 | sklo_zelene | 8×4, 1.5×3.9 | zelené sklo let padesátých (Lever House) |
| 4 | hlinik_piloty | 4×4, 3.0×3.8 | husté svislé hliníkové/ocelové piloty |
| 5 | vapenec | 4×4, 2.8×3.8 | vápencové svislé pilíře, tmavé kovové parapety art deco (Empire State) |
| 6 | terakota | 4×4, 3.0×3.9 | světlá zdobená terakota, začátek 20. století |
| 7 | cihla_cervena | 4×4, 2.6×3.2 | červená cihla, kamenné překlady a parapety, posuvná okna, místy klimatizace |
| 8 | cihla_hneda | 4×4, 2.2×3.4 | brownstone, profilované šambrány |
| 9 | cihla_bila | 4×4, 3.4×2.9 | poválečný bytový dům, světlá glazovaná cihla, široká okna, klimatizace |
| 10 | cihla_svetla | 4×4, 3.0×3.1 | okrová cihla, předválečný bytový dům |
| 11 | litina | 4×4, 2.4×4.2 | litinová fasáda SoHo se sloupky a římsami |
| 12 | beton_rastr | 4×4, 4.7×4.7 | hladký bílý betonový rastr, velká čtvercová okna (432 Park) |
| 13 | sidliste | 4×4, 3.2×2.8 | hnědočervené cihlové sídliště, malá okna |
| 14 | sklad | 4×4, 3.6×4.4 | cihlový sklad, ocelová okna s mnoha tabulkami |
| 15 | plech | 4×2, 6.0×5.0 | trapézový plech, téměř bez oken |
| 16 | siding | 4×4, 3.0×2.9 | vinylové obložení rodinného domu |
| 17 | omitka_vila | 4×4, 3.4×3.4 | béžová omítka vily v Dubaji |
| 18 | balkony | 4×4, 4.0×3.3 | hluboké balkony se skleněným zábradlím, světlá omítka |
| 19 | sklo_zlate | 8×4, 1.5×3.9 | zlatobronzové reflexní sklo |
| 20 | sklo_stribrne | 8×4, 1.5×4.0 | stříbromodré sklo s vodorovnými lamelami |
| 21 | omitka_vez | 4×4, 3.6×3.4 | béžová věž, okna s modrým sklem, svislé pásy |
| 22 | arabeska | 4×4, 3.0×3.6 | pískovcový obklad a ornamentální mříže |
| 23 | garaz | 4×4, 5.0×3.1 | otevřená parkovací podlaží |
| 24 | vyklad_ny | 4×1, 5.0×4.6 | přízemí s obchody: výklady, markýzy, svítící cedule (smyšlené názvy) |
| 25 | vyklad_moderni | 4×1, 3.0×6.0 | skleněná vstupní hala |
| 26 | vyklad_dum | 4×1, 3.0×3.8 | přízemí řadového domu: dveře, schodiště, mříže |
| 27 | rampa_sklad | 4×1, 6.0×5.0 | rolovací vrata |
| 28 | vyklad_dubaj | 4×1, 5.0×5.0 | arkády a výklady v Dubaji |

Střechy: `strecha_N_{a,n}.webp` 1024², dlaždice 12 m; a = barva + A drsnost, n = normála RG + B výška:
0 asfaltová lepenka se štěrkem, 1 bílá fólie, 2 betonová dlažba, 3 šindel, 4 pálená taška, 5 plech, 6 zaprášený beton (Dubaj).

Místnosti: `pokoje.webp` 2048², 4×4 dlaždic po 512. Pohled přímo dovnitř z roviny okna, perspektivně tak,
že zadní stěna zabírá prostřední polovinu dlaždice (šířka i výška 0.5). Místnost má poměr šířka:výška:hloubka = 1:1:1 po normalizaci.
RGB = rozsvícená místnost v noci (bez přepalů). Řádky shora: 2 řádky kanceláře, 1 řádek byty, 1 řádek byty/hotel/chodby.

## Modely (`game/models/city/*.glb`)
Počátek = střed půdorysu na úrovni země. Měřítko 1:1, otočení jako ve skutečnosti. Nejvýš tři povrchy (materiály) s pevnými názvy:
- `fasada`: používá městský shader. UV.x = metry podél stěny, UV.y = metry nad zemí, UV2.x = id stylu, UV2.y = náhodné číslo budovy 0–1.
  Barva vrcholu = násobič odstínu (1,1,1 = beze změny).
- `pevne`: bez textur. Barva vrcholu = lineární barva povrchu, UV2 = (drsnost, kovovost), UV = metry (pro jemný šum).
- `svetlo`: svítící plochy. Barva vrcholu = barva, UV2.x = síla 0–1, UV2.y = druh (0 stálé, 0.25 bliká červeně jako letecké značení, 0.5 plynule mění barvu, 0.75 jiskří).
Vedle modelu může být `<jmeno>_dal.glb`: zjednodušení pro dálku (řádově méně trojúhelníků, stejné povrchy).
