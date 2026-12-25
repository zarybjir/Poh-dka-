#!/usr/bin/env bash
# Spouštěč hry Ztracené barvy. V balíčku se jmenuje ztracene-barvy.x86_64, hra sama je ve složce hra/.
# Před startem vymění hru za novou verzi, kterou na pozadí stáhl hra/aktualizace.sh. Když nová verze spadne dřív, než ukáže titul, vrátí předchozí.
hlavni() {
	local B=ztracene-barvy.x86_64 K kod
	K="$(dirname "$(readlink -f "$0")")"; cd "$K" || exit 1
	exec 9>"$K/.zamek"
	if ! command -v flock >/dev/null || flock -n 9; then   # jen když hra už neběží v druhém okně
		if [ ! -d hra ] && [ -d hra.stara ]; then mv hra.stara hra; fi
		if [ -f hra.nova/HOTOVO ] && [ -s "hra.nova/$B" ]; then
			rm -rf hra.stara
			if mv hra hra.stara; then
				if mv hra.nova hra; then
					rm -f hra/HOTOVO; touch hra/ZKOUSKA
					cp hra/spustit.sh .spustit.nova && chmod +x .spustit.nova && mv -f .spustit.nova "$B"
				else mv hra.stara hra; fi
			fi
		fi
	fi
	"hra/$B" "$@"; kod=$?
	if [ -f hra/ZKOUSKA ] && [ -d hra.stara ]; then
		case $kod in 0|130|137|143) ;;      # ukončil ji člověk nebo Steam
		*)	head -n 1 hra/verze.txt > vadna.txt; rm -rf hra; mv hra.stara hra
			"hra/$B" "$@"; kod=$?;;
		esac
	elif [ -f hra/verze.txt ]; then rm -rf hra.stara; fi
	exit "$kod"
}
hlavni "$@"
exit
