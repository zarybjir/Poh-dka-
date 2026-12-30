#!/bin/bash
# Projde úroveň automatem i se scénami ve skutečném tempu a vypíše glitche (!!): věci pod zemí a ve vzduchu, skoky a mizení postav v záběru.
# tools/zkousky/glitche.sh u12 [--obtiznost=1 …]
D=$(cd "$(dirname "$0")" && pwd); H=$(mktemp -d); trap 'rm -rf "$H"' EXIT
export UR=$1 SC=$D/beh.gd XDG_DATA_HOME=$H XDG_CONFIG_HOME=$H XDG_CACHE_HOME=$H; shift
timeout "${T:-240}" godot --headless --fixed-fps 60 --path "$D/../../game" -s "$D/boot.gd" -- --bot=$UR "$@" 2>&1 | grep '^!!\|^##\|SCRIPT\|SELHAL'
