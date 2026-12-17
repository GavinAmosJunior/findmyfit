#!/bin/zsh
# Gives the iPhone icon Apple's three looks (default, dark, tinted) as one
# 1024 px set; Xcode makes every other size. Run after flutter_launcher_icons.
set -e
cd "$(dirname "$0")/../.."
SET=ios/Runner/Assets.xcassets/AppIcon.appiconset
rm -f $SET/*.png
for v in "" _dark _tinted; do
  # The App Store wants icons without an alpha channel.
  ffmpeg -y -loglevel error -i assets/icon/app_icon$v.png -pix_fmt rgb24 $SET/AppIcon$v.png
done
cat > $SET/Contents.json <<'JSON'
{
  "images" : [
    { "filename" : "AppIcon.png", "idiom" : "universal", "platform" : "ios", "size" : "1024x1024" },
    { "appearances" : [ { "appearance" : "luminosity", "value" : "dark" } ], "filename" : "AppIcon_dark.png", "idiom" : "universal", "platform" : "ios", "size" : "1024x1024" },
    { "appearances" : [ { "appearance" : "luminosity", "value" : "tinted" } ], "filename" : "AppIcon_tinted.png", "idiom" : "universal", "platform" : "ios", "size" : "1024x1024" }
  ],
  "info" : { "author" : "xcode", "version" : 1 }
}
JSON
echo "iOS icon: default, dark, tinted"
