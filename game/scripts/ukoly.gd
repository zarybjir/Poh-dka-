class_name Ukoly
## Karta úkolu: co se má právě teď udělat a proč. Obrázky říkají totéž beze slov (čím › s čím › co se tím stane).
## Klíč = úroveň a krok z Vodic.KROKY, "" = kam se jde, když žádný úkol není na řadě. [obrázky z ui/ikony, co udělat, proč]
const MUZIKANT := ["stetec pernicek nota", "Přestřihni kapele nitky", "Volní muzikanti zase zahrají."]
const U := {
	"u11": {"": ["dort", "Po cestě na oslavu k ježibabě", ""],
		"d1": ["bedna deska brana", "Zatlač bednu na desku s hvězdou", "Perníček je lehký. Bedna je těžší."],
		"zajic": ["mrkev zajic", "Přines zajícovi mrkev", "Je to jeho dárek na oslavu. Leží na skále."],
		"most": ["pismeno_M kost_velka mostek_kamenny", "Přines písmeno M ke kosti", "Ze slova KOST bude MOST a hosté přejdou."],
		"boss": ["velka_kanka stetec darecek", "Vezmi kaňce dárky", "Počkej, až se zadýchá, a mávni na ni štětcem."]},
	"u12": {"": ["dort", "Po cestě na oslavu k ježibabě", ""],
		"n1": ["kalisek houba_pruzna", "Naber červenou a vybarvi houbu", "Červená houba pruží. Vyskočíš z ní nahoru."],
		"n2": ["tvar_jablko houba_pruzna", "Vybarvi červenou i druhou houbu", "Vyskočíš z ní zase o kus výš."],
		"mel": ["houba_zvuk nota brana", "Zahraj na houby písničku", "Poslechni si ji u not. Pak se otevře brána."],
		"@bedna": ["bedna tvar_kapka", "Zatlač bednu do vody", "Přes plovoucí bednu se dá přeskočit."],
		"?had": ["sova", "Promluv se sovou", "Má hádanku a nemůže ji přečíst."],
		"had": ["sova klubko brana", "Jdi po nitce, kterou drží sova", "Na jejím konci je odpověď na hádanku."],
		"n3": ["tvar_jablko houba_pruzna", "Vybarvi houbu červenou", "Cesta pokračuje nahoře."],
		"kosa": ["pismeno_K rosa kosa", "Přines písmeno K ke slovu ROSA", "Bude z ní KOSA a ta poseká trní."],
		"mu1": MUZIKANT, "mu2": MUZIKANT, "mu3": MUZIKANT},
	"u13": {"": ["dort", "Po cestě na oslavu k ježibabě", ""],
		"bab": ["pernicek chaloupka_pernik", "Doveď Perníčka domů", "Nic nevidí a jde za zvukem. Skoč, ať tě slyší."],
		"dl": ["dlazdice_hvezda brana", "Projdi po všech dlaždicích", "Bude z nich barevný koberec pro hosty."],
		"jezi": ["jezibaba", "Zeptej se ježibaby, co se stalo", "Oslava ještě nezačala."],
		"boss": ["velka_kanka stetec", "Zažeň Velkou kaňku", "Stojí v cestě na oslavu."],
		"volna": ["stetec jezibaba", "Přestřihni ježibabě nitky", "Drží ji u trouby a nepustí ji na oslavu."],
		"svicky": ["stetec svicka dort", "Zapal svíčky na dortu", "Mávni na ně štětcem. Všichni hosté čekají."]},
	"u21": {"": ["dusicka", "Po proudu za ztracenými hlasy", ""],
		"zaba": ["tvar_kapka tvar_hvezda zaba", "Vybarvi žábu zelenou", "Zelená vznikne z modré a žluté."],
		"gz": ["tvar_kapka gejzir", "Vybarvi náčrt modrou", "Vytryskne z něj voda a vynese tě nahoru."],
		"st": ["tvar_list kvetina", "Vybarvi květinu zelenou", "Vyroste z ní schodiště."],
		"k1": ["ozubene_kolo_l mlyn", "Dokutálej velké kolo ke mlýnu", "Chybí mu tři kola, bez nich se netočí."],
		"k2": ["ozubene_kolo_m mlyn", "Přines ke mlýnu prostřední kolo", "Nasaď ho na hřídel stejné velikosti."],
		"k3": ["ozubene_kolo_s mlyn", "Přines ke mlýnu malé kolo", "Nasaď ho na hřídel stejné velikosti."],
		"sbor21": ["velka_kanka stetec dusicka", "Vezmi kaňkám žabí hlasy", "Každá zahnaná kaňka jeden hlas pustí."]},
	"u22": {"": ["dusicka", "Po proudu za ztracenými hlasy", ""],
		"d1": ["tvar_list dvere_barevne", "Vybarvi dveře zelenou", "Zelená vznikne z modré a žluté."],
		"mys": ["bedna mysak", "Pusť myšáka ven", "Chyť bednu, za kterou je zavřený, a táhni ji k sobě."],
		"kal": ["kalamar stetec", "Namoč štětec do kalamáře", "Nakreslíš si cestu přes vodu."],
		"@vor": ["vor", "Nastup na vor", "Převeze tě přes vodu k vlkovi."],
		"vlak": ["pismeno_A vlk vlak", "Přines písmeno A k vlkovi", "Ze slova VLK bude VLAK."],
		"jizda": ["vlak", "Nastup do vlaku", "Nízké větve přeskoč, pod vysokými se skrč."],
		"skor": ["hrnicek dusicka", "Najdi hlas pod pokličkou", "Sleduj hrneček a pak na něj mávni štětcem."],
		"skat": ["mysak brana", "Zahraj si škatulata", "Až hudba ztichne, stoupni si na volné kolo."],
		"gz": ["tvar_kapka gejzir", "Vybarvi náčrt modrou", "Voda tě vynese nahoru."]},
	"u23": {"": ["brcal", "Na dvůr za vodníkem Brčálem", ""],
		"mel": ["zvonek nota brana", "Zahraj ukolébavku po žábě", "Bránu otevře písnička."],
		"zab": ["kaminky most_drevo", "Hoď kamínek po hladině", "Mačkej, když se dotkne vody. Pak se objeví most."],
		"zb": ["zaba", "Zeptej se žabky, co hledá", ""],
		"had": ["tecka brana", "Najdi schovanou tečku", "Kruh pod nohama ukazuje samá voda, přihořívá, hoří."],
		"boss": ["brcal stetec dusicka", "Odpal bubliny zpátky na vodníka", "Každý zásah vypustí jeden hlas z hrnečku."],
		"zahrano": ["hrnicek nota brcal", "Zahraj vodníkovi ukolébavku", "Žabka předzpívá, zopakuj to na hrnečky."],
		"kam1": ["stetec nitka", "Přestřihni nitky kamarádovi", ""]},
	"u31": {"": ["lucerna", "Tmou pod horu", ""],
		"lampy": ["permonik stetec lucerna", "Rozsviť permoníčkům lampičky", "Ve tmě je poznáš podle očí."],
		"pm": ["permonik lucerna", "Promluv s permoníkem", "Zhasla mu lucerna."],
		"so": ["lucerna podstavec brana", "Dones lucernu na podstavec", "Její světlo ukazuje schované kameny."],
		"op": ["obrys brana", "Zahraj si na opičky", "Opakuj, co dělá stín na skále."],
		"nora": ["pismeno_N skala_1 skala_tunel", "Přines písmeno N ke skále", "Ze slova HORA bude NORA a tou se projde."]},
	"u32": {"": ["krystal_maly", "Rozsvítit křišťálový sál", ""],
		"boss": ["krystal_maly stetec velka_kanka", "Nalákej Zhasínače na krystal", "Když na něm sedí, mávni na něj štětcem."],
		"k1": ["zrcadlo krystal_maly brana", "Otoč zrcadlo na krystal", "Rozsvícený krystal otevře bránu."],
		"k2": ["motyl krystal_maly brana", "Doveď světlem motýly ke krystalu", "Letí za prasátkem ze zrcátka."],
		"k3": ["zrcadlo krystal_maly brana", "Obarvi zrcadla", "Krystal chce světlo stejné barvy."],
		"ob": ["tvar_oblacek", "Vybarvi obláček fialovou", "Převeze tě přes propast."]},
	"u33": {"": ["skvarek", "K dračímu hnízdu", ""],
		"o1": ["tvar_plamen ohniste brana", "Zapal ohniště oranžovou", "Bránu otevřou všechna ohniště."],
		"o2": ["tvar_plamen ohniste brana", "Zapal i druhé ohniště", "Bránu otevřou všechna ohniště."],
		"o3": ["tvar_plamen ohniste brana", "Zapal i třetí ohniště", "Bránu otevřou všechna ohniště."],
		"pm": ["permonik", "Promluv s permoníkem", "Hlídá cestu k hnízdu."],
		"had": ["permonik brana", "Vyhraj kámen, nůžky, papír", "Vítěze pustí permoník dál."],
		"boss": ["krystal_maly skvarek", "Hoď krystal po drakovi", "Shoří mu nitky a uklidní se."],
		"duha": ["stetec tvar_hvezda skvarek", "Seškrábni tmu ze skal", "Z každé vyletí kus světla pro draka."],
		"rak": ["stetec pismeno_D skvarek", "Sraz ze slova DRAK písmeno D", "Zbude z něj RAK a ten už nikoho nestraší."]},
	"u41": {"": ["snehulak", "Zasněženou plání k paláci", ""],
		"ohrivarna": ["stetec kotatko ohniste", "Vyhrab zvířátka ze sněhu", "Oheň je zahřeje a s každým povyroste."],
		"?sn": ["snehulak", "Zeptej se sněhuláka, co se stalo", "Je zavřený v ledu."],
		"ledsn": ["tvar_plamen bedna snehulak", "Obarvi bednu oranžovou", "Přistrč ji k ledu. Hřeje a led roztaje."],
		"sn": ["snehulak klic", "Promluv se sněhulákem", "Má klíč od brány."],
		"o1": ["tvar_plamen ohniste brana", "Zapal ohniště oranžovou", "Roztaví ledovou stěnu."],
		"med": ["pismeno_M stena_led med_hrnec", "Přines písmeno M k ledu", "Ze slova LED bude MED."]},
	"u42": {"": ["rampouch", "Klouzavým labyrintem k paláci", ""],
		"stavba": ["koule_snih snehulak brana", "Postav sněhuláka", "Kutálej kouli, dokud nevyroste, a pak do kruhu."],
		"d1": ["bedna__led deska brana", "Dostaň ledovou kostku na desku", "Klouže, dokud do něčeho nenarazí."],
		"brus": ["tecka rybicka", "Projeď na ledě všechny tečky", "Smazaný obrázek ožije."],
		"jez": ["jablko jezek", "Vybarvi ježkovi tři jablka", "Červené, žluté a zelené."],
		"st": ["tvar_list kvetina", "Vybarvi květinu zelenou", "Vyroste z ní schodiště."],
		"g1": ["obrys deska brana", "Obkresli se a nech obrys na desce", "Bránu drží jen ten, kdo stojí na desce."],
		"g3": ["bedna deska brana", "Zatlač bednu na desku", "Tuhle bránu otevřou dvě desky najednou."],
		"g2": ["obrys deska brana", "Nech obrys stát i na druhé desce", "Bránu drží jen ten, kdo stojí na desce."],
		"vel": ["pismeno_VEL rybicka velryba", "Přines kousek VEL k rybě", "Ze slova RYBA bude VELRYBA."],
		"plavba": ["velryba", "Nastup velrybě na záda", "Převeze vás přes vodu."]},
	"u43": {"": ["rampouch", "Ke králi Rampouchovi", ""],
		"o1": ["stetec ohniste brana", "Vrať barvy, kam patří", "Oranžová ohniště roztaví led."],
		"o2": ["stetec ohniste brana", "Vrať barvy, kam patří", "Oranžová ohniště roztaví led."],
		"?pr": ["princezna", "Promluv s princeznou", "Ztratila korunku."],
		"kou": ["koule_snih snehulak koruna", "Tref sněhuláka s teplou korunkou", "Stoupá z ní pára."],
		"pr": ["koruna princezna brana", "Přines princezně její korunku", "Umí otevřít bránu."],
		"boss": ["tvar_plamen rampouch", "Zahřej krále oranžovou", "Počkej, až narazí do zdi a zatočí se mu hlava."],
		"taje": ["stetec med_hrnec rampouch", "Rozbij led a pusť kamarády ke králi", "Každý mu nese něco teplého."],
		"kam2": ["stetec nitka", "Přestřihni nitky kamarádovi", ""]},
	"u51": {"": ["hrad", "Knihovnou za Kaňkalem", ""],
		"vzpo": ["otaznik jezibaba skvarek", "Vzpomeň si, kdo to je", "Koho si pamatujeme, toho nejde vygumovat."],
		"hon": ["pismeno_L pismeno_E pismeno_S brana", "Chyť písmenka a slož slovo", "Složené slovo otevře bránu."],
		"v1": ["tvar_oblacek dvere_barevne", "Vybarvi dveře fialovou", "Vznikne z červené a modré."],
		"?had": ["sova", "Promluv se sovou", "Zná hru, která otevře bránu."],
		"cap": ["sova brana", "Dotkni se barvy, kterou volá sova", "Hra Čáp ztratil čepičku otevře bránu."],
		"had": ["sova", "Promluv se sovou", ""],
		"z1": ["dvere_barevne", "Vyber si dveře", "Vypravěč lže. Zkus opak toho, co říká."],
		"z2": ["dvere_barevne", "Vyber si dveře", "Vypravěč lže. Zkus opak toho, co říká."],
		"z3": ["dvere_barevne", "Vyber si dveře", "Vypravěč lže. Zkus opak toho, co říká."],
		"hrad": ["pismeno_R had_velky hrad", "Přines písmeno R k hadovi", "Ze slova HAD bude HRAD."]},
	"u52": {"": ["tvar_mesic", "Nahoru na věž s hodinami", ""],
		"volba": ["velryba dracek vlak", "Vyber, kdo vás odveze dál", "Správná je každá odpověď."],
		"gz": ["tvar_kapka gejzir", "Vybarvi náčrt modrou", "Voda tě vynese do prvního patra."],
		"p": ["zvonek", "Zazvoň na zvon a zastav houpačky", "Počkej, až budou v řadě."],
		"kuk": ["hodiny_velke brana", "Nastav hodiny podle kukačky", "Spočítej, kolikrát zakuká."],
		"st": ["tvar_kapka kvetina", "Přidej květině modrou", "Žlutá a modrá dají zelenou, a ta roste."],
		"ob": ["tvar_jablko tvar_oblacek", "Přebarvi náčrt na fialovo", "Vezmi z něj žlutou a přidej červenou."],
		"noc1": ["pismeno_O tvar_mesic", "Dej do slova NIC písmeno O", "Bude z něj NOC a rozsvítí se hvězdy."],
		"@hodiny": ["hodiny_velke tvar_mesic", "Zatáhni za ručičku hodin", "Přepnou den a noc a cesta se ukáže."]},
	"u53": {"": ["kankal", "K inkoustovému trůnu", ""],
		"kal1": ["kalamar stetec", "Namoč štětec do kalamáře", "Nakreslíš si cestu nad propastí."],
		"kal2": ["kalamar stetec", "Znovu namoč štětec", "Další kalamář je na cestu přes druhou díru."],
		"mel": ["zvonek nota brana", "Zahraj písničku po žábě", "Je to první ze tří pečetí na bráně."],
		"dl": ["tvar_hvezda brana", "Doveď loutku na hvězdu", "Loutka dělá všechno po tobě. Druhá pečeť."],
		"ko": ["koruna podstavec brana", "Dej korunu na podstavec", "Třetí pečeť na bráně."],
		"p1": ["tvar_hvezda most_drevo", "Vybarvi most žlutou", "Žlutá svítí a dá se po ní přejít."],
		"boss": ["stetec kankal", "Přestřihni Kaňkalovi nitky", "Vyber barvu, kterou má nad hlavou."],
		"ruce": ["stetec nitka", "Přetrhni nitky obří ruky", "Když uvízne v zemi, mávni na ni."],
		"ne0": ["pismeno_N podstavec", "Dej písmeno N na podstavec", "Z KONEC bude NEKONEC."],
		"ne1": ["pismeno_E podstavec", "Dej písmeno E na podstavec", "Z KONEC bude NEKONEC."]}}
