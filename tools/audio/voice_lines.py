"""Texty rádiových hlášek. (klíč, mluvčí, text). V = Věž, J = Jestřáb 2."""
L = []
def g(key, *items):
    for i, (s, t) in enumerate(items, 1): L.append((f"vo_{key}_{i}", s, t))
def one(prefix, **kw):
    for k, t in kw.items(): L.append((f"vo_{prefix}_{k}", "V", t))
V, J = "V", "J"
g("mission_start", (V,"Jestřábe jedna, vzlet povolen. Hodně štěstí."), (V,"Jestřábe jedna, prostor je volný. Můžete začít."), (J,"Jestřáb dva je na místě. Jdu za tebou."), (J,"Motory běží, počasí drží. Jdeme na to."))
g("ring_streak", (J,"Pěkná série, jen tak dál."), (V,"Čistý průlet. Držte stopu."), (J,"Jeden za druhým. Paráda."))
g("ring_missed", (J,"Kruh nám utekl. Vrať se na trasu."), (V,"Minuli jste kruh. Pokračujte k dalšímu."), (J,"Těsně vedle. Další už trefíš."))
g("enemy_spotted", (J,"Kontakt! Nepřátelské letouny na dohled."), (V,"Radar hlásí nepřátelské letouny ve vašem prostoru."), (J,"Mám je v dohledu. Útočíme."), (V,"Pozor, neznámé letouny se rychle blíží."))
g("enemy_six", (J,"Máš ho na šestce, uhni!"), (J,"Nepřítel za tebou! Prudce do zatáčky!"), (V,"Jestřábe jedna, nepřítel za vámi."))
g("target_destroyed", (J,"Zásah! Jde k zemi."), (V,"Cíl zničen."), (J,"Máš ho! Skvělá střelba."), (J,"Sestřel potvrzen."), (V,"Potvrzuji sestřel."), (J,"O jednoho míň."))
g("missile_warning", (V,"Pozor, střela! Vypusťte klamné cíle."), (J,"Střela ve vzduchu! Uhýbej!"))
g("low_altitude", (V,"Výška! Okamžitě stoupejte."), (J,"Jsi moc nízko, přitáhni!"))
g("stall", (V,"Ztrácíte vztlak. Potlačte a přidejte plyn."), (J,"Padáš! Nos dolů a naber rychlost."))
g("engine_damaged", (V,"Máte poškozený motor. Šetřete ho."), (J,"Z motoru ti jde kouř. Opatrně."))
g("critical_damage", (V,"Kritické poškození. Stáhněte se z boje."), (J,"Letadlo se ti rozpadá! Pryč odtud!"))
g("aerobatics", (J,"To byla krása! Ještě jednou."), (V,"Výborně provedená figura."), (J,"Tak tomu říkám létání."), (J,"Čistá práce. Klobouk dolů."))
g("medal", (V,"Bronzová medaile. Dobrý výkon."), (V,"Stříbrná medaile. Velmi dobrá práce."), (V,"Zlatá medaile! Vynikající let."))
g("wave_start", (V,"Blíží se další vlna."), (J,"Další vlna! Připrav se."), (V,"Nová skupina nepřátel vstupuje do prostoru."))
g("boss", (V,"Na radaru je obrovský cíl. Je to vzducholoď."), (J,"Páni, to je obr. Nejdřív vyřadíme děla."), (V,"Děla jsou vyřazena. Miřte na motory."), (J,"Hoří! Ještě chvíli a je náš."), (V,"Vzducholoď padá! Okamžitě se vzdalte."))
g("bomber_sighted", (V,"Bombardéry míří k údolí. Zastavte je."), (J,"Vidím bombardéry. Pozor na jejich střelce."))
g("escort_attack", (V,"Transportní letoun je pod útokem!"), (J,"Jdou po transportu! Musíme ho krýt."), (V,"Transport hlásí zásah. Pomozte mu."))
g("escort_safe", (V,"Transport je v bezpečí. Děkujeme."), (J,"Transport to má za sebou. Dobrá práce."))
g("mission_done", (V,"Úkol splněn. Vraťte se na základnu."), (V,"Výborná práce. Prostor je zajištěn."), (J,"A je to. Letíme domů."), (J,"Úkol splněn. První kolo platím já."))
g("mission_failed", (V,"Úkol nesplněn. Vraťte se na základnu."), (V,"Mise se nezdařila. Zkusíme to znovu."), (J,"Dnes to nevyšlo. Příště to dáme."))
g("thermal", (V,"Před vámi je stoupavý proud. Využijte ho."), (J,"Cítíš to? Termika nás zvedá."))
g("race_lead", (V,"Jste ve vedení. Udržte tempo."), (J,"Vedeš! Nezpomaluj."))
g("time_low", (V,"Čas se krátí. Pospěšte si."), (J,"Dochází čas! Přidej!"))
g("weather", (V,"Počasí se zhoršuje. Čekejte silnou turbulenci."), (J,"Nic nevidím. Drž se přístrojů."))
one("tut", throttle="Přidejte plyn a nechte letadlo nabrat rychlost.", pitch="Přitažením stoupáte, potlačením klesáte.",
    roll="Nakloňte křídla a přitáhněte. Tak se zatáčí.", rudder="Směrovkou jemně dolaďte směr nosu.",
    boost="Zapněte přídavný výkon. Pozor, motor se zahřívá.", brake="Vysuňte vzduchové brzdy a před zatáčkou zpomalte.",
    rings="Proleťte středem každého kruhu. Série zvyšuje násobič.", guns="Miřte kousek před cíl a střílejte krátkými dávkami.",
    missiles="Držte cíl v zaměřovači. Po zaměření odpalte střelu.", flares="Když se blíží střela, vypusťte klamné cíle a prudce zatočte.",
    aerobatics="Zkuste přemet nebo výkrut. Nejdřív si ale naberte výšku.", finish="Výcvik je u konce. Vraťte se na základnu.")
