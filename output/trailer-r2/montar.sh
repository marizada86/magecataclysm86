#!/bin/bash
# MageCataclysm86, trailer r2: a imagem do r1 aprovado, sem recodificar, + "Kurt" (Cheel). Uso: bash montar.sh
# A virada da música cai no corte dos 5 s. Volume em -14 LUFS, fade de 3 s no final.
set -e
cd "$(dirname "$0")"
V="../trailer-r1/magecataclysm86-trailer-r1.mp4"
M="D:/gravacoes/trailer-mage/Cheel - Kurt.mp3"
OUT="magecataclysm86-trailer-r2.mp4"
DROP=$(ffmpeg -v error -i "$M" -t 15 -ac 1 -ar 8000 -f s16le - </dev/null | python -I -c "
import sys,array,math
a=array.array('h'); a.frombytes(sys.stdin.buffer.read())
w=160
for i in range(int(10.5*8000),int(13.5*8000),w):
    c=a[i:i+w]
    if 20*math.log10(math.sqrt(sum(x*x for x in c)/len(c))/32768+1e-9)>-10:
        print(round(i/8000,2)); break
")
SS=$(python -c "print(round($DROP-5,2))")
echo "virada em ${DROP}s, musica a partir de ${SS}s"
ffmpeg -v error -y -i "$V" -ss "$SS" -t 60 -i "$M" -map 0:v:0 -map 1:a:0 -c:v copy \
  -af "loudnorm=I=-14:TP=-1.5:LRA=11,afade=t=in:d=0.3,afade=t=out:st=57:d=3" -ar 48000 -c:a aac -b:a 256k -t 60 -movflags +faststart "$OUT"
ffprobe -v error -show_entries stream=codec_type,width,height,avg_frame_rate -show_entries format=duration -of csv=p=0 "$OUT"
ffmpeg -hide_banner -i "$OUT" -vn -af ebur128=framelog=quiet:peak=true -f null - 2>&1 </dev/null | grep -E "I:|Peak:"
