#!/usr/bin/env bash
# Spouštěč hry. Před startem přepne na připravenou aktualizaci, a když se nová verze
# dvakrát po sobě nedostane do nabídky, vrátí předchozí.
#   data/verze      číslo používané verze (název složky v data/)
#   data/nova       verze připravená hrou k použití
#   data/predchozi  záloha do prvního úspěšného startu nové verze
#   data/zkouska    počet startů nové verze bez potvrzení, soubor maže hra
#   data/odmitnuta  verze, která se nespustila a znovu se nestahuje
main() {
	local d v n p x s
	d="$(cd "$(dirname "$(readlink -f "$0")")" && pwd)" || exit 1
	cd "$d/data" || exit 1
	cti() { local t=""; [ -f "$1" ] && read -r t < "$1"; case "$t" in *[!0-9A-Za-z-]*) t="";; esac; printf %s "$t"; }
	zapis() { printf '%s\n' "$2" > "$1.tmp" && mv -f "$1.tmp" "$1"; }
	uplna() { [ -n "$1" ] && [ -s "$1/hra.x86_64" ] && [ -s "$1/hra.pck" ] && [ -s "$1/verze.json" ]; }

	v="$(cti verze)"; n="$(cti nova)"; p="$(cti predchozi)"
	if [ -f zkouska ]; then
		x="$(cti zkouska)"
		if [ "${x:-0}" -ge 2 ] 2>/dev/null && uplna "$p"; then
			zapis odmitnuta "$v"
			zapis verze "$p" && v="$p"
			rm -f zkouska predchozi; p=""
		else
			zapis zkouska "$(( ${x:-0} + 1 ))"
		fi
	elif uplna "$n" && [ "$n" != "$v" ]; then
		zapis predchozi "$v" && zapis zkouska 1 && zapis verze "$n" && { p="$v"; v="$n"; }
		rm -f nova
	elif [ -n "$p" ]; then
		# nová verze se spustila v pořádku, záloha už není potřeba
		rm -f predchozi; p=""
	fi
	if ! uplna "$v"; then
		for s in */; do s="${s%/}"; if uplna "$s" && [ "${s#cast-}" = "$s" ]; then v="$s"; zapis verze "$v"; break; fi; done
	fi
	uplna "$v" || { echo "Soubory hry nejsou úplné. Pomůže nová instalace." >&2; exit 1; }
	n="$(cti nova)"
	for s in [0-9]*-*/; do
		s="${s%/}"
		case "$s" in "$v"|"$p"|"$n"|'[0-9]*-*') ;; *) rm -rf "./$s";; esac
	done
	if [ -s "$v/spoustec" ] && ! cmp -s "$v/spoustec" "$d/nad-hrebeny.x86_64"; then
		cp "$v/spoustec" "$d/.spoustec" && chmod +x "$d/.spoustec" && mv -f "$d/.spoustec" "$d/nad-hrebeny.x86_64"
	fi
	chmod +x "$v/hra.x86_64" 2>/dev/null
	exec "$d/data/$v/hra.x86_64" "$@"
}
main "$@"; exit
