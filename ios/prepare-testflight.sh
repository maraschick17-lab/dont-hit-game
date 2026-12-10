#!/usr/bin/env bash
# Private demo-only physical QA handoff; never signs or uploads.
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"
[[ $# == 2 ]] || { echo 'Usage: bash ios/prepare-testflight.sh approved-icon.png unused-build-number' >&2; exit 2; }
icon="$1"
build="$2"
[[ "$build" =~ ^[1-9][0-9]*$ && "$build" != 500001 && "$build" != 500002 ]]
cmp "$icon" ios/approved-app-icon.png
# Exact unsigned physical QA source, CI run 48481381220 passed.
source=edd3f2e415d4dbc11b596f81b29c948a2d4368e1
git merge-base --is-ancestor "$source" HEAD
expected="$(printf '%s\n' .github/workflows/internal-testflight-upload.yml ios/prepare-testflight.sh ios/sign-upload-testflight.sh | LC_ALL=C sort)"
actual="$(git diff --name-only --no-renames "$source" HEAD | LC_ALL=C sort)"
[[ "$actual" == "$expected" ]] || { echo 'Unexpected changes vs exact unsigned physical QA source' >&2; exit 2; }
[[ -z "$(git status --porcelain --untracked-files=no)" ]] || { echo 'Tracked source changed after checkout' >&2; exit 2; }
# Run unsigned QA preparation for the consolidated candidate and isolated physical overlay.
bash ios/qa/prepare-physical-ad-qa.sh
# Use the owner-selected Apple build number, not the local QA marker.
# The archive step uses the same explicit override.
xcodebuild -project ios/RushToOrbit.xcodeproj -scheme RushToOrbit -configuration Release -sdk iphoneos -destination 'generic/platform=iOS' -derivedDataPath ios/PhysicalAdQA CURRENT_PROJECT_VERSION="$build" CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO build
app=ios/PhysicalAdQA/Build/Products/Release-iphoneos/RushToOrbit.app
for asset in index.html leaderboard.js manifest.webmanifest icon.svg reachability.txt; do cmp "$asset" "$app/Web/$asset"; done
python3 - "$app/Info.plist" "$build" <<'PY'
import plistlib,sys
p=plistlib.load(open(sys.argv[1],'rb'))
assert p['CFBundleIdentifier']=='com.maraschick.rushtoorbit'
assert p['CFBundleShortVersionString']=='4.23'
assert p['CFBundleVersion']==sys.argv[2]
assert p['CFBundleDisplayName']=='RTO AD QA'
assert p['GADApplicationIdentifier']=='ca-app-pub-3940256099942544~1458002511'
assert p['RTOProductionRewardedUnit']=='ca-app-pub-3940256099942544/1712485313'
assert p['RTOProductionCrashUnit']=='ca-app-pub-3940256099942544/4411468910'
assert p['RTOProductionCrashFormatsVerified'] is False
assert p['RTOProductionRewardedEnabled'] is False
assert p['RTOProductionInterstitialUnitVerified'] is False
assert p['GADDelayAppMeasurementInit'] is True
assert '8693607094016406' not in repr(p)
print('Verified private physical demo-only metadata and requested build number.')
PY
strings "$app/RushToOrbit" > /tmp/rto-handoff-qa-strings.txt
for marker in 'PRIVATE AD QA' 'game-save-physical-ad-qa.json' 'pending-campaign-physical-ad-qa.json'; do grep -Fq "$marker" /tmp/rto-handoff-qa-strings.txt; done
test -s "$app/Assets.car"
echo "Unsigned physical QA build 4.23 ($build); NOT installable, no upload or Apple build reservation."
