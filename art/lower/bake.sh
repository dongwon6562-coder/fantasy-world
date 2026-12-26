#!/bin/bash
# 아랫마을의 빛을 모두 굽는다. bake.sh homes | outside
cd "$(dirname "$0")"
if [ "$1" = homes ]; then
	for k in "sky 220" "sun 64" "lamp 160" "fire 160"; do /root/bv/bin/python build_lower.py bake_homes ${k% *} 2048 ${k#* }; done
else
	for k in "sky 160" "sun 96" "lamp 160" "daysky 160" "daysun 96"; do /root/bv/bin/python build_lower.py bake ${k% *} 2048 ${k#* }; done
fi