one("brief", rings_alps="Proleťte všechny kruhy nad jezerem a horskými hřebeny. Důležitá je přesnost, ne rychlost.",
    race_lake="Závod vede nízko nad hladinou jezera. Vyhrává ten, kdo proletí cílem první.",
    crossing="Přeleťte hlavní horský hřeben a najděte cestu průsmykem. Využijte stoupavé proudy na osluněných svazích.",
    aerobatics="Diváci čekají na leteckou show. Předveďte co nejvíc různých figur a neopakujte se.",
    first_fight="V našem prostoru jsou nepřátelské stíhačky. Vyhledejte je a sestřelte.",
    escort="Transportní letoun potřebuje doprovod přes hory. Nepusťte k němu žádného nepřítele.",
    flak_gorge="V soutěsce stojí protiletadlová děla. Leťte nízko a zničte je.",
    glacier_rings="Trasa kruhů vede nad ledovcem. Studený vzduch je neklidný, držte rychlost.",
    blizzard="Blíží se vánice a viditelnost rychle klesá. Sledujte přístroje a najděte cestu do údolí.",
    bombers="Svaz bombardérů míří k přehradě. Zastavte ho dřív, než shodí pumy.",
    fjord_slalom="Proleťte slalom mezi stěnami fjordu. Zůstaňte nízko, pod úrovní útesů.",
    canyon_race="Závod vede úzkým kaňonem. Jediná chyba znamená náraz do skály.",
    drones="Blíží se roj bezpilotních letounů. Nenechte se obklíčit a ničte je po jednom.",
    airship="Nad mraky se skrývá obrněná vzducholoď. Vyřaďte její děla a motory a sestřelte ji.")
SPEAKER = {"V": "Věž", "J": "Jestřáb 2"}
if __name__ == "__main__":
    print(len(L), sum(s == "V" for _, s, _ in L), sum(len(t) for *_, t in L))
