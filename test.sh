#!/bin/bash
# Runs the app in a new, temporary iPhone simulator with six made-up photos and checks the list.
# Usage: ./test.sh [screenshot.png] [en|ko]
# Needs Xcode with an iOS simulator, and exiftool. Your own photos are never used.
set -euo pipefail
cd "$(dirname "$0")"
command -v exiftool >/dev/null || { echo "exiftool is needed"; exit 1; }
ID=com.example.photoplaces   # used for the test build, whatever name you chose in Xcode
SHOT=${1:-}
[ "${2:-en}" = ko ] && LANGUAGE=(-AppleLanguages "(ko)" -AppleLocale ko_KR) || LANGUAGE=(-AppleLanguages "(en)" -AppleLocale en_GB)
WORK=$(mktemp -d)
SIM=$(xcrun simctl create PhotoPlacesTest "iPhone 17")
trap 'xcrun simctl shutdown "$SIM" >/dev/null 2>&1 || true; xcrun simctl delete "$SIM"; rm -r "$WORK"' EXIT

xcodebuild -quiet -project PhotoPlaces.xcodeproj -target PhotoPlaces -configuration Debug \
  -sdk iphonesimulator build PRODUCT_BUNDLE_IDENTIFIER="$ID" SYMROOT="$WORK/build" OBJROOT="$WORK/obj" &
BUILD=$!

python3 - "$WORK" <<'PY'
import struct, sys, zlib
def chunk(t, d): return struct.pack('>I', len(d)) + t + d + struct.pack('>I', zlib.crc32(t + d))
for i in range(6):
    rows = (b'\0' + bytes((40 * i, 120, 200 - 30 * i)) * 320) * 240
    open(f'{sys.argv[1]}/{i}.png', 'wb').write(b'\x89PNG\r\n\x1a\n' + chunk(b'IHDR', struct.pack('>IIBBBBB', 320, 240, 8, 2, 0, 0, 0))
        + chunk(b'IDAT', zlib.compress(rows)) + chunk(b'IEND', b''))
PY
photo() { # number, time, zone, then latitude and longitude if it has a place
  sips -s format jpeg "$WORK/$1.png" --out "$WORK/$1.jpg" >/dev/null
  local place=()
  [ $# -gt 3 ] && place=(-GPSLatitude="$4" -GPSLatitudeRef="$4" -GPSLongitude="$5" -GPSLongitudeRef="$5")
  exiftool -q -overwrite_original -DateTimeOriginal="$2" -OffsetTimeOriginal="$3" ${place[@]+"${place[@]}"} "$WORK/$1.jpg"
}
photo 0 "2025:03:01 08:00:00" +09:00 37.5 127.0        # still February in UTC
photo 1 "2025:03:14 12:00:00" +00:00 51.5055 -0.0754
photo 2 "2025:03:20 18:30:00" +00:00 51.5194 -0.127
photo 3 "2025:03:21 09:00:00" +00:00                   # no place
photo 4 "2025:06:10 09:00:00" +01:00 51.5076 -0.0994
photo 5 "2024:03:10 09:00:00" +09:00 37.5 127.0        # another year

xcrun simctl boot "$SIM"; xcrun simctl bootstatus "$SIM" >/dev/null
for i in 0 1 2 3 4 5; do xcrun simctl addmedia "$SIM" "$WORK/$i.jpg"; done
wait "$BUILD"
xcrun simctl install "$SIM" "$WORK/build/Debug-iphonesimulator/PhotoPlaces.app"
xcrun simctl privacy "$SIM" grant photos "$ID"
LIST="$(xcrun simctl get_app_container "$SIM" "$ID" data)/Documents/list"

check() { # from, to, expected photos
  if [ -f "$LIST/places.csv" ]; then rm "$LIST/places.csv"; fi
  xcrun simctl launch --terminate-running-process "$SIM" "$ID" -from "$1" -to "$2" "${LANGUAGE[@]}" >/dev/null
  for _ in $(seq 20); do [ -f "$LIST/places.csv" ] && break; sleep 1; done
  if diff <(printf '%s\n' "taken_at,lat,lon,file" "${@:3}") "$LIST/places.csv"; then echo "ok: $1 to $2"; else echo "FAILED: $1 to $2"; exit 1; fi
}
MARCH=("2025-02-28T23:00:00Z,37.5,127.0,photo-1" "2025-03-14T12:00:00Z,51.5055,-0.0754,photo-2" "2025-03-20T18:30:00Z,51.5194,-0.127,photo-3")
check 2025-03-01 2025-03-31 "${MARCH[@]}"
if [ -n "$SHOT" ]; then sleep 2; xcrun simctl io "$SIM" screenshot "$SHOT" >/dev/null 2>&1; fi
check 2025-03-01 2025-12-31 "${MARCH[@]}" "2025-06-10T08:00:00Z,51.5076,-0.0994,photo-4"
if xattr "$LIST" | grep com_apple_backup_excludeItem >/dev/null; then echo "ok: kept out of backups"; else echo "FAILED: backups"; exit 1; fi
# A simple word search, not proof. Comments are left out, since they name the calls the app does not use.
CODE=$(grep -vE '^[[:space:]]*//' App/*.swift)
[ -n "$CODE" ] || { echo "FAILED: no code found"; exit 1; }
if grep -E "URLSession|NWConnection|PHImageManager|PHAssetResource|performChanges|deleteAssets" <<<"$CODE"; then echo "FAILED: unexpected API"; exit 1; fi
echo "ok: none of the known networking, image or editing calls were found"
