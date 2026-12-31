class_name Missions
## Oblasti, mise a trasy. Souřadnice jsou v metrech od středu oblasti (x východ, z jih), třetí číslo je výška nad terénem.

const REGIONS := {
	"hallstatt": {name = "Hallstatt a Dachstein", winter = 0.0, music = "flight_alps", start = [1900, -7400, 420, 175]},
	"glockner": {name = "Großglockner", winter = 1.0, music = "flight_winter", start = [2600, 1900, 700, 305]},
	"geiranger": {name = "Geirangerfjord", winter = 0.0, music = "flight_fjord", start = [-1300, -9500, 450, 178]},
	"eiger": {name = "Eiger a Lauterbrunnen", winter = 0.0, music = "flight_alps", start = [-5200, -5000, 480, 176]},
	"zion": {name = "Kaňon Zion", winter = 0.0, music = "flight_fjord", start = [-1900, 8000, 330, 25]},
	"yosemite": {name = "Yosemite a El Capitan", winter = 0.0, music = "flight_alps", start = [-8300, 2850, 420, 78]},
	"fitzroy": {name = "Fitz Roy a Cerro Torre", winter = 0.0, music = "flight_winter", start = [8300, 5700, 480, 303]},
	"newyork": {name = "New York", winter = 0.0, music = "race", start = [-3900, 7600, 260, 38]},
	"dubaj": {name = "Dubaj", winter = 0.0, music = "flight_fjord", start = [7600, -9000, 260, 222]},
}
const WX := {"jasno": "Jasno", "polojasno": "Polojasno", "kupy": "Vysoké kupy", "moře": "Moře mraků", "inverze": "Inverze", "opar": "Opar", "zataženo": "Zataženo", "bouře": "Bouře", "sněžení": "Sněžení", "déšť": "Déšť", "protrhané": "Po bouři"}

# --- trasy ---
const LAKE_VALLEY := [[700, -10300, 170], [1100, -8500, 60], [2400, -6700, 45], [1900, -4600, 40], [2500, -2900, 60], [4200, -3000, 90], [6200, -3300, 110], [6750, -4800, 120], [6500, -6600, 130], [8000, -7500, 110], [10100, -8000, 110]]
const LAKE_LOOP := [[1150, -8300, 45], [2350, -6900, 32], [2650, -5600, 28], [1900, -4500, 28], [1950, -3300, 26], [2700, -2500, 34], [3000, -3000, 40], [2150, -3900, 30], [2350, -5300, 34], [1850, -6600, 45], [1000, -7900, 50]]
# absolutní výšky: kruhy se střídají nad hladinou mraků a uvnitř vrstvy
const MRAKY := [[700, -10300, 2150, 1], [1000, -9100, 1950, 1], [1500, -7900, 1600, 1], [2300, -6700, 1450, 1], [2250, -5600, 1750, 1], [2050, -4600, 2100, 1], [2600, -3100, 1750, 1], [4300, -2950, 1500, 1], [5700, -3200, 1850, 1], [6800, -4300, 2050, 1], [6650, -5600, 1700, 1], [6700, -6600, 1550, 1], [8000, -7500, 1850, 1], [10100, -8000, 2150, 1]]
const DACHSTEIN := [[2300, -5200, 220], [1500, -2300, 190], [500, -200, 140], [-600, 2100, 110], [-900, 4100, 80], [-700, 5700, 80], [-150, 7000, 80], [-900, 8300, 260], [-3300, 7400, 230], [-5400, 6900, 160], [-6400, 5600, 170], [-6000, 3500, 150], [-6300, 2700, 80], [-7800, 1300, 80], [-9100, 300, 60], [-9000, -2200, 130]]
const GOSAU := [[-8600, -4300, 140], [-8950, -2200, 90], [-9700, -500, 80], [-9000, 400, 45], [-7700, 1500, 70], [-6100, 3000, 60], [-5300, 4300, 120], [-3300, 4900, 120], [-1300, 4600, 80], [300, 2600, 130], [500, 0, 150], [1900, -2400, 120], [2100, -4300, 60]]
const PASTERZE := [[4700, 4100, 170], [3300, 2700, 110], [1900, 1700, 80], [600, 700, 70], [-900, -400, 70], [-2100, -1700, 70], [-2700, -3000, 80], [-2300, -4300, 90], [-1900, -5700, 100], [-1100, -7100, 70], [100, -8300, 60], [100, -10200, 60], [-100, -11600, 80]]
const FUSCHER := [[7600, -11200, 160], [6900, -9200, 100], [6300, -7200, 80], [5600, -5200, 70], [5000, -3600, 90], [5200, -1900, 120], [5600, -200, 110], [6900, 1400, 110], [7300, 3200, 100], [6900, 4700, 100], [8300, 5600, 90], [9900, 6600, 80], [10700, 8200, 80]]
const TAUERN := [[-7300, -11000, 150], [-7200, -9300, 110], [-6900, -7600, 110], [-5800, -7100, 70], [-5900, -5700, 60], [-6700, -4300, 80], [-6700, -2900, 80], [-7200, -1200, 80], [-7300, 700, 80], [-7100, 2700, 70], [-7300, 4700, 80], [-6900, 6800, 90], [-6300, 8600, 90], [-6200, 10600, 90]]
const FJORD := [[-1500, -10800, 60], [-1250, -8200, 40], [-1100, -5400, 40], [-2400, -3500, 40], [-4300, -1700, 40], [-5200, 500, 40], [-4300, 2500, 40], [-2600, 3600, 40], [-800, 4400, 35], [1200, 4100, 35], [2700, 3000, 35], [3500, 1600, 35], [5000, 1150, 35], [6700, 1800, 40], [7500, 2900, 50]]
const EIDSDAL := [[5400, -11200, 130], [5000, -9300, 80], [5200, -7500, 60], [5400, -6000, 45], [6200, -4500, 55], [6700, -2700, 70], [6900, -1000, 80], [6300, 700, 120], [4700, 1200, 40], [3400, 1700, 35], [2700, 3000, 35], [1100, 4100, 35], [-900, 4450, 35], [-2700, 3500, 35], [-4700, 2300, 40], [-6500, 2400, 45], [-7900, 3600, 60]]
# okruh kolem masivu Fitz Roy: od městečka El Chaltén k ledovci Torre, přes sedlo Paso del Cuadrado a pod východní stěnou zpět
const VEZE := [[8300, 5600, 200], [5600, 4700, 150], [2800, 4300, 120], [300, 4100, 110], [-1200, 3500, 110], [-2400, 3000, 110], [-3300, 2450, 110], [-3950, 1800, 110], [-4250, 900, 120], [-4300, 0, 180], [-4400, -800, 300], [-4350, -1600, 220], [-4250, -2250, 150], [-3850, -2950, 150], [-3300, -3500, 160], [-2470, -3950, 160], [-1300, -3400, 200], [-300, -2500, 180], [500, -1600, 160], [1050, -700, 120], [2600, 600, 120], [5000, 2200, 90], [7600, 4400, 140]]

