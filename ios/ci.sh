#!/bin/bash
# Run from ios/ on a Mac with Xcode 26 or later and an installed iPhone runtime.
set -euo pipefail
OUT="${RUNNER_TEMP:-$(mktemp -d)}/YaoShiBuild"
stage="${1:-all}"
case "$stage" in
    all|device|simulator|test) ;;
    *) echo 'Expected all, device, simulator or test' >&2; exit 2 ;;
esac
PRODUCTS="$OUT/export"
mkdir -p "$PRODUCTS" "$OUT/unsigned/Payload"
BASE=(-project YaoShi.xcodeproj -scheme YaoShi -derivedDataPath "$OUT/Derived")
if [[ "$stage" == all || "$stage" == device ]]; then
plutil -lint YaoShi/Info.plist
xcodebuild -list -project YaoShi.xcodeproj
echo "::group::Build for physical devices without signing"
xcodebuild "${BASE[@]}" -configuration Release -destination 'generic/platform=iOS' \
    CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO -quiet build
APP="$OUT/Derived/Build/Products/Release-iphoneos/YaoShi.app"
test -f "$APP/YaoShi"
test -f "$APP/bell.wav"
test -f "$APP/Assets.car"
test ! -f "$APP/embedded.mobileprovision"
ditto "$APP" "$OUT/unsigned/Payload/YaoShi.app"
ditto -c -k --keepParent --norsrc "$OUT/unsigned/Payload" "$PRODUCTS/YaoShi-iOS-unsigned.ipa"
(cd "$PRODUCTS" && shasum -a 256 YaoShi-iOS-unsigned.ipa > SHA256SUMS.txt)
echo "::endgroup::"
fi
if [[ "$stage" == all || "$stage" == simulator ]]; then
DEVICE=$(xcrun simctl list devices available --json | python3 -c '
import json,sys
items=[]
for runtime,ds in json.load(sys.stdin)["devices"].items():
    if ".iOS-" not in runtime: continue
    ver=tuple(int(s) for s in runtime.split(".iOS-")[-1].split("-") if s.isdigit())
    for d in ds:
        if d["name"].startswith("iPhone") and d.get("isAvailable",False):
            items.append((ver,d["name"] in ("iPhone 17","iPhone 16","iPhone 15"),d["name"].endswith(" Pro"),d["udid"]))
if not items:sys.exit("No available iPhone simulator in this Xcode installation")
print(max(items)[-1])')
echo "Using simulator $DEVICE"
echo "$DEVICE" > "$OUT/device-id"
xcrun simctl boot "$DEVICE" || xcrun simctl list devices | grep -F "$DEVICE" | grep -F '(Booted)'
xcodebuild "${BASE[@]}" -configuration Debug -destination "platform=iOS Simulator,id=$DEVICE" \
    -parallel-testing-enabled NO build-for-testing -quiet
SIM="$OUT/Derived/Build/Products/Debug-iphonesimulator/YaoShi.app"
ditto -c -k --keepParent --norsrc "$SIM" "$PRODUCTS/YaoShi-Simulator.zip"
xcrun simctl bootstatus "$DEVICE"
xcrun simctl install "$DEVICE" "$SIM"
for screen in home stock editor empty; do
    args=(-demo)
    case "$screen" in
        stock) args+=(-stock) ;;
        editor) args+=(-editor) ;;
        empty) args=(-uiTest) ;;
    esac
    xcrun simctl launch --terminate-running-process "$DEVICE" cn.solenya.yaoshi "${args[@]}"
    # A cold SwiftUI scene or the editor sheet can take longer than app launch on a hosted Mac.
    sleep 12
    xcrun simctl io "$DEVICE" screenshot "$PRODUCTS/$screen.png"
done
xcrun simctl terminate "$DEVICE" cn.solenya.yaoshi || true
(cd "$PRODUCTS" && shasum -a 256 *.ipa *.zip *.png > SHA256SUMS.txt)
fi
if [[ "$stage" == all || "$stage" == test ]]; then
DEVICE=$(cat "$OUT/device-id")
xcodebuild "${BASE[@]}" -configuration Debug -destination "platform=iOS Simulator,id=$DEVICE" \
    -parallel-testing-enabled NO -resultBundlePath "$OUT/Tests.xcresult" test-without-building
fi
