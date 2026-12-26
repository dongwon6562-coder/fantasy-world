#!/bin/bash
# 길드 안의 빛을 굽는다. 다 되면 hall.py light 1536
cd "$(dirname "$0")"
for k in "sky 220" "sun 64" "lamp 110" "fire 110"; do /root/bv/bin/python hall.py bake ${k% *} 1536 ${k#* }; done
