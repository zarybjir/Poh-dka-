class_name Ryby
## Druhy ryb: kde žijí, na co berou, jak se brání a jak vypadají na světě. Bez stavu, jen data a výpočty.

## v = vody, hl = hloubka [od, do], vr = vrstva (dno, sloupec, hladina), kg = [obvyklá, velmi velká, největší], sila a vytrvalost na váhu,
## st = chování [skok, do hloubky, prudké trhnutí, dlouhý tah], cas = [svítání a soumrak, den, noc], n = nástrahy, r = rychlost vedení [od, do] m/s,
## dno = oblíbené dno, vz = hojnost, c = kredity za kg, h = velikost hejna
const DB := {
	sih = {n = "Síh severní", v = ["alpy"], hl = [6, 45], vr = "sloupec", kg = [0.6, 2.4, 5.0], sila = 0.8, vyt = 0.8, st = [0.1, 0.5, 0.2, 0.4], cas = [1.0, 0.8, 0.5], na = {nymfa = 1.0, zizala = 0.55, muska = 0.4, trpytka = 0.2}, r = [0.0, 0.4], dno = [], vz = 1.0, c = 110, h = 14, o = "Táhne ve volné vodě ve velkých hejnech. Bere jemně, na drobné nástrahy."},
	siven_alpsky = {n = "Siven alpský", v = ["alpy", "hory", "norsko_jezero"], hl = [12, 70], vr = "dno", kg = [0.5, 2.8, 7.0], sila = 1.0, vyt = 1.0, st = [0.1, 0.8, 0.3, 0.4], cas = [1.0, 0.8, 0.5], na = {nymfa = 0.9, trpytka = 0.8, plandavka = 0.6, zizala = 0.8, guma = 0.4, rybicka = 0.4}, r = [0.15, 0.9], dno = ["kameny", "skala"], vz = 0.7, c = 170, h = 6, o = "Studená a hluboká voda, často u příkrých srázů."},
	pstruh_jezerni = {n = "Pstruh jezerní", v = ["alpy"], hl = [3, 40], vr = "sloupec", kg = [2.0, 8.0, 15.0], sila = 1.25, vyt = 1.3, st = [0.6, 0.6, 0.6, 0.8], cas = [1.0, 0.55, 0.3], na = {plandavka = 1.0, wobler = 1.0, rybicka = 0.7, trpytka = 0.4, streamer = 0.5}, r = [0.8, 2.0], dno = [], vz = 0.28, c = 120, h = 1, o = "Samotářský lovec volné vody. Osvědčuje se vláčení za člunem."},
	pstruh_potocni = {n = "Pstruh potoční", v = ["hory", "alpy_male", "norsko_jezero", "sierra", "patagonie"], hl = [0.5, 12], vr = "sloupec", kg = [0.4, 2.2, 6.5], sila = 1.2, vyt = 1.0, st = [0.5, 0.3, 0.7, 0.4], cas = [1.0, 0.6, 0.35], na = {muska = 1.0, nymfa = 0.9, trpytka = 0.9, zizala = 0.7, wobler = 0.5, streamer = 0.7}, r = [0.4, 1.2], dno = ["kameny", "skala"], vz = 1.0, c = 90, h = 2, o = "Drží se kamenů a hran. Na hladině sbírá hmyz."},
	pstruh_morsky = {n = "Pstruh mořský", v = ["fjord", "patagonie"], hl = [0.5, 9], vr = "hladina", kg = [1.6, 6.0, 14.0], sila = 1.35, vyt = 1.3, st = [0.8, 0.2, 0.7, 0.8], cas = [1.0, 0.5, 0.7], na = {trpytka = 0.7, plandavka = 1.0, streamer = 1.0, wobler = 0.7}, r = [0.7, 1.7], dno = ["kameny", "rostliny"], vz = 0.45, c = 130, h = 2, o = "Loví podél břehu v mělké vodě, po záseku často skáče."},
	pstruh_duhovy = {n = "Pstruh duhový", v = ["hory", "sierra", "patagonie"], hl = [0.5, 14], vr = "hladina", kg = [0.8, 3.5, 9.0], sila = 1.3, vyt = 1.15, st = [0.9, 0.2, 0.7, 0.6], cas = [1.0, 0.8, 0.3], na = {muska = 0.9, trpytka = 1.0, nymfa = 0.8, streamer = 0.8, wobler = 0.6, zizala = 0.6, kukurice = 0.5}, r = [0.5, 1.4], dno = [], vz = 0.9, c = 80, h = 5, o = "Bojovná ryba, během zdolávání opakovaně vyskakuje."},
	pstruh_zlaty = {n = "Pstruh zlatý", v = ["sierra"], hl = [0.5, 8], vr = "hladina", kg = [0.3, 1.1, 3.2], sila = 1.2, vyt = 0.9, st = [0.7, 0.2, 0.7, 0.3], cas = [1.0, 0.7, 0.2], na = {muska = 1.0, nymfa = 0.8, trpytka = 0.5}, r = [0.2, 0.9], dno = ["pisek", "kameny"], vz = 0.35, c = 380, h = 3, o = "Vzácná ryba vysokohorských jezer Sierry Nevady."},
	siven_americky = {n = "Siven americký", v = ["hory", "sierra", "patagonie"], hl = [0.5, 10], vr = "sloupec", kg = [0.35, 1.8, 5.5], sila = 1.05, vyt = 0.9, st = [0.3, 0.4, 0.6, 0.3], cas = [1.0, 0.7, 0.4], na = {zizala = 1.0, nymfa = 0.8, muska = 0.8, trpytka = 0.8, streamer = 0.6}, r = [0.3, 1.0], dno = ["kameny"], vz = 0.9, c = 95, h = 4, o = "Chladná čistá voda, ochotně bere u přítoků a kamenů."},
	siven_obrovsky = {n = "Siven obrovský", v = ["hory", "patagonie"], hl = [14, 90], vr = "dno", kg = [3.0, 11.0, 24.0], sila = 1.1, vyt = 1.4, st = [0.05, 1.0, 0.3, 0.8], cas = [1.0, 0.7, 0.5], na = {plandavka = 0.9, guma = 1.0, pilker = 0.7, rybicka = 0.9, wobler = 0.5}, r = [0.2, 1.1], dno = ["skala", "kameny"], vz = 0.25, c = 75, h = 1, o = "Hlubinný obr studených jezer. Po záseku míří ke dnu."},
	losos = {n = "Losos obecný", v = ["fjord", "patagonie"], hl = [1, 14], vr = "hladina", kg = [5.0, 15.0, 32.0], sila = 1.5, vyt = 1.6, st = [1.0, 0.3, 0.7, 1.0], cas = [1.0, 0.6, 0.3], na = {plandavka = 1.0, streamer = 1.0, wobler = 0.8, trpytka = 0.4}, r = [0.8, 1.9], dno = [], vz = 0.22, c = 95, h = 2, o = "Silná tažná ryba. Dlouhé výpady a vysoké skoky."},
	cavyca = {n = "Losos čavyča", v = ["patagonie"], hl = [4, 30], vr = "sloupec", kg = [9.0, 22.0, 45.0], sila = 1.45, vyt = 1.8, st = [0.4, 0.7, 0.5, 1.0], cas = [1.0, 0.6, 0.4], na = {plandavka = 1.0, wobler = 0.9, streamer = 0.6, rybicka = 0.6}, r = [0.7, 1.8], dno = [], vz = 0.16, c = 60, h = 2, o = "Největší z lososů, do patagonských jezer připlouvá z Atlantiku."},
	stika = {n = "Štika obecná", v = ["alpy", "park"], hl = [0.8, 10], vr = "sloupec", kg = [3.0, 11.0, 24.0], sila = 1.1, vyt = 0.75, st = [0.4, 0.3, 1.0, 0.4], cas = [1.0, 0.8, 0.2], na = {wobler = 1.0, plandavka = 0.9, guma = 0.9, rybicka = 1.0, trpytka = 0.5, streamer = 0.5}, r = [0.4, 1.4], dno = ["rostliny"], vz = 0.55, c = 45, h = 1, o = "Číhá v rostlinách a na hraně mělčiny. Prudký první výpad."},
	okoun = {n = "Okoun říční", v = ["alpy", "park"], hl = [1.5, 16], vr = "sloupec", kg = [0.25, 1.3, 3.0], sila = 1.0, vyt = 0.6, st = [0.05, 0.4, 0.8, 0.2], cas = [0.9, 1.0, 0.1], na = {guma = 1.0, trpytka = 1.0, zizala = 0.9, wobler = 0.6, rybicka = 0.4}, r = [0.3, 1.1], dno = ["kameny", "rostliny"], vz = 1.4, c = 70, h = 12, o = "Loví v hejnech u podvodních hřbetů a hran."},
	candat = {n = "Candát obecný", v = ["alpy"], hl = [5, 26], vr = "dno", kg = [1.8, 6.5, 14.0], sila = 0.95, vyt = 0.8, st = [0.0, 0.8, 0.5, 0.4], cas = [1.0, 0.35, 1.0], na = {guma = 1.0, rybicka = 0.9, wobler = 0.6, pilker = 0.3}, r = [0.15, 0.8], dno = ["pisek", "kameny"], vz = 0.4, c = 130, h = 4, o = "U dna na tvrdém podkladu, nejlépe za šera a v noci."},
	lin = {n = "Lín obecný", v = ["alpy", "park"], hl = [0.6, 6], vr = "dno", kg = [0.9, 3.2, 6.5], sila = 1.15, vyt = 0.9, st = [0.0, 0.9, 0.2, 0.4], cas = [1.0, 0.5, 0.7], na = {zizala = 1.0, kukurice = 0.8, boilie = 0.4}, r = [0.0, 0.1], dno = ["rostliny", "bahno"], vz = 0.6, c = 75, h = 3, o = "Mělké zarostlé zátoky. Před záběrem dlouho zkouší nástrahu."},
	kapr = {n = "Kapr obecný", v = ["alpy", "park"], hl = [0.8, 9], vr = "dno", kg = [4.0, 14.0, 30.0], sila = 1.25, vyt = 1.5, st = [0.0, 0.5, 0.3, 1.0], cas = [0.9, 0.7, 0.9], na = {boilie = 1.0, kukurice = 1.0, zizala = 0.6}, r = [0.0, 0.05], dno = ["bahno", "rostliny"], vz = 0.5, c = 25, h = 4, o = "Silná ryba s dlouhými tahy. Míří do rostlin."},
	plotice = {n = "Plotice obecná", v = ["alpy", "park"], hl = [0.8, 9], vr = "sloupec", kg = [0.2, 0.9, 2.0], sila = 0.7, vyt = 0.4, st = [0.0, 0.2, 0.3, 0.1], cas = [0.9, 1.0, 0.3], na = {kukurice = 1.0, zizala = 1.0, nymfa = 0.4}, r = [0.0, 0.1], dno = [], vz = 1.7, c = 30, h = 20, o = "Nejběžnější ryba jezer, vhodná na plavanou."},
	tloust = {n = "Jelec tloušť", v = ["alpy", "alpy_male"], hl = [0.4, 5], vr = "hladina", kg = [0.6, 2.4, 5.0], sila = 1.0, vyt = 0.7, st = [0.1, 0.2, 0.7, 0.3], cas = [0.9, 1.0, 0.4], na = {muska = 0.9, wobler = 0.7, kukurice = 0.7, zizala = 0.8, trpytka = 0.6}, r = [0.2, 1.0], dno = ["kameny"], vz = 0.8, c = 25, h = 6, o = "Plachá ryba blízko hladiny, bere skoro všechno."},
	mnik = {n = "Mník jednovousý", v = ["alpy"], hl = [15, 90], vr = "dno", kg = [0.9, 3.5, 8.0], sila = 0.8, vyt = 0.8, st = [0.0, 1.0, 0.1, 0.3], cas = [0.6, 0.12, 1.0], na = {rybicka = 1.0, zizala = 0.9, guma = 0.4}, r = [0.0, 0.2], dno = ["kameny", "bahno"], vz = 0.4, c = 110, h = 2, o = "Jediná sladkovodní treska. Aktivní je v noci a ve studené vodě."},
	uhor = {n = "Úhoř říční", v = ["alpy", "reka", "zaliv"], hl = [1, 20], vr = "dno", kg = [0.6, 2.2, 5.0], sila = 1.2, vyt = 1.1, st = [0.0, 0.9, 0.4, 0.4], cas = [0.6, 0.1, 1.0], na = {zizala = 1.0, rybicka = 0.8}, r = [0.0, 0.05], dno = ["bahno", "rostliny", "kameny"], vz = 0.45, c = 160, h = 1, o = "Noční ryba u dna. Snaží se zatáhnout vlasec mezi kameny."},
	okoun_patagonsky = {n = "Okoun patagonský", v = ["patagonie"], hl = [2, 25], vr = "dno", kg = [0.7, 2.4, 5.5], sila = 0.9, vyt = 0.7, st = [0.0, 0.6, 0.6, 0.3], cas = [1.0, 0.8, 0.5], na = {guma = 1.0, zizala = 0.9, trpytka = 0.8, streamer = 0.7, rybicka = 0.6}, r = [0.2, 0.9], dno = ["kameny", "bahno"], vz = 1.0, c = 85, h = 6, o = "Původní druh jihu Argentiny, drží se zatopených kamenů."},
	treska = {n = "Treska obecná", v = ["fjord"], hl = [20, 160], vr = "dno", kg = [3.5, 16.0, 40.0], sila = 0.95, vyt = 0.9, st = [0.0, 1.0, 0.4, 0.5], cas = [1.0, 0.9, 0.7], na = {pilker = 1.0, guma = 0.9, rybicka = 0.9, chobotnice = 0.8}, r = [0.2, 1.0], dno = ["kameny", "skala"], vz = 1.0, c = 32, h = 8, o = "U dna na podmořských hřbetech a hranách."},
	treska_tmava = {n = "Treska tmavá", v = ["fjord"], hl = [10, 120], vr = "sloupec", kg = [2.5, 11.0, 24.0], sila = 1.4, vyt = 1.2, st = [0.0, 1.0, 0.8, 0.8], cas = [1.0, 0.9, 0.5], na = {pilker = 1.0, guma = 0.8, chobotnice = 0.9, plandavka = 0.5}, r = [0.7, 2.0], dno = [], vz = 1.2, c = 22, h = 25, o = "Rychlá hejnová ryba ve sloupci vody. Prudce míří do hloubky."},
	polak = {n = "Treska polak", v = ["fjord"], hl = [5, 50], vr = "sloupec", kg = [2.0, 7.0, 13.0], sila = 1.25, vyt = 1.0, st = [0.0, 1.0, 0.8, 0.5], cas = [1.0, 0.7, 0.4], na = {guma = 1.0, wobler = 0.7, pilker = 0.7, plandavka = 0.6}, r = [0.4, 1.4], dno = ["skala", "kameny"], vz = 0.8, c = 28, h = 5, o = "Drží se příkrých skal a chaluh."},
	mnikovec = {n = "Mníkovec bělolemý", v = ["fjord"], hl = [90, 420], vr = "dno", kg = [6.0, 18.0, 38.0], sila = 0.9, vyt = 1.1, st = [0.0, 1.0, 0.2, 0.6], cas = [0.8, 0.8, 1.0], na = {rybicka = 1.0, pilker = 0.6, chobotnice = 0.7}, r = [0.0, 0.4], dno = ["bahno"], vz = 0.5, c = 26, h = 3, o = "Obyvatel hlubokého dna fjordu. Cesta nahoru trvá dlouho."},
	makrela = {n = "Makrela obecná", v = ["fjord", "zaliv"], hl = [1, 30], vr = "hladina", kg = [0.45, 1.2, 3.2], sila = 1.6, vyt = 0.9, st = [0.0, 0.4, 1.0, 0.7], cas = [1.0, 1.0, 0.2], na = {trpytka = 1.0, pilker = 0.9, streamer = 0.7, plandavka = 0.6}, r = [0.8, 2.2], dno = [], vz = 1.4, c = 35, h = 40, o = "Rychlá hejna těsně pod hladinou, bojuje víc, než napovídá její velikost."},
	okounik = {n = "Okouník mořský", v = ["fjord"], hl = [70, 300], vr = "dno", kg = [0.9, 4.0, 14.0], sila = 0.7, vyt = 0.4, st = [0.0, 0.7, 0.3, 0.2], cas = [0.9, 0.9, 0.8], na = {pilker = 0.9, chobotnice = 1.0, rybicka = 0.8, guma = 0.6}, r = [0.0, 0.7], dno = ["skala", "kameny"], vz = 0.8, c = 60, h = 12, o = "Rudá hlubinná ryba u skalních stěn fjordu."},
	platys = {n = "Platýs velký", v = ["fjord"], hl = [4, 45], vr = "dno", kg = [0.8, 2.6, 6.5], sila = 0.85, vyt = 0.6, st = [0.0, 0.8, 0.3, 0.2], cas = [0.9, 1.0, 0.6], na = {zizala = 1.0, rybicka = 0.6, guma = 0.5}, r = [0.0, 0.3], dno = ["pisek", "bahno"], vz = 0.8, c = 48, h = 4, o = "Leží na písečném dně, bere pomalu tažené nástrahy."},
	halibut = {n = "Halibut obecný", v = ["fjord"], hl = [25, 260], vr = "dno", kg = [22.0, 90.0, 210.0], sila = 1.15, vyt = 1.7, st = [0.0, 1.0, 0.7, 1.0], cas = [1.0, 0.8, 0.5], na = {rybicka = 1.0, guma = 0.9, pilker = 0.6, chobotnice = 0.6}, r = [0.1, 0.9], dno = ["pisek", "bahno"], vz = 0.09, c = 30, h = 1, o = "Největší platýs světa. Vyžaduje silné vybavení a trpělivost."},
	morcak = {n = "Morčák pruhovaný", v = ["zaliv", "reka"], hl = [1.5, 18], vr = "sloupec", kg = [5.0, 18.0, 36.0], sila = 1.25, vyt = 1.2, st = [0.1, 0.5, 0.8, 0.9], cas = [1.0, 0.6, 0.9], na = {wobler = 1.0, guma = 1.0, rybicka = 0.9, plandavka = 0.7, streamer = 0.6}, r = [0.4, 1.5], dno = ["kameny", "skala"], vz = 0.9, c = 38, h = 6, o = "Symbol newyorských vod. Loví u pilířů a v proudu."},
	lufara = {n = "Lufara dravá", v = ["zaliv"], hl = [1, 20], vr = "hladina", kg = [2.5, 7.0, 14.0], sila = 1.5, vyt = 1.2, st = [0.5, 0.2, 1.0, 0.8], cas = [1.0, 0.9, 0.5], na = {plandavka = 1.0, wobler = 0.9, pilker = 0.7, rybicka = 0.8, trpytka = 0.6}, r = [1.0, 2.4], dno = [], vz = 0.8, c = 24, h = 15, o = "Útočná hejna s ostrými zuby, tenký vlasec snadno překousne."},
	platys_letni = {n = "Platýs letní", v = ["zaliv"], hl = [2, 20], vr = "dno", kg = [1.4, 4.5, 11.0], sila = 1.0, vyt = 0.7, st = [0.0, 0.8, 0.6, 0.3], cas = [0.9, 1.0, 0.4], na = {rybicka = 1.0, guma = 1.0, chobotnice = 0.6}, r = [0.1, 0.8], dno = ["pisek"], vz = 0.9, c = 58, h = 4, o = "Číhá v písku a vyráží na nástrahu vedenou u dna."},
	smuha = {n = "Smuha královská", v = ["zaliv"], hl = [1.5, 16], vr = "dno", kg = [0.8, 3.0, 7.5], sila = 1.0, vyt = 0.7, st = [0.0, 0.4, 0.5, 0.4], cas = [1.0, 0.7, 0.9], na = {zizala = 0.9, rybicka = 0.8, guma = 0.8, trpytka = 0.4}, r = [0.0, 0.7], dno = ["pisek", "bahno"], vz = 0.8, c = 44, h = 8, o = "Vydává pod vodou bručivé zvuky."},
	jeseter = {n = "Jeseter ostrorypý", v = ["reka"], hl = [5, 20], vr = "dno", kg = [24.0, 75.0, 160.0], sila = 1.0, vyt = 1.8, st = [0.5, 0.7, 0.3, 1.0], cas = [0.9, 0.7, 1.0], na = {zizala = 1.0, rybicka = 0.6}, r = [0.0, 0.05], dno = ["bahno"], vz = 0.08, c = 0, h = 1, o = "Pravěká chráněná ryba řeky Hudson. Vždy se vrací do vody."},
	ostroun = {n = "Ostroun ploskohlavý", v = ["zaliv"], hl = [5, 22], vr = "dno", kg = [1.3, 4.0, 11.0], sila = 1.0, vyt = 0.7, st = [0.0, 1.0, 0.8, 0.2], cas = [0.8, 1.0, 0.3], na = {zizala = 0.9, rybicka = 0.6, chobotnice = 0.6}, r = [0.0, 0.2], dno = ["kameny", "skala"], vz = 0.7, c = 62, h = 5, o = "Žije u vraků a kamenů, kam po záseku okamžitě mizí."},
	kanic = {n = "Kanic oranžovoskvrnný", v = ["perske"], hl = [3, 24], vr = "dno", kg = [4.5, 14.0, 90.0], sila = 1.35, vyt = 0.9, st = [0.0, 1.0, 1.0, 0.3], cas = [1.0, 0.8, 0.6], na = {rybicka = 1.0, guma = 0.8, chobotnice = 0.9, pilker = 0.5}, r = [0.0, 0.6], dno = ["kameny", "skala"], vz = 0.6, c = 48, h = 2, o = "V zálivu známý jako hammour. Míří zpět do úkrytu mezi kameny."},
	makrela_kralovska = {n = "Makrela královská", v = ["perske"], hl = [2, 24], vr = "hladina", kg = [6.0, 18.0, 45.0], sila = 1.7, vyt = 1.4, st = [0.3, 0.2, 1.0, 1.0], cas = [1.0, 0.8, 0.3], na = {wobler = 1.0, plandavka = 1.0, rybicka = 0.9, pilker = 0.6}, r = [1.2, 2.8], dno = [], vz = 0.5, c = 44, h = 4, o = "Bleskový první výpad dokáže odvinout stovku metrů vlasce."},
	barakuda = {n = "Barakuda velká", v = ["perske"], hl = [1, 18], vr = "hladina", kg = [5.0, 15.0, 38.0], sila = 1.45, vyt = 0.8, st = [0.7, 0.1, 1.0, 0.7], cas = [0.9, 1.0, 0.4], na = {wobler = 1.0, plandavka = 0.9, rybicka = 0.9, trpytka = 0.4}, r = [1.0, 2.8], dno = ["kameny"], vz = 0.6, c = 18, h = 3, o = "Ostré zuby a prudké útoky těsně pod hladinou."},
	zlak = {n = "Zlak nachový", v = ["perske"], hl = [0.5, 12], vr = "hladina", kg = [5.0, 14.0, 34.0], sila = 1.6, vyt = 1.2, st = [1.0, 0.1, 0.8, 1.0], cas = [0.9, 1.0, 0.2], na = {streamer = 0.9, plandavka = 1.0, wobler = 0.8, chobotnice = 1.0, rybicka = 0.8}, r = [1.0, 2.8], dno = [], vz = 0.45, c = 46, h = 6, o = "Zlatozelená ryba volného moře, známá pod jménem mahi-mahi."},
	kranas = {n = "Kranas zlatý", v = ["perske"], hl = [2, 22], vr = "sloupec", kg = [2.5, 8.0, 15.0], sila = 1.8, vyt = 1.3, st = [0.0, 0.7, 0.8, 0.9], cas = [1.0, 0.9, 0.4], na = {guma = 0.9, pilker = 1.0, trpytka = 0.7, streamer = 0.6, rybicka = 0.6}, r = [0.5, 2.0], dno = ["kameny", "pisek"], vz = 0.9, c = 30, h = 14, o = "Na svou váhu mimořádně silný, plave široko do stran."},
	kobie = {n = "Kobie jižní", v = ["perske"], hl = [2, 22], vr = "sloupec", kg = [9.0, 28.0, 65.0], sila = 1.35, vyt = 1.5, st = [0.2, 0.8, 0.5, 1.0], cas = [0.9, 0.9, 0.5], na = {rybicka = 1.0, guma = 0.8, chobotnice = 0.8, pilker = 0.5}, r = [0.2, 1.4], dno = [], vz = 0.3, c = 34, h = 2, o = "Připomíná žraloka, zdržuje se u bójí a lodí."},
	cisar = {n = "Císař skvrnitý", v = ["perske"], hl = [3, 24], vr = "dno", kg = [1.4, 4.0, 9.0], sila = 1.1, vyt = 0.8, st = [0.0, 0.9, 0.5, 0.4], cas = [1.0, 0.7, 0.9], na = {chobotnice = 1.0, rybicka = 0.8, zizala = 0.7, guma = 0.5}, r = [0.0, 0.4], dno = ["pisek", "kameny"], vz = 1.1, c = 40, h = 8, o = "Běžná ryba zálivu na písčitém dně mezi kameny."},
	plachetnik = {n = "Plachetník širokoploutvý", v = ["perske"], hl = [4, 30], vr = "hladina", kg = [28.0, 48.0, 95.0], sila = 1.55, vyt = 1.8, st = [1.0, 0.2, 1.0, 1.0], cas = [0.8, 1.0, 0.1], na = {rybicka = 1.0, chobotnice = 1.0, plandavka = 0.7, wobler = 0.7}, r = [1.4, 3.2], dno = [], vz = 0.10, c = 0, h = 2, o = "Nejrychlejší ryba světa. Po ulovení se vrací do moře."},
}

