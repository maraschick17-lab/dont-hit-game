#!/usr/bin/env bash
# Owner QA ONLY. No signing, upload, production score requests or live ads.
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"
# First build the ordinary unsigned candidate to prove this variant is not its default.
bash ios/release/prepare-distribution.sh "$PWD/ios/approved-app-icon.png" 500001
python3 - <<'PY'
import pathlib
p=pathlib.Path('ios/project-distribution.yml')
s=p.read_text()
def replace(old,new):
    global s
    assert s.count(old)==1, 'Unexpected project: '+old
    s=s.replace(old,new)
replace('CURRENT_PROJECT_VERSION: "500001"', 'CURRENT_PROJECT_VERSION: "500002"')
replace('CFBundleDisplayName: RUSH TO ORBIT','CFBundleDisplayName: RTO AD QA')
replace('ca-app-pub-8693607094016406~7461302905','ca-app-pub-3940256099942544~1458002511')
replace('ca-app-pub-8693607094016406/1602792363','ca-app-pub-3940256099942544/1712485313')
replace('ca-app-pub-8693607094016406/4684879568','ca-app-pub-3940256099942544/4411468910')
replace('        RTOProductionRewardedEnabled: true', '        RTOProductionRewardedEnabled: false')
replace('        RTOProductionInterstitialUnitVerified: true', '        RTOProductionInterstitialUnitVerified: false')
replace('        RTOProductionCrashFormatsVerified: true', '        RTOProductionCrashFormatsVerified: false')
replace('        Release:\n          RTO_ADMOB_APP_ID:', '        Release:\n          SWIFT_ACTIVE_COMPILATION_CONDITIONS: "$(inherited) RTO_PHYSICAL_AD_QA"\n          RTO_ADMOB_APP_ID:')
assert 'RTOProductionRewardedEnabled: false' in s
assert '8693607094016406' not in s
pathlib.Path('ios/project-physical-ad-qa.yml').write_text(s)
PY
(cd ios && xcodegen generate --spec project-physical-ad-qa.yml)
xcodebuild -project ios/RushToOrbit.xcodeproj -scheme RushToOrbit -configuration Release -sdk iphoneos -destination 'generic/platform=iOS' -derivedDataPath ios/PhysicalAdQA CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO build
app=ios/PhysicalAdQA/Build/Products/Release-iphoneos/RushToOrbit.app
for asset in index.html leaderboard.js manifest.webmanifest icon.svg reachability.txt; do cmp "$asset" "$app/Web/$asset"; done
python3 - "$app/Info.plist" <<'PY'
import plistlib,sys
with open(sys.argv[1],'rb') as f: p=plistlib.load(f)
assert p['CFBundleIdentifier']=='com.maraschick.rushtoorbit'
assert p['CFBundleDisplayName']=='RTO AD QA'
assert p['CFBundleVersion']=='500002'
assert p['GADApplicationIdentifier']=='ca-app-pub-3940256099942544~1458002511'
assert p['RTOProductionRewardedUnit']=='ca-app-pub-3940256099942544/1712485313'
assert p['RTOProductionCrashUnit']=='ca-app-pub-3940256099942544/4411468910'
assert p['RTOProductionCrashFormatsVerified'] is False
assert p['RTOProductionRewardedEnabled'] is False
assert p['RTOProductionInterstitialUnitVerified'] is False
assert p['GADDelayAppMeasurementInit'] is True
assert '8693607094016406' not in repr(p)
print('Physical QA bundle: demo-only; production disabled; local marker 500002 (not an Apple build).')
PY
# Confirm the compile-gated physical QA branch and separate paths survived optimization.
strings "$app/RushToOrbit" > /tmp/rto-physical-ad-qa-strings.txt
grep -Fq 'game-save-physical-ad-qa.json' /tmp/rto-physical-ad-qa-strings.txt
grep -Fq 'pending-campaign-physical-ad-qa.json' /tmp/rto-physical-ad-qa-strings.txt
grep -Fq 'PRIVATE AD QA' /tmp/rto-physical-ad-qa-strings.txt
strings ios/DeviceDerivedData/Build/Products/Release-iphoneos/RushToOrbit.app/RushToOrbit > /tmp/rto-ordinary-strings.txt
! grep -Fq 'PRIVATE AD QA' /tmp/rto-ordinary-strings.txt
echo 'Unsigned physical demo QA compile complete; NOT installable or distribution-ready. Owner-protected private signing is a separate decision.'
