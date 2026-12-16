#!/bin/bash
# MageCataclysm86, trailer 16:9 r1 (DRAFT), sem áudio: as gravações vieram mudas. Uso: bash montar.sh
set -e
cd "$(dirname "$0")"
G="D:/gravacoes/2026-12-15"
N="D:/gravacoes/trailer-mage/2026-12-16 11-55-15.mp4"
OUT="magecataclysm86-trailer-r1.mp4"
T=$(mktemp -d ./tmp.XXXXXX)
FONT="fontfile='C\\:/Windows/Fonts/ariblk.ttf':fontcolor=white:borderw=7:bordercolor=black:x=(w-text_w)/2"
BASE="crop=1568:882:184:40,scale=1920:1080:flags=lanczos,fps=60"
n=0; : > "$T/lista.txt"
# seg arquivo inicio duracao_final velocidade(1|2) filtro_extra
seg(){
  local f=$1 ss=$2 d=$3 sp=$4 extra=$5 src pts=""
  src=$(python -c "print($d/$sp)")
  [ "$sp" = "2" ] && pts="setpts=2*PTS,"
  n=$((n+1)); local o=$(printf "s%02d.mp4" $n)
  ffmpeg -v error -y -ss "$ss" -t "$src" -i "$f" -an -vf "setpts=PTS-STARTPTS,${pts}${BASE}${extra}" -t "$d" -c:v libx264 -crf 17 -preset fast -pix_fmt yuv420p "$T/$o" </dev/null
  echo "file '$o'" >> "$T/lista.txt"
}
txt(){ echo ",drawtext=$FONT:text='$1':fontsize=${2:-84}:y=${3:-h-190}:enable='gte(t,0.4)'"; }
seg "$G 07-11-14.mp4" 5.6  5   2 ",fade=t=in:d=0.6"
seg "$G 07-13-24.mp4" 2.0  4.5 1 "$(txt 'DESTROY 4 CITIES.')"
seg "$G 07-13-24.mp4" 6.5  4.5 1 "$(txt 'BEAT THE TIMER.')"
seg "$G 07-14-03.mp4" 0.3  6   1 "$(txt SLICE 120)"
seg "$G 07-16-26.mp4" 2.3  6   1 "$(txt TWIST 120)"
seg "$N"              25.6 6   1 "$(txt ERASE 120)"
seg "$G 07-11-45.mp4" 2.8  5.5 1 ""
seg "$G 07-11-45.mp4" 7.0  2.5 2 ",eq=brightness=-0.32:saturation=0.6,drawtext=$FONT:text='CATACLYSM':fontsize=230:y=(h-text_h)/2"
seg "$G 07-17-34.mp4" 63.0 6   1 "$(txt 'ONE RUN. ONE TIMER.')"
seg "$N"              4.4  5   1 "$(txt 'CHASE 3 STARS')"
seg "$G 07-14-22.mp4" 6.0  3   1 "$(txt 'HOW FAST CAN YOU LEVEL IT?' 72)"
seg "$G 07-11-14.mp4" 7.6  6   3 ",tpad=stop_mode=clone:stop_duration=6,gblur=sigma=14,eq=brightness=-0.38,drawtext=$FONT:text='MAGECATACLYSM86':fontsize=150:y=300,drawtext=$FONT:text='PLAY FREE ON ROBLOX':fontsize=72:y=560,drawtext=$FONT:text='16+':fontsize=48:borderw=4:y=700,fade=t=out:st=5.4:d=0.6"
ffmpeg -v error -y -f concat -safe 0 -i "$T/lista.txt" -f lavfi -i anullsrc=r=48000:cl=stereo -shortest -c:v copy -c:a aac -b:a 128k -movflags +faststart "$OUT"
rm -r "$T"
ffprobe -v error -show_entries stream=codec_type,width,height,avg_frame_rate -show_entries format=duration -of csv=p=0 "$OUT"
