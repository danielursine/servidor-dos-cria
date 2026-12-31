#!/bin/bash
# Filma um cenário de prova COM SOM: testes/filmar.sh CENARIO SAIDA.mp4   (GODOT aponta para o executável)
# O Godot grava quadro e som juntos; os trechos de montagem do palco são cortados pelas marcas CORTE que o cenário imprime.
set -e
T=$(mktemp -d); G=${GODOT:-godot}; export XDG_DATA_HOME=$T/dados
xvfb-run -a -s "-screen 0 960x540x24" "$G" --path "$(dirname "$0")/.." --rendering-driver opengl3 --audio-driver Dummy --resolution 960x540 --fixed-fps 24 --write-movie $T/f.avi res://testes/prova.tscn -- cenario=$1 saida=$T > $T/log 2>&1 || true
grep -E "SCRIPT ERROR|CORTE|INFO|FIM" -A1 $T/log | head -60
python3 - "$T" "$2" <<'P'
import re, subprocess, sys
t, sai = sys.argv[1:]; de = None; tr = []
for l in open(t + "/log", errors="ignore"):
    m = re.match(r"CORTE (abre|fecha) (\d+)", l)
    if m and m[1] == "abre": de = int(m[2]) / 24
    elif m and de is not None: tr.append((de, int(m[2]) / 24)); de = None
f = "".join(f"[0:v]trim={a}:{b},setpts=PTS-STARTPTS[v{i}];[0:a]atrim={a}:{b},asetpts=PTS-STARTPTS,afade=t=in:d=0.15,afade=t=out:st={b-a-.2}:d=0.2[a{i}];" for i, (a, b) in enumerate(tr))
f += "".join(f"[v{i}][a{i}]" for i in range(len(tr))) + f"concat=n={len(tr)}:v=1:a=1[v][a]"
subprocess.run(["ffmpeg", "-y", "-v", "error", "-i", t + "/f.avi", "-filter_complex", f, "-map", "[v]", "-map", "[a]", "-c:v", "libx264", "-crf", "28", "-preset", "veryfast", "-pix_fmt", "yuv420p", "-c:a", "aac", "-b:a", "128k", "-movflags", "+faststart", sai], check=True)
P
cp $T/log "${2%.mp4}.log"; rm -rf $T; ls -la "$2"