const CAMPAIGN := [
	{id = "kruhy", name = "Kruhy nad jezerem", region = "hallstatt", brief = "rings_alps", weather = "polojasno", sun_elev = 34.0, sun_az = 150.0, music = "flight_alps", weapons = false,
		desc = "Trať z osmnácti kruhů vede podél Hallstattského jezera a údolím Obertraunu. Zlaté kruhy jsou menší a doplňují posílení výkonu.", medals = [0, 5200, 8200],
		phases = [{t = "rings", text = "Průlet všemi kruhy", count = 18, route = LAKE_VALLEY, limit = 300.0, max_miss = 5}]},
	{id = "prvni", name = "První střetnutí", region = "hallstatt", brief = "first_fight", weather = "jasno", sun_elev = 42.0, sun_az = 200.0, music = "combat_1", skill = 0.2, start = [1500, -9500, 700, 170],
		desc = "V prostoru jezera se objevily průzkumné letouny protivníka. Úkolem je všechny sestřelit.", medals = [0, 2600, 4200],
		phases = [{t = "kill", text = "Sestřelení průzkumných letounů", waves = [[{type = "scout", n = 2}], [{type = "scout", n = 3, dist = 3400.0}], [{type = "scout", n = 3, dist = 3800.0}]]}]},
	{id = "prejezd", name = "Přes Dachstein", region = "hallstatt", brief = "crossing", weather = "polojasno", sun_elev = 28.0, sun_az = 215.0, music = "flight_alps", weapons = false,
		desc = "Trasa stoupá od jezera přes ledovec a sedlo Hunerscharte na jižní stranu a vrací se průsmykem ke Gosauským jezerům. Osluněné svahy vytvářejí stoupavé proudy.", medals = [0, 7600, 11500],
		phases = [{t = "rings", text = "Přelet hlavního hřebene", count = 24, route = DACHSTEIN, limit = 480.0, max_miss = 7}]},
	{id = "zion", name = "Kaňon Zion", region = "zion", weather = "jasno", sun_elev = 27.0, sun_az = 118.0, music = "flight_fjord", weapons = false,
		desc = "Trať sleduje řeku Virgin mezi pískovcovými stěnami vysokými přes 800 metrů a končí u skalního amfiteátru Temple of Sinawava.", medals = [0, 7000, 10500],
		phases = [{t = "rings", text = "Průlet kaňonem", count = 24, route = "zion_canyon", agl = 55.0, limit = 330.0, max_miss = 7}]},
	{id = "show", name = "Letecký den", region = "hallstatt", brief = "aerobatics", weather = "jasno", sun_elev = 38.0, sun_az = 235.0, music = "flight_alps", weapons = false, start = [2300, -7800, 800, 175],
		desc = "Diváci sledují program z břehu a z lodí. Za různé prvky roste násobek bodů, opakování ho nezvyšuje.", medals = [0, 7000, 13000],
		phases = [{t = "tricks", text = "Předvedení povinných prvků", need = {loop = 1, roll = 1, immel = 1}, limit = 150.0}, {t = "tricks", text = "Volná sestava", points = 5000, limit = 170.0}]},
	{id = "zavod_jezero", name = "Závod na jezeře", region = "hallstatt", brief = "race_lake", weather = "opar", sun_elev = 14.0, sun_az = 105.0, music = "race", weapons = false, medal_by = "place", medals = [3, 2, 1],
		desc = "Dva okruhy nízko nad hladinou proti třem soupeřům. Vynechaný kruh dává soupeřům náskok.",
		phases = [{t = "rings", text = "Dva okruhy kolem jezera", count = 14, laps = 2, closed = true, route = LAKE_LOOP, start = 900.0, rivals = 3, pace = 0.80}]},
	{id = "doprovod", name = "Doprovod přes Taury", region = "glockner", brief = "escort", weather = "polojasno", sun_elev = 24.0, sun_az = 165.0, music = "combat_1", skill = 0.35, start = [7900, -11300, 900, 200],
		desc = "Dopravní letoun míří z Fuschského údolí přes Hochtor na jih. Protivník se ho pokusí zastavit.", medals = [0, 3800, 6200],
		phases = [{t = "escort", text = "Ochrana dopravního letounu", route = [[7400, -10600, 700], [5800, -5600, 750], [5200, -1000, 520], [6900, 3400, 600], [9900, 6900, 800]],
			waves = [[{type = "scout", n = 2, time = 14.0, target = "escort"}], [{type = "fighter", n = 2, time = 75.0, target = "escort"}], [{type = "scout", n = 2, time = 140.0, target = "escort"}, {type = "fighter", n = 1, time = 140.0}], [{type = "fighter", n = 2, time = 205.0, target = "escort"}]]}]},
	{id = "lauterbrunnen", name = "Údolí vodopádů", region = "eiger", weather = "polojasno", sun_elev = 24.0, sun_az = 122.0, music = "flight_alps", weapons = false,
		desc = "Let údolím Lauterbrunnen mezi svislými stěnami a kolem vodopádu Staubbach až do závěru pod Jungfrau.", medals = [0, 7600, 11500],
		phases = [{t = "rings", text = "Průlet údolím Lauterbrunnen", count = 26, route = "lauterbrunnen", agl = 65.0, weave = 90.0, limit = 360.0, max_miss = 7}]},
	{id = "ledovec", name = "Nad ledovcem Pasterze", region = "glockner", brief = "glacier_rings", weather = "jasno", sun_elev = 17.0, sun_az = 140.0, music = "flight_winter", weapons = false, 
		desc = "Trať stoupá údolím k největšímu rakouskému ledovci, překračuje Riffltor a klesá k přehradám nad Kaprunem.", medals = [0, 6800, 10500],
		phases = [{t = "rings", text = "Průlet kruhy nad ledovcem", count = 22, route = PASTERZE, limit = 330.0, max_miss = 6}]},
	{id = "souteska", name = "Děla ve fjordu", region = "geiranger", brief = "flak_gorge", weather = "zataženo", sun_elev = 26.0, sun_az = 200.0, music = "combat_2", skill = 0.4, start = [-5000, -900, 330, 185],
		desc = "Na březích fjordu stojí protiletadlová děla a radary. Nízký let mezi stěnami ztěžuje obraně zaměření.", medals = [0, 4000, 6500],
		phases = [{t = "kill", text = "Zničení děl u vjezdu do fjordu", waves = [[{type = "flak", n = 3, at = [[-4300, 1750], [-5900, 2650], [-3300, 3850]]}, {type = "radar", n = 1, at = [[-7700, 5000]]}]]},
			{t = "kill", text = "Zničení postavení na východě", waves = [[{type = "flak", n = 3, at = [[-1200, 5100], [2700, 4100], [3800, 2100]]}, {type = "sam", n = 1, at = [[8400, 3900]]}, {type = "scout", n = 2}]]}]},
	{id = "slalom", name = "Slalom ve fjordu", region = "geiranger", brief = "fjord_slalom", weather = "opar", sun_elev = 9.0, sun_az = 285.0, music = "flight_fjord", weapons = false,
		desc = "Kruhy se střídají u obou stěn fjordu, několik desítek metrů nad hladinou. Trasa míjí vodopád Sedm sester.", medals = [0, 7800, 12000],
		phases = [{t = "rings", text = "Slalom mezi stěnami fjordu", count = 26, route = FJORD, weave = 210.0, limit = 330.0, max_miss = 7}]},
	{id = "bombardery", name = "Ochrana přehrady", region = "glockner", brief = "bombers", weather = "polojasno", sun_elev = 30.0, sun_az = 195.0, music = "combat_1", skill = 0.5, start = [-1500, -6600, 1500, 200],
		desc = "Svaz bombardérů letí od jihu k přehradě Mooserboden. Úkolem je zastavit ho dřív, než k ní doletí.", medals = [0, 4800, 6800],
		phases = [{t = "kill", text = "Zastavení bombardérů před přehradou", guard = [200, -8700, "Bombardéry dosáhly přehrady"], waves = [[{type = "bomber", n = 3, route = [[-7000, 11000, 1700], [-6600, 3000, 1500], [-5600, -3500, 1000], [200, -8700, 900], [2000, -11500, 1200]]}, {type = "fighter", n = 2, at = [-6000, 5500, 1900]}, {type = "scout", n = 2, at = [-5200, 2500, 1700]}]]}]},
	{id = "eiger", name = "Severní stěna", region = "eiger", weather = "polojasno", sun_elev = 20.0, sun_az = 292.0, music = "combat_1", skill = 0.42,
		desc = "Trať vede pod severní stěnou Eigeru do Grindelwaldu. U Kleine Scheidegg čekají stíhací letouny protivníka.", medals = [0, 7800, 11500],
		phases = [{t = "rings", text = "Přelet pod severní stěnou", count = 22, route = "eiger_nordwand", agl = 130.0, limit = 400.0, max_miss = 7, ambush = {ring = 9, type = "fighter", n = 2, dist = 1700.0}},
			{t = "kill", text = "Obrana Grindelwaldu", waves = [[{type = "fighter", n = 2, dist = 2600.0}, {type = "scout", n = 2, dist = 2600.0}]]}]},
	{id = "vanice", name = "Vánice", region = "glockner", brief = "blizzard", weather = "sněžení", sun_elev = 20.0, sun_az = 180.0, music = "flight_winter", skill = 0.45,
		desc = "Trasa vede od přehrad přes Kalser Tauern do údolí. Viditelnost je nízká a u sedla čekají protivníci.", medals = [0, 7500, 11000],
		phases = [{t = "rings", text = "Průlet sedlem Kalser Tauern", count = 22, route = TAUERN, limit = 400.0, max_miss = 7, say = "weather", ambush = {ring = 11, type = "fighter", n = 2, dist = 1500.0}}]},
	{id = "kanon", name = "Závod kaňonem", region = "geiranger", brief = "canyon_race", weather = "polojasno", sun_elev = 16.0, sun_az = 255.0, music = "race", weapons = false, medal_by = "place", medals = [3, 2, 1],
		desc = "Závod začíná v Eidsdalu, vede úzkým údolím a prudce klesá mezi stěny Geirangerfjordu.",
		phases = [{t = "rings", text = "Závod do Hellesyltu", count = 26, route = EIDSDAL, rivals = 3, pace = 0.86}]},
	{id = "narrows", name = "The Narrows", region = "zion", weather = "jasno", sun_elev = 38.0, sun_az = 200.0, music = "race", weapons = false, medal_by = "place", medals = [3, 2, 1],
		desc = "Závod nejužší částí kaňonu Zion. Mezi stěnami je místy méně než dvě stě metrů.",
		phases = [{t = "rings", text = "Závod soutěskou", count = 20, route = "narrows", agl = 150.0, rivals = 3, pace = 0.80}]},
	{id = "roj", name = "Roj", region = "geiranger", brief = "drones", weather = "bouře", sun_elev = 22.0, sun_az = 230.0, music = "combat_2", skill = 0.55, start = [-1300, -9500, 500, 178],
		desc = "Bezpilotní letouny přilétají ve skupinách a snaží se cíl obklíčit. Bouře zhoršuje viditelnost a způsobuje turbulence.", medals = [0, 6000, 9000],
		phases = [{t = "kill", text = "Zničení roje", waves = [[{type = "drone", n = 4}], [{type = "drone", n = 5, dist = 2600.0}], [{type = "drone", n = 3}, {type = "ace", n = 1, dist = 3000.0}]]}]},
	{id = "vzducholod", name = "Nad mraky", region = "hallstatt", brief = "airship", weather = "inverze", sun_elev = 13.0, sun_az = 120.0, music = "boss", skill = 0.45, lives = 4, start = [3500, -1000, 1500, 215],
		desc = "Obrněná vzducholoď krouží nad Dachsteinem. Trup chrání pancíř, zranitelné jsou motory a strojovny.", medals = [0, 9000, 12500],
		phases = [{t = "kill", text = "Průlom stíhací ochranou", waves = [[{type = "fighter", n = 3}]]}, {t = "boss", text = "Zničení slabých míst vzducholodi", who = "airship", music = "boss", say = "boss", route = [[-1500, 1500, 1500], [-5500, 3500, 1500], [-3500, 8500, 1100], [3500, 8000, 1300], [5000, 2500, 1500]],
			waves = [[{type = "fighter", n = 2, time = 80.0}], [{type = "ace", n = 1, time = 170.0}], [{type = "fighter", n = 2, time = 270.0}]]}]},
]

