# Zadání pro měkké postavy
Uživatel odmítl staré postavy („patetické, výsměch“) i detailnější vyřezávané („horší, nechci detailnější grafiku, ale míň strnulou“). Líbit se mají **jednoduché, měkké, hravé a hlavně živé**. Silueta a pohyb, ne detail.

- Přečti `README.md` (část Měkké postavy), vzor `mekke.py` a `game/scripts/mekky.gd` (pružinová kostra). Hra pozná měkkou postavu podle uzlu `rad_l` (nebo prázdného uzlu `mekke` u bytostí bez obličeje podle vzoru).
- Barvy a tloušťky končetin jsou v tabulce `B`, rozměry v tabulce `R` v `mekky.gd`. Každý agent přidává jen řádky svých postav.
- Bytost může být bez rukou (vynech `dlan_*`), bez nohou (vynech `bota_*`) i bez hlavy (vynech `hlava`, obličej dej pod `telo`).
- Všechno, co může vlát, dej do uzlu `v_*`. Křídla `kridlo_l/p` hra mává sama. Dlaň hrdinky a uzly `klobouk`, `dlan_p` zachovat tam, kde je měl původní model.
- Náhled v pohybu: `POSTAVY` přes skript `/tmp/claude-0/s/887983437409/scratchpad/ukaz.sh a,b,c SLOZKA 0 190` (env R=640x400, ROZ rozestup, DIST vzdálenost, VYS výška pohledu; 190 snímků, 24/s: klid, běh, skok, dopad, mávnutí, radost). Koláž: `cd SLOZKA; python3 /tmp/claude-0/s/887983437409/scratchpad/koláž.py vystup.jpg 4 480 0020.jpg 0050.jpg 0088.jpg 0098.jpg 0125.jpg 0160.jpg`. Výroba a import: `/tmp/claude-0/s/887983437409/scratchpad/mod.sh soubor.py nazev nazev`.
- Do 9 tisíc trojúhelníků, boss do 14 tisíc. Příkazy do cca 1 minuty, nejvýš 2 Blendery najednou. Necommitovat.
- Přísná vlastní kritika u každé postavy: Pozná ji dítě jako stín? Je vtipná v klidu i v pohybu? Není něco utržené, propadlé, strnulé? Neprochází hlava tělem při dopadu?