## Které druhy patří do které vody
static func skupiny(rid: String, w: Dictionary) -> Array:
	var k: String = w.get("kind", "jezero")
	match rid:
		"hallstatt": return ["alpy"] if w.get("name", "") == "Hallstätter See" else ["hory", "alpy_male"]
		"eiger": return ["alpy"] if float(w.get("area", 0.0)) > 1.0 else ["hory"]
		"glockner": return ["hory"]
		"yosemite", "zion": return ["sierra"]
		"fitzroy": return ["patagonie"]
		"geiranger": return ["fjord"] if k == "more" else ["norsko_jezero"]
		"newyork": return ["park"] if k == "nadrz" else (["reka", "zaliv"] if w.get("name", "") == "East River" else (["reka"] if "Hudson" in str(w.get("name", "")) else (["zaliv"] if k == "more" else ["park"])))
		"dubaj": return ["perske"]
	return ["hory"]

static func druhy(rid: String, w: Dictionary) -> Array[String]:
	var g := skupiny(rid, w)
	var o: Array[String] = []
	var hl: float = w.get("depth", 12.0)
	for id: String in DB:
		var d: Dictionary = DB[id]
		if float(d.hl[0]) > hl + 1.0: continue
		if (d.v as Array).any(func(x: String) -> bool: return x in g): o.append(id)
	if rid == "newyork" and "reka" in g and not "morcak" in o: o.append("morcak")
	return o

