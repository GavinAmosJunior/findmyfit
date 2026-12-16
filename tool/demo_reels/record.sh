#!/bin/zsh
# Records integration_test/demo_reel_test.dart on the iPhone Simulator and
# cuts it into three clips: closet, shuffle, laundry (MP4, portrait).
#   tool/demo_reels/record.sh [simulator udid]
set -e
cd "$(dirname "$0")/../.."
UDID=${1:-1DD9D20D-433B-4A18-A823-22C179F55B46}
OUT=build/demo_reels
mkdir -p $OUT showreel
xcrun simctl boot $UDID 2>/dev/null || true
xcrun simctl bootstatus $UDID -b >/dev/null
xcrun simctl status_bar $UDID override --time 9:41 --dataNetwork wifi --wifiMode active --wifiBars 3 --cellularMode active --cellularBars 4 --batteryState charged --batteryLevel 100
now() { python3 -c 'import time; print(int(time.time() * 1000))'; }

xcrun simctl io $UDID recordVideo --codec=h264 --force $OUT/raw.mov 2>$OUT/rec.log &
REC=$!
sleep 1
START=$(now)
flutter test integration_test/demo_reel_test.dart -d $UDID 2>&1 | tee $OUT/log.txt
kill -INT $REC
wait $REC || true

for name in closet shuffle laundry; do
  s=$(grep -o "REEL [0-9]* $name-start" $OUT/log.txt | awk '{print $2}')
  e=$(grep -o "REEL [0-9]* $name-end" $OUT/log.txt | awk '{print $2}')
  from=$(python3 -c "print(max(0, ($s - $START) / 1000 - 0.2))")
  len=$(python3 -c "print(($e - $s) / 1000 + 0.6)")
  ffmpeg -y -loglevel error -ss $from -i $OUT/raw.mov -t $len -an -c:v libx264 -preset slow -crf 16 -pix_fmt yuv420p -r 60 -movflags +faststart "showreel/FindMyFit-$name.mp4"
  echo "showreel/FindMyFit-$name.mp4 ($len s)"
done