# mise nad městy jsou přístupné od začátku
const CITIES := [
	{id = "ny_mosty", name = "Pod mosty East River", region = "newyork", weather = "polojasno", sun_elev = 31.0, sun_az = 205.0, music = "race", weapons = false,
		desc = "Trať vede z přístavu po hladině East River pod mosty Brooklynským, Manhattanským, Williamsburským a Queensboro.", medals = [0, 7000, 10500],
		phases = [{t = "rings", text = "Průlet pod čtyřmi mosty", count = 26, route = "mosty", limit = 330.0, max_miss = 7}]},
	{id = "ny_noc", name = "Noční Manhattan", region = "newyork", weather = "polojasno", night = true, sun_elev = 38.0, sun_az = 215.0, music = "flight_fjord", weapons = false,
		desc = "Noční let mezi osvětlenými mrakodrapy od přístavu přes Midtown až nad Central Park a Harlem.", medals = [0, 7000, 10500],
		phases = [{t = "rings", text = "Průlet mezi mrakodrapy", count = 26, route = "manhattan", limit = 330.0, max_miss = 7}]},
	{id = "du_noc", name = "Noční Dubaj", region = "dubaj", weather = "jasno", night = true, sun_elev = 40.0, sun_az = 160.0, music = "race", weapons = false,
		desc = "Trať prolétá Dubajským rámem, sleduje třídu šejka Zajda mezi řadami věží a míjí Burdž Chalífu.", medals = [0, 7000, 10500],
		phases = [{t = "rings", text = "Průlet nočním centrem", count = 26, route = "silnice", limit = 330.0, max_miss = 7}]},
	{id = "du_zavod", name = "Závod k přístavu Marina", region = "dubaj", weather = "opar", sun_elev = 11.0, sun_az = 282.0, music = "race", weapons = false, medal_by = "place", medals = [3, 2, 1],
		desc = "Závod podél pobřeží kolem hotelu Burdž al-Arab, mezi věžemi čtvrti Marina a zpět k Palmě Džumejra.",
		phases = [{t = "rings", text = "Závod podél pobřeží", count = 26, route = "pobrezi", rivals = 3, pace = 0.84}]},
	{id = "ny_obrana", name = "Obrana přístavu", region = "newyork", weather = "polojasno", sun_elev = 13.0, sun_az = 262.0, music = "combat_1", skill = 0.4, start = [-3600, 8200, 650, 330],
		desc = "Nad zálivem s Sochou Svobody se objevily stíhací letouny protivníka. Úkolem je nepustit je nad město.", medals = [0, 4200, 6600],
		phases = [{t = "kill", text = "Obrana vzdušného prostoru", waves = [[{type = "scout", n = 3}], [{type = "fighter", n = 2, dist = 3000.0}, {type = "scout", n = 1, dist = 3000.0}], [{type = "drone", n = 3, dist = 3000.0}], [{type = "fighter", n = 2, dist = 3400.0}, {type = "ace", n = 1, dist = 3600.0}]]}]},
	{id = "du_utok", name = "Noční poplach", region = "dubaj", weather = "jasno", night = true, sun_elev = 34.0, sun_az = 230.0, music = "combat_2", skill = 0.45, start = [-3200, -2400, 600, 60],
		desc = "Bezpilotní letouny se v noci blíží od moře k městu. Úkolem je sestřelit je dřív, než splní svůj úkol.", medals = [0, 3400, 5600],
		phases = [{t = "kill", text = "Zničení bezpilotních letounů", waves = [[{type = "drone", n = 4}], [{type = "drone", n = 4, dist = 2800.0}, {type = "fighter", n = 1, dist = 3200.0}], [{type = "drone", n = 3}, {type = "fighter", n = 2, dist = 3200.0}]]}]},
]