## Výjimečné ryby: v každé oblasti jedna až dvě, berou jen za svých podmínek
const LEGENDY := [
	{id = "l_hallstatt", d = "pstruh_jezerni", n = "Stříbrný pán", r = "hallstatt", v = "Hallstätter See", kg = 14.6, hl = [18, 60], cas = "šero", na = ["plandavka", "wobler"], t = "Hallstätter See, za svítání nebo soumraku, plandavka nebo wobler ve volné vodě nad hloubkou přes 18 m."},
	{id = "l_gosau", d = "siven_alpsky", n = "Rubín z Gosau", r = "hallstatt", v = "Vorderer Gosausee", kg = 6.8, hl = [30, 80], cas = "", na = ["nymfa", "trpytka", "guma"], t = "Vorderer Gosausee, hluboká voda přes 30 m, drobná nástraha u dna."},
	{id = "l_eiger", d = "mnik", n = "Stařec z Thunu", r = "eiger", v = "Thunersee", kg = 7.6, hl = [40, 200], cas = "noc", na = ["rybicka", "zizala"], t = "Thunersee v noci, rybička nebo žížala na dně hlubším než 40 m."},
	{id = "l_brienz", d = "stika", n = "Tyrkysová štika", r = "eiger", v = "Brienzersee", kg = 22.4, hl = [2, 14], cas = "šero", na = ["wobler", "guma", "rybicka"], t = "Brienzersee za šera, mělčina s rostlinami, velký wobler, guma nebo rybička."},
	{id = "l_glockner", d = "siven_obrovsky", n = "Ledový král", r = "glockner", v = "Wasserfallboden", kg = 21.5, hl = [35, 110], cas = "", na = ["guma", "plandavka", "pilker"], t = "Wasserfallboden, hloubka přes 35 m u stěny přehrady nebo srázu."},
	{id = "l_yosemite", d = "pstruh_zlaty", n = "Zlatý drahokam", r = "yosemite", v = "", kg = 3.0, hl = [0.5, 8], cas = "šero", na = ["muska", "nymfa"], t = "Jezera Sierry Nevady za svítání nebo soumraku, muška v mělké vodě."},
	{id = "l_fitzroy", d = "cavyca", n = "Bílý vítr", r = "fitzroy", v = "", kg = 41.0, hl = [10, 60], cas = "", na = ["plandavka", "wobler"], t = "Největší jezera pod Fitz Royem, vláčení nad hloubkou přes 10 m."},
	{id = "l_geiranger", d = "halibut", n = "Osmá sestra", r = "geiranger", v = "Geirangerfjorden", kg = 196.0, hl = [40, 200], cas = "", na = ["rybicka", "guma"], t = "Geirangerfjorden, písčité nebo bahnité dno v hloubce 40 až 200 m, velká rybička nebo guma."},
	{id = "l_newyork", d = "jeseter", n = "Hudsonův kapitán", r = "newyork", v = "Řeka Hudson", kg = 152.0, hl = [8, 25], cas = "noc", na = ["zizala", "rybicka"], t = "Řeka Hudson v noci, žížala na bahnitém dně."},
	{id = "l_dubaj", d = "kanic", n = "Perla zálivu", r = "dubaj", v = "", kg = 86.0, hl = [12, 30], cas = "", na = ["rybicka", "chobotnice"], t = "Perský záliv, kameny v hloubce přes 12 m, rybička nebo chobotnice u dna."},
]
static func legenda(id: String) -> Dictionary:
	for l: Dictionary in LEGENDY: if l.id == id: return l
	return {}

