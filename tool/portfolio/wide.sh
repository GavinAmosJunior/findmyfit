#!/bin/bash
# Puts the portrait recordings inside iPhones as wide (16:9), softly
# looping, web-sized videos.
#   tool/portfolio/wide.sh <clips folder> <stage folder> <out folder>
# The stage folder has one.png (3840×2160) and three.png (3840×2400, the
# shape of the site's covers): one or three iPhones on their background,
# and mask.png (the display's shape).
set -e
C=$1; T=$2; O=$3; TMP=$(mktemp -d); trap 'rm -rf "$TMP"' EXIT
mkdir -p "$O"
W=857; H=1863; Y=148; Y3=268; LEFT=273; MID=1492; RIGHT=2711

# Its last half second melts into its first, so the loop has no jump.
loop() {
  local len=${3:-$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$1")}
  local at; at=$(python3 -c "print($len - 1.0)")
  ffmpeg -v error -i "$1" -filter_complex "[0:v]trim=0:${len},setpts=PTS-STARTPTS,fps=30,split[a][b];[a]trim=0.5:${len},setpts=PTS-STARTPTS,settb=AVTB[m];[b]trim=0:0.5,setpts=PTS-STARTPTS,settb=AVTB[s];[m][s]xfade=transition=fade:duration=0.5:offset=${at},scale=${W}:${H}:flags=lanczos,setsar=1[v]" -map "[v]" -c:v libx264 -crf 10 -preset fast -y "$2"
}
END="scale=1920:1080:flags=lanczos,format=yuv420p"
OUT=(-an -c:v libx264 -preset slow -crf 20 -movflags +faststart -y)
one() {
  loop "$C/FindMyFit-$1.mp4" "$TMP/l-$1.mp4"
  # The still pictures never end by themselves, so say how long.
  local len; len=$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$TMP/l-$1.mp4")
  ffmpeg -v error -loop 1 -framerate 30 -i "$T/one.png" -i "$TMP/l-$1.mp4" -loop 1 -framerate 30 -i "$T/mask.png" -filter_complex "[2]format=gray,scale=${W}:${H}[m];[1][m]alphamerge[p];[0][p]overlay=${MID}:${Y}:shortest=1,${END}[v]" -map "[v]" -t "$len" "${OUT[@]}" "$O/$1-in-iphone.mp4"
}
three() {
  for n in closet shuffle laundry; do loop "$C/FindMyFit-$n.mp4" "$TMP/c-$n.mp4" 15.3 & done; wait
  ffmpeg -v error -loop 1 -framerate 30 -i "$T/three.png" -i "$TMP/c-laundry.mp4" -i "$TMP/c-closet.mp4" -i "$TMP/c-shuffle.mp4" -loop 1 -framerate 30 -i "$T/mask.png" -filter_complex "[4]format=gray,scale=${W}:${H},split=3[m1][m2][m3];[1][m1]alphamerge[a];[2][m2]alphamerge[b];[3][m3]alphamerge[c];[0][a]overlay=${LEFT}:${Y3}:shortest=1[x];[x][b]overlay=${MID}:${Y3}:shortest=1[y];[y][c]overlay=${RIGHT}:${Y3}:shortest=1,${END/1080/1200}[v]" -map "[v]" -t 14.7 "${OUT[@]}" "$O/cover-three-iphones.mp4"
}
three & one closet & one shuffle & one laundry & wait
