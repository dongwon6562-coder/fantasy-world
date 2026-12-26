#!/bin/bash
# 도시의 빛을 모두 굽는다. 그림 한 장이 크므로 하나씩 차례로 한다
cd "$(dirname "$0")"
for k in "sky 150" "sun 90" "lamp 100" "stall 32" "daysky 150" "daysun 90"; do
	date +"%T $k"; /root/bv/bin/python build_city.py bake ${k% *} 3072 ${k#* } | grep mean
done
date +"%T done"
