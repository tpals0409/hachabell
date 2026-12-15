#!/bin/sh
# 실제 iPhone에 하차벨을 깔고 열기(install), 탑승 기록을 Mac으로 꺼내기(pull).
# 사용: sh implementation/ios/tools/device.sh install
#       sh implementation/ios/tools/device.sh pull <Mac에 둘 파일>
# iPhone은 케이블로 Mac에 꽂고 "이 컴퓨터를 신뢰"와 개발자 모드를 켠 상태.
set -e
cd "$(dirname "$0")/.."
OUT=../../scratchpad/devices.json
xcrun devicectl list devices --json-output "$OUT" >/dev/null
ID=$(python3 -I -c 'import json,sys
for d in json.load(open(sys.argv[1]))["result"]["devices"]:
    h=d.get("hardwareProperties",{})
    if h.get("platform")=="iOS" and h.get("reality")=="physical" and d.get("connectionProperties",{}).get("tunnelState")!="unavailable":
        print(h["udid"]); break' "$OUT")
[ -n "$ID" ] || { echo "연결된 iPhone 없음. 케이블로 꽂고 잠금을 푼 뒤 다시 실행."; exit 1; }
case "$1" in
install)
  xcodebuild -project Hachabell.xcodeproj -scheme Hachabell -configuration Debug \
    -destination "id=$ID" -derivedDataPath ../../scratchpad/dd-device -allowProvisioningUpdates build \
    > ../../scratchpad/device-build.log 2>&1 || { grep -E "error" ../../scratchpad/device-build.log | sort -u; exit 1; }
  xcrun devicectl device install app --device "$ID" ../../scratchpad/dd-device/Build/Products/Debug-iphoneos/Hachabell.app
  xcrun devicectl device process launch --device "$ID" app.hachabell.ios ;;
pull)
  xcrun devicectl device copy from --device "$ID" --domain-type appDataContainer \
    --domain-identifier app.hachabell.ios --source Documents/ride-log.csv --destination "$2"
  cat "$2" ;;
*) echo "install 또는 pull <파일>"; exit 1 ;;
esac