## Yosemite a Patagonie, přístupné od začátku
const GRANITE := [
	{id = "yo_udoli", name = "Yosemitské údolí", region = "yosemite", weather = "jasno", sun_elev = 26.0, sun_az = 245.0, music = "flight_alps", weapons = false,
		desc = "Trať vede proti proudu řeky Merced pod stěnou El Capitanu, kolem Yosemitských vodopádů až pod Half Dome.", medals = [0, 7000, 10500],
		phases = [{t = "rings", text = "Průlet údolím", count = 24, route = "yosemite_valley", agl = 75.0, limit = 330.0, max_miss = 7}]},
	{id = "yo_zavod", name = "Závod k Tenaya Lake", region = "yosemite", weather = "polojasno", sun_elev = 34.0, sun_az = 200.0, music = "race", weapons = false, medal_by = "place", medals = [3, 2, 1],
		desc = "Závod úzkým kaňonem Tenaya mezi stěnou Half Dome a hřebenem Clouds Rest.",
		phases = [{t = "rings", text = "Závod kaňonem", count = 22, route = "tenaya", agl = 100.0, rivals = 3, pace = 0.84}]},
	{id = "yo_boj", name = "Souboj pod Half Dome", region = "yosemite", weather = "polojasno", sun_elev = 17.0, sun_az = 262.0, music = "combat_1", skill = 0.4, start = [-3600, 1900, 900, 78],
		desc = "Stíhači protivníka obsadili vzdušný prostor nad údolím. Souboj probíhá v podvečer mezi žulovými stěnami.", medals = [0, 4200, 6600],
		phases = [{t = "kill", text = "Obrana údolí", waves = [[{type = "scout", n = 3}], [{type = "fighter", n = 3, dist = 3000.0}], [{type = "fighter", n = 2, dist = 3400.0}, {type = "ace", n = 1, dist = 3600.0}]]}]},
	{id = "fr_veze", name = "Kolem Fitz Roye", region = "fitzroy", weather = "polojasno", sun_elev = 24.0, sun_az = 65.0, music = "flight_winter", weapons = false,
		desc = "Okruh kolem masivu Fitz Roy. Trať stoupá od městečka El Chaltén k ledovci pod Cerro Torre, přechází sedlo a vrací se pod východní stěnou.", medals = [0, 7000, 10500],
		phases = [{t = "rings", text = "Okruh kolem masivu", count = 28, route = VEZE, limit = 400.0, max_miss = 8}]},
	{id = "fr_pumy", name = "Nálet v údolí Vueltas", region = "fitzroy", weather = "zataženo", sun_elev = 30.0, sun_az = 330.0, music = "combat_2", skill = 0.35, start = [8700, 4300, 420, 345], plane = "p4", stock = true, lives = 3,
		desc = "Děla a radar chrání cestu na sever. Letoun MB.5 nese čtyři pumy: kroužek na zemi ukazuje místo dopadu, pumu shodí tlačítko raket.", medals = [0, 3000, 4600],
		phases = [{t = "kill", text = "Zničení děl a radaru", waves = [[{type = "flak", n = 2, at = [[8350, 300], [8500, -900]]}, {type = "radar", n = 1, at = [[7900, -2300]]}]]},
			{t = "kill", text = "Zničení postavení u ústí Río Eléctrico", waves = [[{type = "flak", n = 2, at = [[6900, -5400], [6500, -7000]]}, {type = "sam", n = 1, at = [[5900, -8600]]}, {type = "scout", n = 2, dist = 3000.0}]]}]},
]

