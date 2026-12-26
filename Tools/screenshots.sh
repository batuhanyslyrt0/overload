#!/usr/bin/env bash
# Takes the App Store screenshots (6.9" and 6.3", Turkish) in the simulator with sample data.
# Run from the project folder:  Tools/screenshots.sh
set -euo pipefail

DEVICE_NAME="${DEVICE_NAME:-iPhone 18 Pro Max}"
OUT="Docs/AppStore/Screenshots"
DERIVED="${TMPDIR:-/tmp}/overload-screenshots"
BUNDLE="com.batuhan.overload"

DEVICE=$(xcrun simctl list devices available | grep -m1 "    $DEVICE_NAME (" | sed -E 's/.*\(([0-9A-F-]{36})\).*/\1/')
[ -n "$DEVICE" ] || { echo "Simulator '$DEVICE_NAME' not found"; exit 1; }

xcodebuild -project Overload.xcodeproj -scheme Overload -configuration Debug \
  -destination "id=$DEVICE" -derivedDataPath "$DERIVED" CODE_SIGNING_ALLOWED=NO build -quiet

xcrun simctl boot "$DEVICE" 2>/dev/null || true
xcrun simctl bootstatus "$DEVICE" -b >/dev/null
xcrun simctl ui "$DEVICE" appearance light
xcrun simctl status_bar "$DEVICE" override --time "9:41" --batteryState discharging \
  --batteryLevel 100 --wifiBars 3 --cellularMode active --cellularBars 4 --operatorName ""
xcrun simctl uninstall "$DEVICE" "$BUNDLE" 2>/dev/null || true
xcrun simctl install "$DEVICE" "$DERIVED/Build/Products/Debug-iphonesimulator/Overload.app"

shoot() { # screen file
  xcrun simctl terminate "$DEVICE" "$BUNDLE" 2>/dev/null || true
  xcrun simctl launch "$DEVICE" "$BUNDLE" -AppleLanguages "(tr)" -AppleLocale tr_TR -OverloadDemo "$1" >/dev/null
  sleep "${WAIT:-8}"
  mkdir -p "$OUT"
  xcrun simctl io "$DEVICE" screenshot "$OUT/$2.png" >/dev/null
  echo "  $OUT/$2.png"
}

# The first launch after installing is slow; warm the app up once.
xcrun simctl launch "$DEVICE" "$BUNDLE" -OverloadDemo today >/dev/null
sleep 25

shoot today 1-bugun
shoot workout 2-antrenman
shoot coach 3-chatgpt
shoot exercise 4-hareket
shoot library 5-favoriler
shoot body 6-vucut

xcrun simctl status_bar "$DEVICE" clear

# 6.3" (1206x2622) copies; JPEG has no alpha.
mkdir -p "Docs/AppStore/Screenshots-6.3in"
rm -f Docs/AppStore/Screenshots-6.3in/*.jpg
for f in "$OUT"/*.png; do
  name=$(basename "$f" .png)
  sips -z 2622 1206 -s format jpeg -s formatOptions 95 "$f" \
    --out "Docs/AppStore/Screenshots-6.3in/$name-1206x2622.jpg" >/dev/null
done
echo "Done."
