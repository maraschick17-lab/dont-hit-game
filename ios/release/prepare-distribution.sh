#!/usr/bin/env bash
# Run in a fresh owner-controlled checkout on macOS. No signing or upload here.
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"
[[ $# == 2 ]] || { echo 'Usage: bash ios/release/prepare-distribution.sh /absolute/path/to/approved-icon.png unused-build-number' >&2; exit 2; }
icon="$1"
build="$2"
[[ "$icon" = /* && -f "$icon" ]] || { echo 'An absolute path to the Dot-approved icon PNG is required.' >&2; exit 2; }
[[ "$build" =~ ^[1-9][0-9]*$ ]] || { echo 'Use an unused positive integer build number.' >&2; exit 2; }
command -v xcodegen >/dev/null
command -v xcodebuild >/dev/null
sdk="$(xcrun --sdk iphoneos --show-sdk-version)"
[[ "${sdk%%.*}" -ge 26 ]] || { echo 'iOS SDK 26+ required.' >&2; exit 2; }
# Keep the vetted native web assets untouched.
! grep -Fq '__nativeCampaignQAEnabled' index.html
grep -Fq 'v4.23' index.html
# An unsigned distribution-capable archive must remain inert until the
# separately approved production marker is deployed. No paid features.
printf '%s\n' 'rush-to-orbit-ads-v1:disabled' | cmp - ad-activation.txt
python3 - <<'PY_NO_IAP'
import pathlib, re
web = pathlib.Path('index.html').read_text()
assert not re.search(r'\b(?:purchase|purchases|storekit|real.money|payment|checkout|subscription)\b', web, re.I), 'Unexpected real-money purchase UI'
native = '\n'.join(p.read_text() for p in pathlib.Path('ios/App').glob('*.swift'))
assert 'AppTransaction.shared' in native, 'Preserve verified App Store provenance'
assert not re.search(r'\b(?:SKPaymentQueue|SKPayment|SKProductsRequest|Product\.products|Transaction\.updates|AppStore\.sync)\b|\.purchase\s*\(', native), 'Unexpected StoreKit purchase path'
print('Ads-only launch source audit passed; StoreKit AppTransaction provenance retained.')
PY_NO_IAP
mkdir -p ios/App/Web ios/App/Assets.xcassets/AppIcon.appiconset
cp index.html leaderboard.js manifest.webmanifest icon.svg reachability.txt ios/App/Web/
python3 - "$icon" "$build" <<'PY'
import json, pathlib, shutil, struct, sys
icon = pathlib.Path(sys.argv[1])
raw = icon.read_bytes()
assert raw[:8] == b'\x89PNG\r\n\x1a\n' and raw[12:16] == b'IHDR', 'Expected PNG'
w,h,depth,color = struct.unpack('>IIBB', raw[16:26])
assert (w,h,depth,color) == (1024,1024,8,2), 'Use 1024x1024 8-bit RGB PNG, no alpha'
offset=8
while offset+12 <= len(raw):
    n=int.from_bytes(raw[offset:offset+4],'big')
    assert raw[offset+4:offset+8] != b'tRNS', 'No transparent pixels'
    offset+=n+12
folder=pathlib.Path('ios/App/Assets.xcassets')
(folder/'Contents.json').write_text(json.dumps({'info':{'author':'xcode','version':1}}))
shutil.copyfile(icon,folder/'AppIcon.appiconset/AppIcon.png')
(folder/'AppIcon.appiconset/Contents.json').write_text(json.dumps({'images':[{'filename':'AppIcon.png','idiom':'universal','platform':'ios','size':'1024x1024'}],'info':{'author':'xcode','version':1}}))
p=pathlib.Path('ios/project.yml')
s=p.read_text()
def replace(old,new):
    global s
    assert s.count(old)==1, 'Unexpected project format: '+old
    s=s.replace(old,new)
replace('CURRENT_PROJECT_VERSION: "6"', 'CURRENT_PROJECT_VERSION: "'+sys.argv[2]+'"')
replace('        TARGETED_DEVICE_FAMILY: "1"','        TARGETED_DEVICE_FAMILY: "1"\n        DEVELOPMENT_TEAM: TFNH5R2U6N\n        CODE_SIGN_STYLE: Automatic')
# Ordinary Debug and internal QA builds retain the checked-in false flag.
# Only this generated distribution project may be capable of future ads.
# A verified production AppTransaction and disabled-by-default HTTPS marker
# are still required at runtime; no SDK requests from TestFlight.
replace('        RTOProductionRewardedEnabled: false', '        RTOProductionRewardedEnabled: true')
replace('        RTOProductionInterstitialUnitVerified: false', '        RTOProductionInterstitialUnitVerified: true')
replace('        RTOProductionCrashFormatsVerified: false', '        RTOProductionCrashFormatsVerified: true')
pathlib.Path('ios/project-distribution.yml').write_text(s)
PY
(cd ios && xcodegen generate --spec project-distribution.yml)
# No credentials or provisioning access; unsigned compilation only.
xcodebuild -project ios/RushToOrbit.xcodeproj -scheme RushToOrbit -configuration Release -sdk iphoneos -destination 'generic/platform=iOS' -derivedDataPath ios/DeviceDerivedData CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO build
app=ios/DeviceDerivedData/Build/Products/Release-iphoneos/RushToOrbit.app
for asset in index.html leaderboard.js manifest.webmanifest icon.svg reachability.txt; do
  cmp "$asset" "$app/Web/$asset" || { echo "Bundle asset mismatch: $asset" >&2; exit 1; }
done
assert_plist() {
  local key="$1" expected="$2" actual
  actual="$(/usr/libexec/PlistBuddy -c "Print $key" "$app/Info.plist")"
  [[ "$actual" == "$expected" ]] || { echo "Bundle metadata mismatch: $key expected=$expected actual=$actual" >&2; exit 1; }
  echo "Verified $key: $actual"
}
assert_plist CFBundleIdentifier com.maraschick.rushtoorbit
assert_plist CFBundleVersion "$build"
assert_plist CFBundleShortVersionString 4.23
assert_plist GADApplicationIdentifier 'ca-app-pub-8693607094016406~7461302905'
assert_plist RTOProductionRewardedUnit 'ca-app-pub-8693607094016406/1602792363'
# Capability is not activation: the production identity and HTTPS marker
# must still pass. This unsigned artifact cannot request production ads.
assert_plist RTOProductionRewardedEnabled true
assert_plist RTOProductionInterstitialUnitVerified true
assert_plist RTOProductionCrashFormatsVerified true
assert_plist RTOProductionCrashUnit 'ca-app-pub-8693607094016406/4684879568'
assert_plist GADDelayAppMeasurementInit true
python3 - "$app" <<'PY'
import pathlib, plistlib, sys
app = pathlib.Path(sys.argv[1])
manifests = sorted(app.rglob('PrivacyInfo.xcprivacy'))
assert manifests, 'Missing bundled SDK privacy manifests'
for path in manifests:
    data = plistlib.loads(path.read_bytes())
    assert isinstance(data, dict), 'Invalid privacy manifest'
    print('Privacy manifest:', path.relative_to(app))
    print('  Tracking declared:', data.get('NSPrivacyTracking', 'unspecified'))
    for entry in data.get('NSPrivacyCollectedDataTypes', []):
        print('  Collected:', entry.get('NSPrivacyCollectedDataType'),
              'linked:', entry.get('NSPrivacyCollectedDataTypeLinked'),
              'tracking:', entry.get('NSPrivacyCollectedDataTypeTracking'),
              'purposes:', entry.get('NSPrivacyCollectedDataTypePurposes'))
    for entry in data.get('NSPrivacyAccessedAPITypes', []):
        print('  Required reason:', entry.get('NSPrivacyAccessedAPIType'),
              entry.get('NSPrivacyAccessedAPITypeReasons'))
# Inventory is evidence for review, not an automatic compliance declaration.
PY
test -s "$app/Assets.car" || { echo 'Missing compiled asset catalog' >&2; exit 1; }
test -s "$app/AppIcon60x60@2x.png" || { echo 'Missing compiled iPhone icon' >&2; exit 1; }
echo 'Unsigned preflight complete; not installable. In owner-authenticated Xcode choose Product > Archive, then Distribute App > App Store Connect (not Internal Only). Never commit generated files or signing assets.'