## Vzlety a přistání, přístupné od začátku
const LANDINGS := [
	{id = "pr_obertraun", name = "Přistání v Obertraunu", region = "hallstatt", weather = "jasno", sun_elev = 24.0, sun_az = 232.0, music = "flight_alps", weapons = false, approach = 4200.0, off = 160.0, lives = 3,
		desc = "Sestup údolím k dráze letiště Obertraun. Vedle dráhy svítí sestupová světla: dvě bílá a dvě červená znamenají správný úhel, samá bílá vysokou polohu a samá červená nízkou.", medals = [0, 1700, 2150],
		phases = [{t = "land", text = "Přistání a zastavení na dráze"}]},
	{id = "pr_okruh", name = "Vzlet a návrat", region = "eiger", autumn = 1.0, weather = "polojasno", sun_elev = 30.0, sun_az = 200.0, music = "flight_alps", weapons = false, start_field = 0, lives = 3,
		desc = "Vzlet z Interlakenu, stoupání nad jezera a návrat na stejnou dráhu.", medals = [0, 2300, 2700],
		phases = [{t = "takeoff", text = "Vzlet a stoupání", up = 350.0}, {t = "land", text = "Návrat a přistání na dráze"}]},
	{id = "pr_zima", name = "Ferleiten v zimě", region = "glockner", weather = "sněžení", sun_elev = 18.0, sun_az = 170.0, music = "flight_winter", weapons = false, approach = 4500.0, off = -120.0, lives = 3,
		desc = "Přistání v hlubokém údolí za sněžení a poryvů větru.", medals = [0, 1700, 2150],
		phases = [{t = "land", text = "Přistání a zastavení na dráze"}]},
	{id = "pr_lod", name = "Paluba v zálivu", region = "newyork", weather = "polojasno", sun_elev = 22.0, sun_az = 250.0, music = "flight_fjord", weapons = false, approach = 4000.0, off = 100.0, lives = 3,
		desc = "Letadlová loď kotví v zálivu před Manhattanem. Letoun na úhlové palubě zachytí brzdicí lano. Po minutí lan je potřeba přidat plný tah a přiblížení opakovat.", medals = [0, 1600, 2100],
		phases = [{t = "land", text = "Přistání na palubě a zachycení lana"}]},
	{id = "pr_lod_noc", name = "Noční paluba", region = "dubaj", weather = "jasno", night = true, sun_elev = 40.0, sun_az = 200.0, music = "flight_fjord", weapons = false, start_field = 0, lives = 3,
		desc = "Vzlet katapultem a návrat na palubu v noci. Sestup vede optický systém na levé straně paluby.", medals = [0, 2200, 2650],
		phases = [{t = "takeoff", text = "Start katapultem a stoupání", up = 250.0}, {t = "land", text = "Návrat na palubu"}]},
	{id = "pr_lod_fjord", name = "Paluba ve fjordu", region = "geiranger", weather = "bouře", sun_elev = 22.0, sun_az = 230.0, music = "combat_2", weapons = false, approach = 3600.0, field = 1, off = -80.0, lives = 3,
		desc = "Loď kotví mezi stěnami Geirangerfjordu. Přistání za bouře a silných poryvů.", medals = [0, 1500, 2000],
		phases = [{t = "land", field = 1, text = "Přistání na palubě"}]},
	{id = "pr_elcap", name = "Louka pod El Capitanem", region = "yosemite", weather = "jasno", sun_elev = 28.0, sun_az = 250.0, music = "flight_alps", weapons = false, approach = 3600.0, off = 80.0, lives = 3,
		desc = "Sestup mezi stěnami Yosemitského údolí na krátkou dráhu přímo pod El Capitanem.", medals = [0, 1700, 2150],
		phases = [{t = "land", text = "Přistání a zastavení na dráze"}]},
	{id = "pr_chalten", name = "Patagonský vítr", region = "fitzroy", weather = "bouře", sun_elev = 26.0, sun_az = 40.0, music = "flight_winter", weapons = false, start_field = 0, lives = 3,
		desc = "Vzlet z dráhy u řeky Vueltas a návrat v silném patagonském větru.", medals = [0, 2100, 2550],
		phases = [{t = "takeoff", text = "Vzlet a stoupání", up = 300.0}, {t = "land", text = "Návrat a přistání na dráze"}]},
]
## Plochy k přistání podle oblasti, první má pořadí 0
const FIELDS := {"hallstatt": ["Obertraun"], "glockner": ["Ferleiten"], "geiranger": ["Eidsvatnet", "Letadlová loď"], "eiger": ["Interlaken"], "zion": ["Rockville Bench"], "yosemite": ["El Capitan Meadow"], "fitzroy": ["Río de las Vueltas"], "newyork": ["Letadlová loď"], "dubaj": ["Letadlová loď"]}