## Doba dne podle výšky slunce: [šero, den, noc]
static func doba(w: World) -> int:
	if w.moon: return 2 # world.night znamená jen rozsvícená města
	return 0 if w.sun_dir.y < sin(deg_to_rad(14.0)) else 1
const DOBY := ["šero", "den", "noc"]

## Hmotnost: většinou kolem obvyklé, výjimečně velmi velká
static func vaha(id: String, rng: RandomNumberGenerator, stesti := 0.0) -> float:
	var k: Array = DB[id].kg
	var s := exp(rng.randfn(0.0, 0.42) + stesti * 0.35) * 0.85
	if rng.randf() < 0.035 + stesti * 0.05: s = lerpf(float(k[1]), float(k[2]) * 0.92, pow(rng.randf(), 1.9)) / float(k[0])
	return clampf(float(k[0]) * s, float(k[0]) * 0.22, float(k[2]))

## Délka v cm z hmotnosti (tělesná kondice podle stavby)
const KOND := {uhor = 0.17, barakuda = 0.55, stika = 0.75, mnik = 0.8, mnikovec = 0.7, plachetnik = 0.42, jeseter = 0.62, makrela_kralovska = 0.68, zlak = 0.72, kapr = 1.75, lin = 1.6, kanic = 1.6, halibut = 1.25, platys = 1.15, platys_letni = 1.2, okounik = 1.55, okoun = 1.35, kranas = 1.65, kobie = 0.85, ostroun = 1.8, cisar = 1.5}
static func delka(id: String, kg: float) -> float: return pow(kg * 1e5 / float(KOND.get(id, 1.08)), 1.0 / 3.0)

