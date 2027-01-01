#!/usr/bin/env bash
# Spouštěč hry Ztracené barvy. V balíčku se jmenuje ztracene-barvy.x86_64, hra sama je ve složce hra/.
# Před startem vymění hru za novou verzi, kterou stáhl hra/aktualizace.sh. Když nová verze spadne dřív, než ukáže titul, vrátí předchozí.
# Když hra novou verzi stáhne hned při startu, zapíše .znovu a skončí; spouštěč ji vymění a pustí hru znovu, Steam nic nepozná.
hlavni() {
	local B=ztracene-barvy.x86_64 K kod i
	K="$(dirname "$(readlink -f "$0")")"; cd "$K" || exit 1
	export BARVY_RESTART=1      # hra pozná, že ji spouštěč umí pustit znovu
	exec 9>"$K/.zamek"
	for i in 1 2 3; do
		rm -f .znovu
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
			# Nová verze se ani na druhý pokus nedostala k titulu (černá obrazovka, kterou člověk vypnul): vrátí se předchozí.
			if [ -f hra/ZKOUSKA ] && [ -d hra.stara ]; then
				if [ "$(wc -l < hra/ZKOUSKA)" -ge 2 ]; then head -n 1 hra/verze.txt > vadna.txt; rm -rf hra; mv hra.stara hra
				else echo pokus >> hra/ZKOUSKA; fi
			fi
		fi
		if [ -f hra.nova/HOTOVO ]; then export BARVY_RESTART=0; fi      # výměna se nepovedla, hra ať to při startu nezkouší znovu
		"hra/$B" "$@"; kod=$?
		if [ -f .znovu ] && [ -f hra.nova/HOTOVO ]; then continue; fi
		if [ -f hra/ZKOUSKA ] && [ -d hra.stara ]; then
			case $kod in 0|130|137|143) ;;      # ukončil ji člověk nebo Steam
			*)	head -n 1 hra/verze.txt > vadna.txt; rm -rf hra; mv hra.stara hra
				"hra/$B" "$@"; kod=$?;;
			esac
		elif [ -f hra/verze.txt ]; then rm -rf hra.stara; fi
		break
	done
	rm -f .znovu
	exit "$kod"
}
hlavni "$@"
exit