const RACES := [
	{id = "cas_jezero", name = "Okruh na jezeře", region = "hallstatt", weather = "jasno", sun_elev = 30.0, sun_az = 145.0, route = LAKE_LOOP, count = 14, laps = 2, closed = true, start_o = 900.0, medals = [0, 0, 0],
		desc = "Dva okruhy nízko nad hladinou. Průhledný letoun ukazuje nejlepší dosavadní jízdu."},
	{id = "cas_mraky", name = "Nad mořem mraků", region = "hallstatt", weather = "moře", sun_elev = 16.0, sun_az = 235.0, route = MRAKY, count = 24, desc = "Trať stoupá nad hladinu mraků a zase se do ní noří. V mraku vede k dalšímu kruhu jen značka na displeji."},
	{id = "cas_gosau", name = "Gosau – Hallstatt", region = "hallstatt", autumn = 1.0, weather = "polojasno", sun_elev = 20.0, sun_az = 240.0, route = GOSAU, count = 26, desc = "Od Gosauských jezer přes ledovec Hallstätter Gletscher a zpět dolů k jezeru."},
	{id = "cas_pasterze", name = "Pasterze", region = "glockner", weather = "jasno", sun_elev = 22.0, sun_az = 200.0, route = PASTERZE, count = 24, desc = "Údolím vzhůru na ledovec a přes sedlo k přehradám."},
	{id = "cas_hochtor", name = "Hochtor", region = "glockner", weather = "polojasno", sun_elev = 12.0, sun_az = 230.0, route = FUSCHER, count = 26, desc = "Podél vysokohorské silnice z Fuschského údolí do Heiligenblutu."},
	{id = "cas_fjord", name = "Fjord", region = "geiranger", weather = "jasno", sun_elev = 18.0, sun_az = 270.0, route = FJORD, count = 28, weave = 120.0, desc = "Celá délka fjordu od severu až do Geirangeru."},
	{id = "cas_eidsdal", name = "Eidsdal", region = "geiranger", weather = "zataženo", sun_elev = 30.0, sun_az = 180.0, route = EIDSDAL, count = 28, desc = "Údolím k útesům a prudce dolů na hladinu fjordu."},
	{id = "cas_zion", name = "Zion", region = "zion", autumn = 1.0, weather = "jasno", sun_elev = 20.0, sun_az = 250.0, route = "zion_canyon", agl = 48.0, count = 26, desc = "Celý kaňon Zion od Springdale k Temple of Sinawava."},
	{id = "cas_lauterbrunnen", name = "Lauterbrunnen", region = "eiger", winter = 1.0, weather = "jasno", sun_elev = 30.0, sun_az = 200.0, route = "lauterbrunnen", agl = 55.0, count = 28, desc = "Celé údolí mezi stěnami od Zweilütschinen pod Schmadribach."},
	{id = "cas_jungfrau", name = "Jungfraujoch", region = "eiger", weather = "jasno", sun_elev = 17.0, sun_az = 255.0, route = "jungfraujoch", agl = 110.0, count = 26, desc = "Po Velkém Aletschském ledovci do sedla a prudce dolů přes severní stěny."},
	{id = "cas_yosemite", name = "Yosemitské údolí", region = "yosemite", weather = "jasno", sun_elev = 22.0, sun_az = 250.0, route = "yosemite_valley", agl = 55.0, count = 28, desc = "Celé údolí řeky Merced od Arch Rock pod El Capitanem k jezeru Mirror Lake."},
	{id = "cas_vodopady", name = "Vernal a Nevada Fall", region = "yosemite", autumn = 1.0, weather = "polojasno", sun_elev = 36.0, sun_az = 215.0, route = "merced_falls", agl = 80.0, count = 22, desc = "Prudké stoupání soutěskou podél dvou vodopádů do údolí Little Yosemite."},
	{id = "cas_torre", name = "Ledovec Torre", region = "fitzroy", autumn = 1.0, weather = "jasno", sun_elev = 16.0, sun_az = 75.0, route = "torre", agl = 75.0, count = 28, desc = "Od řeky Fitz Roy přes jezero Laguna Torre na ledovec pod věží Cerro Torre."},
	{id = "cas_fitzroy", name = "Okruh Fitz Roy", region = "fitzroy", weather = "jasno", sun_elev = 13.0, sun_az = 80.0, route = VEZE, count = 30, desc = "Celý masiv dokola, přes sedlo Paso del Cuadrado a pod východní stěnou Fitz Roye."},
	{id = "cas_eastriver", name = "East River", region = "newyork", weather = "jasno", sun_elev = 34.0, sun_az = 150.0, route = "mosty", count = 28, desc = "Od Sochy Svobody po hladině pod čtyřmi mosty až k Randallovu ostrovu."},
	{id = "cas_pristav", name = "Newyorský přístav", region = "newyork", weather = "polojasno", night = true, sun_elev = 35.0, sun_az = 200.0, route = "pristav", count = 26, desc = "Noční trať kolem Sochy Svobody, po řece Hudson a mezi věžemi dolního Manhattanu."},
	{id = "cas_dubaj", name = "Dubajské centrum", region = "dubaj", weather = "jasno", sun_elev = 26.0, sun_az = 245.0, route = "silnice", count = 28, desc = "Dubajským rámem, mezi věžemi a kolem Burdž Chalífy k jihozápadu města."},
	{id = "cas_marina", name = "Pobřeží a Marina", region = "dubaj", weather = "jasno", night = true, sun_elev = 38.0, sun_az = 190.0, route = "pobrezi", count = 28, desc = "Noční trať podél pobřeží, mezi věžemi čtvrti Marina a nad Palmou Džumejra."},
]
# časy pro stříbro a zlato (sekundy); nastaveno podle průletů autopilota
const RACE_T := {"cas_mraky": [230, 180, 150], "cas_jezero": [300, 236, 198], "cas_gosau": [248, 195, 163], "cas_pasterze": [196, 155, 130], "cas_hochtor": [228, 179, 150], "cas_fjord": [314, 247, 207], "cas_eidsdal": [278, 218, 183], "cas_zion": [121, 95, 80], "cas_lauterbrunnen": [135, 106, 89], "cas_jungfrau": [126, 99, 83], "cas_yosemite": [152, 120, 101], "cas_vodopady": [108, 85, 72], "cas_torre": [169, 133, 112], "cas_fitzroy": [298, 235, 198], "cas_eastriver": [190, 150, 126], "cas_pristav": [148, 117, 98], "cas_dubaj": [175, 138, 116], "cas_marina": [208, 164, 138]}