## Síla tahu v kg
static func tah(id: String, kg: float) -> float: return 1.45 * float(DB[id].sila) * pow(kg, 0.60)

const TRIDY := ["malá", "běžná", "velká", "trofejní", "výjimečná"]
static func trida(id: String, kg: float) -> int:
	var k: Array = DB[id].kg
	if kg >= float(k[2]) * 0.72: return 4
	if kg >= float(k[1]): return 3
	if kg >= lerpf(k[0], k[1], 0.32): return 2
	return 1 if kg >= float(k[0]) * 0.55 else 0

static func cena(id: String, kg: float) -> int:
	return int(round(float(DB[id].c) * pow(kg, 0.82) * [0.7, 1.0, 1.15, 1.5, 2.2][trida(id, kg)]))
static func zkus(id: String, kg: float) -> int:
	var d: Dictionary = DB[id]
	return int(round(12.0 * pow(kg / float(d.kg[0]), 0.5) * (1.0 + 0.55 / sqrt(float(d.vz))) * [0.6, 1.0, 1.5, 2.5, 4.0][trida(id, kg)]))

static func kg_text(kg: float) -> String:
	if kg < 1.0: return "%d g" % int(kg * 1000.0)
	return ("%.2f kg" % kg if kg < 10.0 else "%.1f kg" % kg).replace(".", ",")