## [obrázky, co, proč] pro krok k, nebo prázdné pole.
static func data(id: String, k: String) -> Array: return U.get(id, {}).get(k, [])
## Totéž podle toho, jak to v úrovni právě vypadá: jiné pravidlo na vyšší obtížnosti, rozdělané kreslení, konec úkolů.
static func ted(L: Level, k: String) -> Array:
	var u := data(L.id, k); var kr: Array = L.kroky().filter(func(q): return q[0] != "?" and q[0] != "@")
	if k == "": return ["knizka", "Dál po cestě k další stránce", ""] if u and kr and L.get_flag(kr[-1]) and L.id != "u52" else u
	var v := L.vod._vec(k)
	if v is Kalamar and not v._zb.is_empty(): return [u[0], "Běž po čárkách na druhou stranu", "Inkoust ti kreslí cestu pod nohama."]
	if v is StavbaSnehulaka and v.zacalo() and v.ks and not v.ks[-1].dost(): return [u[0], "Kutálej sněhovou kouli, ať vyroste", "Pak patří do zlatého kruhu."]
	if v is Muzikant and not v.visi or (v is ZabiSbor or v is Skorapky or v is Lampicky or v is Ohrivarna or v is StavbaSnehulaka or v is Vzpominka or v is VolbaCesty) and not v.zacalo() or k == "boss" and L.enemies.any(func(e): return is_instance_valid(e) and (e is KankaZlodejka or e is KankaZhasinac) and not e.visible): return data(L.id, "")      # závěr stránky ještě nezačal, úkol se neprozrazuje
	if v is Npc and v.ceka: return ["stetec " + str(v.p.model), "Dokresli, co chybí", "Promluv s tím, kdo má nad hlavou vykřičník."]
	if v is Policko and v.one(): return [u[0], "Projdi všechny dlaždice jedním tahem", "Začni na té se šipkou a na žádnou nešlapej dvakrát."]
	if v is Honicka: return [" ".join(Array(str(v.p.slovo).split("")).map(func(c): return "pismeno_" + c) + ["brana"]), u[1], u[2]]
	if v is DvereLez and not L.things.any(func(q): return is_instance_valid(q) and q is DvereLez and q.get_meta("rada", false)): return [u[0], u[1], "Poslechni si, co říká Vypravěč."]
	return u
static func obr(n: String) -> Texture2D: var f := "res://ui/ikony/%s.png" % n; return load(f) if ResourceLoader.exists(f) else null
## Obrázek věci, která něco otevírá. Visí nad bránou, aby bylo vidět, co ji otevře.
static func ikona(v: Vec) -> String:
	if v is Deska: return "deska"
	if v is Melodie: return "nota"
	if v is Policko: return "dlazdice_hvezda"
	if v is SlepaBaba: return "pernicek"
	if v is Npc: return v.p.model
	if v is Krystal: return "krystal_maly"
	if v is Sokl: return v.p.chce
	if v is Skatulata: return "mysak"
	if v is KamenNuzky: return "permonik"
	if v is Capicka: return "sova"
	if v is Honicka: return "pismeno_" + str(v.p.slovo)[0]
	if v is Slovo:      # bránu neotevře písmeno, ale věc, která ze slova vznikne; písmeno by vedle slova vypadalo jako jeho součást
		var o := str(v.p.get("model_do", "")); return o if obr(o) else "pismeno_" + str(v.klic()).trim_prefix("pismeno_")
	return ""
