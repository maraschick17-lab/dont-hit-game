#!/usr/bin/env bash
# Private demo-only physical QA handoff; never signs or uploads.
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"
[[ $# == 2 ]] || { echo 'Usage: bash ios/prepare-testflight.sh approved-icon.png unused-build-number' >&2; exit 2; }
icon="$1"
build="$2"
[[ "$build" =~ ^[1-9][0-9]*$ && "$build" != 500001 && "$build" != 500002 ]]
cmp "$icon" ios/approved-app-icon.png
# All candidate source files must match the exact independently tested QA tree.
test "$(git hash-object '.github/workflows/internal-testflight-upload.yml')" = '532172672d53f170ab0b4350c07307a0b62e1f01'
test "$(git hash-object '.github/workflows/pending-score-recovery-qa.yml')" = 'b028b593e5c9997fcb3e1c775626b59905af645d'
test "$(git hash-object '.github/workflows/physical-ad-qa.yml')" = 'f8cccc975d66bd6d724424a1728d5d1bfd862bba'
test "$(git hash-object '.github/workflows/support-privacy-qa.yml')" = 'b8dabe8d30fe95dab0be5c7cb46ecc5420e36574'
test "$(git hash-object '.github/workflows/v413-traffic-qa.yml')" = '356ca12a4ecd4f5f6c6e6ebf3d312aa32abc7a09'
test "$(git hash-object '.github/workflows/v414-endless-qa.yml')" = '89ff3e3a373ae6a06b8657744104fe8f507c3126'
test "$(git hash-object '.github/workflows/v415-lane-mileage-qa.yml')" = '1377203cfceece90c3b05383b11f4643ceea1f64'
test "$(git hash-object '.github/workflows/v417-orbit-qa.yml')" = '1d46c1b316df40537fe7a25e9b3c2fa932b0ad53'
test "$(git hash-object '.github/workflows/v418-orbit-collection-qa.yml')" = '967f8811724fd827a27e0cc8b3d9071c2ffe3ad6'
test "$(git hash-object '.github/workflows/v419-connectivity-qa.yml')" = '453f5b4c380deb9a873c915e96e3ab10c9442fba'
test "$(git hash-object '.github/workflows/v420-daily-campaign-qa.yml')" = 'c7539d78a66433f1cfa5268f1c310a6a920832d7'
test "$(git hash-object '.github/workflows/v421-weekly-progress-qa.yml')" = 'db0b443ad57d77048dd5157b66bb42fe7d67ca03'
test "$(git hash-object '.github/workflows/v422-native-release.yml')" = '91ad2426e026b6f72166fa7935e56b993e669784'
test "$(git hash-object '.github/workflows/v422-orbit-destinations-qa.yml')" = '3f4788e038912a924dc1998ff3842798b79cb229'
test "$(git hash-object '.github/workflows/v423-fuel-feedback-qa.yml')" = '4634892342062d7bd51351217af64b02a6de4edc'
test "$(git hash-object 'README.md')" = 'b4f829a5c899fa230670795371cdf749a40d97fd'
test "$(git hash-object 'icon.svg')" = '950a2845d1238da13f4ec07b7445df9d602830f5'
test "$(git hash-object 'index.html')" = 'c23fa000f8a53cdd3788a794adbf6fd1897b9768'
test "$(git hash-object 'ios/.gitignore')" = '1acc7f78217eb914420916405298051825f89afc'
test "$(git hash-object 'ios/AD-PRIVACY-REVIEW-DRAFT.md')" = '887613b8c96873bbaa357a2d467a1194ce6e1094'
test "$(git hash-object 'ios/App/AppDelegate.swift')" = 'df534119531747eb48d18cf4211e3365bb2c0db8'
test "$(git hash-object 'ios/App/RewardedAds.swift')" = 'e9e8a82a26514560d3aa66564249b97a5560e443'
test "$(git hash-object 'ios/LAUNCH-READINESS-v422.md')" = 'fc273b44e8721681f1db8301189180502fc90764'
test "$(git hash-object 'ios/REWARDED-ADS-READINESS.md')" = '92f53773cb1a016b723a679e0eba8348506eefb8'
test "$(git hash-object 'ios/UITests/OfflineSmoke.swift')" = 'cb3ada3500e73a8b70d535a4f37bc865e6ab19d4'
test "$(git hash-object 'ios/UITests/RewardedProviderSmoke.swift')" = '22153cef57e3d29e938f08c43e243351b9d75847'
test "$(git hash-object 'ios/approved-app-icon.png')" = '1ad6e1d3e8fd0f8d74221aff7917037cfd112e31'
test "$(git hash-object 'ios/project.yml')" = 'c3d54c84d8be0f074f5e77180a33efe58a12d962'
test "$(git hash-object 'ios/qa/PHYSICAL-AD-QA-HANDOFF.md')" = 'b69b13111a3d143f64474612c09ab6afdbf75c80'
test "$(git hash-object 'ios/qa/export-store-captures.py')" = '36412ea52a2171e745d5695933491b88f586b559'
test "$(git hash-object 'ios/qa/isolated-score-server.mjs')" = '64444a6483f589d874016f87f3c645d1c5247e53'
test "$(git hash-object 'ios/qa/native-campaign-driver.cjs')" = '1b83bc78821294f86bbf91bdcddaaf20664afe45'
test "$(git hash-object 'ios/qa/prepare-physical-ad-qa.sh')" = '8428797611a848c018b9da6772ece25b90a7eafc'
test "$(git hash-object 'ios/release/distribution-upload.yml.template')" = '02ef2a1b7038c0737bd3987b9be5d8a88db4d8cd'
test "$(git hash-object 'ios/release/prepare-distribution.sh')" = 'e2c8551c15f34db93765d8cd71963731456bcab6'
test "$(git hash-object 'ios/release/sign-upload-distribution.sh')" = '5397d5de26cdb32442cc983a91a56ad6e8101baa'
test "$(git hash-object 'leaderboard.js')" = 'a9cdfae8f01f9a61b70683bb72dad99a66129937'
test "$(git hash-object 'manifest.webmanifest')" = '9e1e0ae74d905ee8f563e3e3d0d6ad97a2875c92'
test "$(git hash-object 'privacy.html')" = '2b4780da6bf031b854c6ce6cd5208692a5dd08e4'
test "$(git hash-object 'reachability.txt')" = 'fa1acc3b51f396f486b9367f6efae512176c81fb'
test "$(git hash-object 'render.yaml')" = 'a7fdda331ad3470b207b0822e62f4d9b3e16f057'
test "$(git hash-object 'scores/package-lock.json')" = 'a8ffb68bddde6188898c200ac4da687b8e2272d9'
test "$(git hash-object 'scores/package.json')" = 'a0d9820de326b1b4091cf0002ccdb9fc19dde598'
test "$(git hash-object 'scores/server.js')" = '530a522e6755a03245d72f22631d23b24c9cfec9'
test "$(git hash-object 'support.html')" = 'f771d384c19a5c25f02d9bc308b8d1aa79ca3b55'
test "$(git hash-object 'test.cjs')" = '220d61e3927205db89bf5a0e99daf4c2a5b75feb'
test "$(git hash-object 'tests/connectivity-mobile.cjs')" = '17eb2c9fe9173d439916411fb9c3c1fee15033f8'
test "$(git hash-object 'tests/daily-campaign-mobile.cjs')" = '196019d93effe367bd9609b10eca076bb55507dd'
test "$(git hash-object 'tests/endless-fuel-route.cjs')" = 'a92729d83f55745a5016e5abb014edc307f7fb94'
test "$(git hash-object 'tests/endless-orbit-smoke.cjs')" = '95a74589b9f4a770aecf5dabbcd93df3e8b4f8d2'
test "$(git hash-object 'tests/fuel-feedback.cjs')" = 'cf4a0bb23b96803efb1b80b41505a49841eb7d94'
test "$(git hash-object 'tests/lane-mileage-touch.cjs')" = '11e107c296920ed05573049b71a662f18eb0e2ea'
test "$(git hash-object 'tests/lane-mileage.cjs')" = 'b3e29d6cb2a4d01c98dddc9482d81db68663667d'
test "$(git hash-object 'tests/leaderboard-recovery.cjs')" = '47cee7235d7f53f39ddfe8b5907eb629e7792cfc'
test "$(git hash-object 'tests/moving-traffic.cjs')" = '565b79ffd7a75356b84776fa4edff1ee8ca9f372'
test "$(git hash-object 'tests/native-save-layout.cjs')" = '6dd3fe3ebc430e1396fc5b1f383e62d10a4d6864'
test "$(git hash-object 'tests/rewarded-fuel.cjs')" = 'f48c80469c3ded081dc172fca9be40a9784204e9'
test "$(git hash-object 'tests/sequential-mobile-smoke.cjs')" = '9f510f3845a5b4fbb48c71bffb10382fea118645'
test "$(git hash-object 'tests/support-mobile.cjs')" = 'e6314ca580a5e372fc50e12f7a8f861ca64d3fcc'
test "$(git hash-object 'tests/weekly-progress.cjs')" = '9cb55c17675f4fbb8952f8d0678f64f1fcc36cec'

# Run the unchanged, previously green unsigned QA preparation.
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
assert p['RTOProductionRewardedEnabled'] is False
assert p['GADDelayAppMeasurementInit'] is True
assert '8693607094016406' not in repr(p)
print('Verified private physical demo-only metadata and requested build number.')
PY
strings "$app/RushToOrbit" > /tmp/rto-handoff-qa-strings.txt
for marker in 'PRIVATE AD QA' 'game-save-physical-ad-qa.json' 'pending-campaign-physical-ad-qa.json'; do grep -Fq "$marker" /tmp/rto-handoff-qa-strings.txt; done
test -s "$app/Assets.car"
echo "Unsigned physical QA build 4.23 ($build); NOT installable, no upload or Apple build reservation."