const TUTORIAL := {id = "vycvik", name = "Výcvik", region = "hallstatt", weather = "jasno", sun_elev = 40.0, sun_az = 160.0, music = "flight_alps", start = [2300, -7600, 550, 175], medals = [0, 0, 0],
	desc = "Základy řízení, průlety kruhy, střelba a akrobacie. Letoun lze ztratit bez omezení počtu pokusů.", phases = [{t = "tutorial", text = ""}]}

## Tratě pro denní výzvu navíc k časovkám: [oblast, trasa, název, výška nad zemí]
const DAY_EXTRA := [
	["eiger", "eiger_nordwand", "Pod severní stěnou Eigeru", 80.0], ["eiger", "sefinental", "Sefinental", 70.0], ["eiger", "luetschine", "Lütschinental", 70.0], ["eiger", "rottal", "Rottal pod Jungfrau", 80.0],
	["zion", "narrows", "The Narrows", 60.0], ["zion", "parunuweap", "Parunuweap", 55.0], ["zion", "left_fork", "Levá větev North Creek", 60.0], ["zion", "right_fork", "Pravá větev North Creek", 60.0], ["zion", "pine_creek", "Pine Creek", 60.0],
	["yosemite", "tenaya", "Kaňon Tenaya", 85.0], ["yosemite", "illilouette", "Soutěska Illilouette", 80.0],
	["fitzroy", "vueltas", "Río de las Vueltas", 60.0], ["fitzroy", "electrico", "Río Eléctrico", 70.0], ["fitzroy", "rio_blanco", "Río Blanco", 70.0],
	["newyork", "manhattan", "Kolem Manhattanu", 0.0]]

static func today() -> String: return Time.get_date_string_from_system()

## Denní výzva: trať, směr, počasí, denní doba a letoun vylosované z data, pro všechny stejné
static func daily(day := "") -> Dictionary:
	if day == "": day = today()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("hřebeny " + day)
	for i in 3: rng.randi()
	var n := rng.randi() % (RACES.size() + DAY_EXTRA.size())
	var d: Dictionary
	if n < RACES.size(): d = (RACES[n] as Dictionary).duplicate(true)
	else:
		var x: Array = DAY_EXTRA[n - RACES.size()]
		d = {region = x[0], route = x[1], name = x[2], count = 26}
		if x[3] > 0.0: d.agl = x[3]
	var line: String = d.name
	var city: bool = d.region in ["newyork", "dubaj"]
	var wx: Array = {"zion": ["jasno", "polojasno", "kupy", "opar", "bouře"], "yosemite": ["jasno", "polojasno", "kupy", "opar", "bouře"], "dubaj": ["jasno", "polojasno", "opar"], "newyork": ["jasno", "polojasno", "kupy", "zataženo", "bouře"], "glockner": ["jasno", "polojasno", "kupy", "sněžení", "zataženo"]}.get(d.region, ["jasno", "polojasno", "kupy", "opar", "zataženo", "bouře"])
	# roční období: v horách jaro až zima, ve městech bez sněhu
	var se := rng.randi() % 3
	d.autumn = 1.0 if se == 1 and d.region not in ["dubaj", "glockner"] else 0.0
	d.winter = 1.0 if d.region == "glockner" or (se == 2 and d.region in ["hallstatt", "geiranger", "eiger", "yosemite", "fitzroy"]) else 0.0
	if d.winter > 0.5: wx = ["jasno", "polojasno", "kupy", "sněžení", "zataženo"]
	if d.get("id", "") != "cas_mraky": d.weather = wx[rng.randi() % wx.size()]
	var tod := rng.randi() % 4
	d.sun_elev = [9.0, 28.0, 46.0, 11.0][tod]
	d.sun_az = [105.0, 150.0, 195.0, 262.0][tod]
	d.night = city and rng.randf() < 0.4
	if d.night: d.sun_elev = 38.0
	var rev: bool = not d.get("closed", false) and rng.randf() < 0.5
	var pl: Dictionary = Planes.PLAYER[rng.randi() % 5] # Rorýs by byl proti ostatním příliš rychlý
	d.plane = pl.id
	d.stock = true # bez vylepšení, podmínky jsou stejné pro všechny
	d.rev = rev
	d.id = "den_" + day
	d.day = day
	d.name = "Denní výzva"
	d.medal_v = float(pl.vmax)
	d.line = "%s%s  ·  %s, %s  ·  %s" % [line, " v opačném směru" if rev else "", "podzim" if d.autumn > 0.5 else ("zima" if d.winter > 0.5 else "léto"), WX[d.weather].to_lower() + (", noc" if d.night else ""), Planes.stats(pl.id, {}).name]
	d.desc = "Trať, počasí i letoun se mění každý den. Dnes: %s. Letoun je bez vylepšení a počítá se nejlepší čas dne." % d.line
	return d

static func race(m: Dictionary) -> Dictionary:
	var d := m.duplicate(true)
	var ph := {t = "rings", text = "Průlet tratí v nejkratším čase", count = d.count, route = d.route}
	for k: String in ["laps", "closed", "weave", "agl", "rev"]: if d.has(k): ph[k] = d[k]
	if d.has("start_o"): ph.start = d.start_o
	d.merge({music = "race", weapons = false, time_attack = true, medal_by = "time", phases = [ph]})
	d.medals = RACE_T.get(d.id, [0, 0, 0])
	return d

static func prep(m: Dictionary) -> Dictionary:
	if m.is_empty(): return m
	var d := race(m) if m.has("route") else m.duplicate(true)
	if not d.has("winter"): d.winter = REGIONS[d.region].winter
	for ph: Dictionary in d.get("phases", []):
		if ph.get("route") is String: ph.route = _region_route(d.region, ph.route, ph.get("agl", 90.0))
	return d

