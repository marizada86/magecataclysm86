#!/bin/bash
# MageCataclysm86, Short 9:16 r2 (DRAFT), 22 s, com "Kurt" (Cheel); a virada cai aos 2 s, no Meteoro. Uso: bash montar.sh
set -e
cd "$(dirname "$0")"
G="D:/gravacoes/2026-12-15"
N="D:/gravacoes/trailer-mage/2026-12-16 11-55-15.mp4"
M="D:/gravacoes/trailer-mage/Cheel - Kurt.mp3"
OUT="magecataclysm86-shorts-r2.mp4"
T=$(mktemp -d ./tmp.XXXXXX)
FONT="fontfile='C\\:/Windows/Fonts/ariblk.ttf':fontcolor=white:borderw=8:bordercolor=black:x=(w-text_w)/2"
txt(){ echo ",drawtext=$FONT:text='$1':fontsize=$3:y=$2"; }
n=0; : > "$T/lista.txt"
# seg arquivo inicio duracao x_do_recorte textos
seg(){
  n=$((n+1)); local o=$(printf "s%02d.mp4" $n)
  ffmpeg -v error -y -ss "$2" -t "$3" -i "$1" -an -vf "setpts=PTS-STARTPTS,crop=540:960:$4:40,scale=1080:1920:flags=lanczos,fps=60$5" -t "$3" -c:v libx264 -crf 17 -preset fast -pix_fmt yuv420p "$T/$o" </dev/null
  echo "file '$o'" >> "$T/lista.txt"
}
seg "$N"              26.3 2 620 "$(txt 'I DELETED' 1130 110)$(txt 'A CITY' 1270 110)"
seg "$G 07-11-14.mp4" 5.6  4 530 "$(txt 'METEOR' 1200 130)"
seg "$G 07-14-03.mp4" 2.0  4 690 "$(txt 'SLICE' 1200 130)"
seg "$G 07-16-26.mp4" 3.6  4 720 "$(txt 'TWIST' 1200 130)"
seg "$N"              3.2  5 685 "$(txt 'CITY' 1130 110)$(txt 'DESTROYED' 1270 110)"
seg "$N"              23.3 3 620 "$(txt 'CAN YOU' 1130 110)$(txt 'BEAT IT?' 1270 110)"
ffmpeg -v error -y -f concat -safe 0 -i "$T/lista.txt" -ss 10 -t 22 -i "$M" -map 0:v:0 -map 1:a:0 -c:v copy \
  -af "loudnorm=I=-14:TP=-1.5:LRA=11,afade=t=in:d=0.15,afade=t=out:st=21.6:d=0.4" -ar 48000 -c:a aac -b:a 256k -t 22 -movflags +faststart "$OUT"
rm -r "$T"
ffprobe -v error -show_entries stream=codec_type,width,height,avg_frame_rate -show_entries format=duration -of csv=p=0 "$OUT"
ffmpeg -hide_banner -i "$OUT" -vn -af ebur128=framelog=quiet:peak=true -f null - 2>&1 </dev/null | grep -E "I:|Peak:"
