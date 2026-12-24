#!/bin/bash
# OpenGameArt(CC0)에서 받은 소리를 다듬는다. 출처는 art/CREDITS.md.
# sounds.sh <받은 폴더> <game/bakery/sounds>
set -e
i=$1; o=$2; mkdir -p "$o"
q=(-ar 44100 -c:a libvorbis -q:a 5)
# 장작 타는 소리: 앞뒤를 2초 겹쳐 이음매를 없앤다
t=$(mktemp -d)
ffmpeg -v error -y -i "$i/fire.wav" -af "pan=mono|c0=c0,highpass=f=60,volume=8" -ar 44100 "$t/a.wav"
ffmpeg -v error -y -ss 2 -to 28 -i "$t/a.wav" "$t/b.wav"
ffmpeg -v error -y -to 2 -i "$t/a.wav" "$t/c.wav"
ffmpeg -v error -y -i "$t/b.wav" -i "$t/c.wav" -filter_complex "[0:a][1:a]acrossfade=d=1.95:c1=qsin:c2=qsin,alimiter=limit=0.9:level=0" "${q[@]}" "$o/fire.ogg"
# 문: 빗장이 풀리는 딸깍, 나무가 삐걱이는 소리, 닫히는 소리
ffmpeg -v error -y -i "$i/s2/sfx100v2_door_05.ogg" -i "$i/wm/wood_squeak_01.ogg" -filter_complex "[0:a]pan=mono|c0=c0,volume=0.7[a];[1:a]pan=mono|c0=c0,asetrate=28000,aresample=44100,volume=0.5,adelay=330[b];[a][b]amix=inputs=2:duration=longest:normalize=0" "${q[@]}" "$o/door_open.ogg"
ffmpeg -v error -y -i "$i/door2.mp3" -af "pan=mono|c0=c0,atrim=0.09:0.85,asetpts=PTS-STARTPTS,afade=t=out:st=0.55:d=0.2" "${q[@]}" "$o/door_close.ogg"
for n in 1 2 3 4; do ffmpeg -v error -y -i "$i/s2/sfx100v2_footstep_wood_0$n.ogg" -af "pan=mono|c0=c0,lowpass=f=6500" "${q[@]}" "$o/step_wood_$n.ogg"; done