## Trasa dnem kaňonu uložená v datech oblasti
static func _region_route(r: String, id: String, agl: float) -> Array:
	var m: Variant = JSON.parse_string(FileAccess.get_file_as_string(Region.base_dir + "/" + r + "/meta.json"))
	var o := []
	if m is Dictionary:
		for q: Dictionary in m.get("routes", []):
			if q.id == id:
				
				if q.points[0].size() > 2: return q.points.map(func(p: Array) -> Array: return [p[0], p[1], p[2], 1]) # absolutní výška
				for i in range(0, q.points.size(), 2): o.append([q.points[i][0], q.points[i][1], agl])
	return o

static func by_id(id: String) -> Dictionary:
	if id == "vycvik": return prep(TUTORIAL)
	if id == "den" or id.begins_with("den_"): return prep(daily(id.substr(4)))
	if id.begins_with("dva_"):
		# zkoušky: mise pro dva hráče
		var m := by_id(id.substr(4))
		m.seats = [{team = 0, dev = -1, plane = "p2", paint = 2, prefs = {}}, {team = 0, dev = -1, plane = "p3", paint = 4, prefs = {}}]
		return m
	for a: Array in [CAMPAIGN, CITIES, GRANITE, LANDINGS, RACES]:
		for m: Dictionary in a: if m.id == id: return prep(m)
	if id.begins_with("vlny_"): return endless(id.substr(5))
	if id.begins_with("tazeni_"):
		# zkoušky: tazeni_oblast,úsek,hráčů[,den]
		var q := id.substr(7).split(",")
		var d := Tazeni.fresh(q[0], 1, int(q[2]), 7)
		if q.size() > 3: d.day = int(q[3])
		if Tazeni.fight(d, int(q[1])).is_empty():
			for i in d.own.size() - 1: if i != int(q[1]): d.own[i] = 0
		if Tazeni.fight(d, int(q[1])).is_empty(): d.own[Tazeni.near(d, int(q[1]))[0]] = 1 - int(d.own[int(q[1])])
		Game.save.tazeni = d
		var st := []
		for i in int(q[2]): st.append({team = 0, dev = -1, plane = ["p2", "p3"][i], prefs = {}})
		return Tazeni.mission(d, int(q[1]), st)
	if id.begins_with("bitva_"):
		# zkoušky: bitva_režim,oblast,hráčů,letounů v týmu,společně,počasí,výška slunce,noc
		var q := id.substr(6).split(",")
		var n := int(q[2]) if q.size() > 2 else 2
		var st := []
		for i in n: st.append({team = 0 if q.size() > 4 and q[4] == "1" else i, dev = -1, plane = ["p2", "p3"][i], paint = [2, 4][i], prefs = {}})
		return battle({mode = q[0], size = int(q[3]) if q.size() > 3 else 2, ai = 1}, q[1], q[5] if q.size() > 5 else "polojasno", float(q[6]) if q.size() > 6 else 30.0, 235.0, q.size() > 7 and q[7] == "1", st)
	if id.begins_with("volny_"):
		# volny_oblast[,počasí,výška slunce,azimut,noc]
		var q := id.substr(6).split(",")
		return free_flight(q[0], q[1] if q.size() > 1 else "polojasno", float(q[2]) if q.size() > 2 else 30.0, float(q[3]) if q.size() > 3 else 235.0, 0, q.size() > 4 and q[4] == "1")
	return {}

static func next_mission() -> Dictionary:
	for m: Dictionary in CAMPAIGN: if int(Game.save.medals.get(m.id, 0)) == 0: return prep(m)
	return prep(CAMPAIGN[-1])

static func after(id: String) -> Dictionary:
	if id == "vycvik": return prep(CAMPAIGN[0])
	for a: Array in [CAMPAIGN, CITIES, GRANITE, LANDINGS]:
		for i in a.size() - 1: if a[i].id == id: return prep(a[i + 1])
	return {}

static func endless(r: String) -> Dictionary:
	var w: Array = {"hallstatt": ["polojasno", 26.0, 230.0], "glockner": ["jasno", 18.0, 215.0], "geiranger": ["zataženo", 22.0, 250.0], "eiger": ["polojasno", 32.0, 205.0], "zion": ["jasno", 28.0, 235.0], "yosemite": ["jasno", 30.0, 235.0], "fitzroy": ["kupy", 26.0, 320.0], "newyork": ["polojasno", 30.0, 220.0], "dubaj": ["jasno", 24.0, 250.0]}[r]
	var s: Array = (REGIONS[r].start as Array).duplicate()
	s[2] = 900
	return {id = "vlny_" + r, name = "Vlny protivníků", region = r, weather = w[0], sun_elev = w[1], sun_az = w[2], winter = REGIONS[r].winter, music = "combat_1", mode = "endless", lives = 1, start = s, medals = [0, 0, 0],
		desc = "Každá vlna je početnější než předchozí. Let končí druhou ztrátou letounu.", phases = [{t = "endless", text = "Obrana vzdušného prostoru"}]}

static func battle(b: Dictionary, r: String, wx: String, elev: float, az: float, night: bool, seats: Array) -> Dictionary:
	var i: Dictionary = Battle.INFO[b.mode]
	return {id = "", name = i.name, region = r, weather = wx, sun_elev = elev, sun_az = az, night = night, winter = REGIONS[r].winter, music = REGIONS[r].music, mode = "battle", battle = b, seats = seats, medals = [0, 0, 0], desc = i.desc, phases = []}

static func free_flight(r: String, wx: String, elev: float, az: float, foes: int, night := false) -> Dictionary:
	return {night = night, id = "", name = "Volný let", region = r, weather = wx, sun_elev = elev, sun_az = az, winter = REGIONS[r].winter, music = REGIONS[r].music, mode = "free", start = REGIONS[r].start, medals = [0, 0, 0], foes = foes, skill = 0.35,
		desc = "Let bez úkolu a bez časového limitu. Průlet nad vrcholy, jezery, vodopády a obcemi je zapíše mezi objevená místa.", phases = [{t = "free", text = ""}]}
