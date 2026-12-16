#!/bin/bash
# Shorts r1 (DRAFT): corte 9:16 a partir dos clipes de 2026-12-15 em D:/gravacoes. Uso: bash montar.sh
set -e
G="D:/gravacoes/2026-12-15"
OUT="magecataclysm86-shorts-r1.mp4"
# cada segmento: arquivo inicio duracao velocidade(1 ou 2 = camera lenta 2x)
SEG=(
 "07-11-14 6.4 1.0 2"
 "07-13-24 2.0 5.0 1"
 "07-14-03 2.0 3.8 1"
 "07-14-22 6.0 2.2 1"
 "07-16-26 3.4 5.0 1"
 "07-17-34 114 5.0 1"
 "07-11-14 5.2 1.2 2"
)
IN=(); FC=""; i=0
for s in "${SEG[@]}"; do
  set -- $s
  IN+=(-ss "$2" -t "$3" -i "$G $1.mp4")
  if [ "$4" = "2" ]; then V="setpts=2*(PTS-STARTPTS)"; A="atempo=0.5"; else V="setpts=PTS-STARTPTS"; A="anull"; fi
  FC+="[$i:v]crop=558:992:681:26,scale=1080:1920:flags=lanczos,fps=60,$V[v$i];[$i:a]$A,aresample=48000[a$i];"
  CAT+="[v$i][a$i]"; i=$((i+1))
done
F="fontfile='C\\:/Windows/Fonts/arialbd.ttf':fontcolor=white:borderw=8:bordercolor=black:fontsize=96:x=(w-text_w)/2"
FC+="${CAT}concat=n=$i:v=1:a=1[cv][ca];"
FC+="[cv]drawtext=$F:text='6 POWERS':y=1450:enable='between(t,2.2,6.5)',"
FC+="drawtext=$F:text='GIANT CUTS':y=1450:enable='between(t,7.2,12.5)',"
FC+="drawtext=$F:text='TORNADO':y=1450:enable='between(t,13.3,17.5)',"
FC+="drawtext=$F:text='ONE TIMER':y=1450:enable='between(t,18.3,22.5)',"
FC+="drawtext=$F:text='MageCataclysm86':fontsize=84:y=1450:enable='between(t,23.2,25.4)'[v]"
ffmpeg -v error -y "${IN[@]}" -filter_complex "$FC" -map "[v]" -map "[ca]" -c:v libx264 -crf 18 -preset medium -pix_fmt yuv420p -c:a aac -b:a 192k "$OUT"
ffprobe -v error -show_entries stream=width,height,duration -of csv=p=0 "$OUT"
