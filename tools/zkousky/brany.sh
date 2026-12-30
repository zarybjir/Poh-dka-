#!/bin/bash
# Zkusí každou zavřenou bránu obejít chůzí i skokem. Vypíše PROSEL, kde to jde (kromě ledu "ledsn" ve 4-1, ten není přes cestu).
# tools/zkousky/brany.sh u12 [--obtiznost=1 …]
D=$(cd "$(dirname "$0")" && pwd); H=$(mktemp -d); trap 'rm -rf "$H"' EXIT
export UR=$1 SC=$D/brany.gd XDG_DATA_HOME=$H XDG_CONFIG_HOME=$H XDG_CACHE_HOME=$H; shift
timeout "${T:-120}" godot --headless --fixed-fps 60 --path "$D/../../game" -s "$D/boot.gd" -- --bot=$UR "$@" 2>&1 | grep '^SKOK\|SCRIPT'
