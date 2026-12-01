#!/usr/bin/env bash
# Private demo-only physical QA handoff; never signs or uploads.
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"
[[ $# == 2 ]] || { echo 'Usage: bash ios/prepare-testflight.sh approved-icon.png unused-build-number' >&2; exit 2; }
icon="$1"
build="$2"
[[ "$build" =~ ^[1-9][0-9]*$ && "$build" != 500001 && "$build" != 500002 ]]
cmp "$icon" ios/approved-app-icon.png
# Consolidated source 1d6f299db14d32525c2baaf224e8461a77cd8bec with documented physical QA overlay.
test "$(git hash-object '.github/workflows/app-ads-qa.yml')" = '9e343b766d78ae79b6c73df6e10e9142ab946296'
test "$(git hash-object '.github/workflows/internal-testflight-preflight.yml')" = '5a7b7ed6f3f717b635f49125424d221da586727f'
test "$(git hash-object '.github/workflows/internal-testflight-upload.yml')" = '7d5fa3317fda41c2051f762a226a46397d5b8e75'
test "$(git hash-object '.github/workflows/pending-score-recovery-qa.yml')" = 'b028b593e5c9997fcb3e1c775626b59905af645d'
test "$(git hash-object '.github/workflows/support-privacy-qa.yml')" = 'b8dabe8d30fe95dab0be5c7cb46ecc5420e36574'
test "$(git hash-object '.github/workflows/v413-traffic-qa.yml')" = '356ca12a4ecd4f5f6c6e6ebf3d312aa32abc7a09'
test "$(git hash-object '.github/workflows/v414-endless-qa.yml')" = '89ff3e3a373ae6a06b8657744104fe8f507c3126'
test "$(git hash-object '.github/workflows/v415-lane-mileage-qa.yml')" = '1377203cfceece90c3b05383b11f4643ceea1f64'
test "$(git hash-object '.github/workflows/v417-orbit-qa.yml')" = '1d46c1b316df40537fe7a25e9b3c2fa932b0ad53'
test "$(git hash-object '.github/workflows/v418-orbit-collection-qa.yml')" = '967f8811724fd827a27e0cc8b3d9071c2ffe3ad6'
test "$(git hash-object '.github/workflows/v419-connectivity-qa.yml')" = '453f5b4c380deb9a873c915e96e3ab10c9442fba'
test "$(git hash-object '.github/workflows/v420-daily-campaign-qa.yml')" = 'c7539d78a66433f1cfa5268f1c310a6a920832d7'
test "$(git hash-object '.github/workflows/v421-weekly-progress-qa.yml')" = 'db0b443ad57d77048dd5157b66bb42fe7d67ca03'
test "$(git hash-object '.github/workflows/v422-native-release.yml')" = '6130346f23d038428dd93e09350dda5316da8ab3'
test "$(git hash-object '.github/workflows/v422-orbit-destinations-qa.yml')" = '3f4788e038912a924dc1998ff3842798b79cb229'
test "$(git hash-object '.github/workflows/v423-fuel-feedback-qa.yml')" = 'af3fea263938f7a23e45970c4916789a5389305b'
test "$(git hash-object '.github/workflows/v423-unsigned-archive.yml')" = '937eaedddc08e566e9610444d5d0a2f70b373c74'
test "$(git hash-object 'README.md')" = 'b4f829a5c899fa230670795371cdf749a40d97fd'
test "$(git hash-object 'ad-activation.txt')" = '91e1d348b56cb8ceb2a713265e36f66a6fae1814'
test "$(git hash-object 'app-ads.txt')" = '35e4313bb9b8df6f349d655435c7e8ad71753ca3'
test "$(git hash-object 'docs/APP-STORE-RELEASE-v423.md')" = '07f5fffd7f7869d5eb05612677fbe01f8e5d848d'
test "$(git hash-object 'icon.svg')" = '950a2845d1238da13f4ec07b7445df9d602830f5'
test "$(git hash-object 'index.html')" = '0ea7b75f761b7d04b12965cd31bf73ca9fe1a9ee'
test "$(git hash-object 'ios/.gitignore')" = '1acc7f78217eb914420916405298051825f89afc'
test "$(git hash-object 'ios/AD-PRIVACY-REVIEW-DRAFT.md')" = '73169bfd44c4b8fe63e230ec168fedc50aa356c0'
test "$(git hash-object 'ios/App/AppDelegate.swift')" = '047173750e0d04e3de5d9832fe0d7701c0a15b1e'
test "$(git hash-object 'ios/App/ProductionAdPolicy.swift')" = 'f28a0aa1f1f0395c084f9fc4f63314f77235b59f'
test "$(git hash-object 'ios/App/RewardedAds.swift')" = '2d325ee8c585f20fbff3a39649abf3039b44ada1'
test "$(git hash-object 'ios/LAUNCH-READINESS-v422.md')" = 'fc273b44e8721681f1db8301189180502fc90764'
test "$(git hash-object 'ios/REWARDED-ADS-READINESS.md')" = '92f53773cb1a016b723a679e0eba8348506eefb8'
test "$(git hash-object 'ios/UITests/OfflineSmoke.swift')" = 'b31c71d55ee3773a3a3c7433c7d001a1d1b7e32e'
test "$(git hash-object 'ios/UITests/RewardedProviderSmoke.swift')" = 'f9f56d9601b72a6bb25ac5bea746085a260bbaf9'
test "$(git hash-object 'ios/approved-app-icon.png')" = '1ad6e1d3e8fd0f8d74221aff7917037cfd112e31'
test "$(git hash-object 'ios/project.yml')" = '946ad95fddba5533157b40532f77afd293a0ef2d'
test "$(git hash-object 'ios/qa/PHYSICAL-AD-QA-HANDOFF.md')" = '2f28f0e5a014f0a885f6f203b4e6896965cb4690'
test "$(git hash-object 'ios/qa/campaign-steering.cjs')" = 'cac3473792b714ed91b1895f5da35aeeb08cf651'
test "$(git hash-object 'ios/qa/export-store-captures.py')" = 'bc7c33fbff9cdf0487b58ba14fe7554157df6685'
test "$(git hash-object 'ios/qa/isolated-score-server.mjs')" = '64444a6483f589d874016f87f3c645d1c5247e53'
test "$(git hash-object 'ios/qa/native-campaign-driver.cjs')" = '2e80925c4ebe4d25a1c3e8e1ac53c600c627be31'
test "$(git hash-object 'ios/qa/prepare-physical-ad-qa.sh')" = '9bcf29b3ccdd0875124b6caaaeb5d9a74a1da045'
test "$(git hash-object 'ios/qa/select-simulator.py')" = '30270d2bde07f895ce6095eb1038d46731ebbf10'
test "$(git hash-object 'ios/qa/test-production-ad-policy.swift')" = 'd4c26e3aee0787c3e468107080cf722c16091560'
test "$(git hash-object 'ios/release/distribution-upload.yml.template')" = 'e7a9325b1a380e32f040940075292693c1afdc7e'
test "$(git hash-object 'ios/release/prepare-distribution.sh')" = '4b7a08d8d7c15ad8216d148ba1b52381b53a3d64'
test "$(git hash-object 'ios/release/sign-upload-distribution.sh')" = '86eb7d0189a23300e21eb0822e75d92307b7e4f5'
test "$(git hash-object 'ios/release/test-release-gates.py')" = '04838395bc70d08dfae0d713e669d6065dfa1089'
test "$(git hash-object 'ios/release/verify-release-gates.py')" = 'f4f6afbe96e011614694f1a89e2d588351d171bd'
test "$(git hash-object 'ios/sign-upload-testflight.sh')" = '5e80b83be4cbf706aa66c1280d47ad273469a931'
test "$(git hash-object 'leaderboard.js')" = '6c931d340759e0acbb4e71e51d71d14a9c6b9c97'
test "$(git hash-object 'manifest.webmanifest')" = '9e1e0ae74d905ee8f563e3e3d0d6ad97a2875c92'
test "$(git hash-object 'privacy.html')" = '028808f13fc683d09962abd0120485412c6005ca'
test "$(git hash-object 'reachability.txt')" = 'fa1acc3b51f396f486b9367f6efae512176c81fb'
test "$(git hash-object 'render.yaml')" = 'a7fdda331ad3470b207b0822e62f4d9b3e16f057'
test "$(git hash-object 'scores/package-lock.json')" = 'a8ffb68bddde6188898c200ac4da687b8e2272d9'
test "$(git hash-object 'scores/package.json')" = 'a0d9820de326b1b4091cf0002ccdb9fc19dde598'
test "$(git hash-object 'scores/server.js')" = '530a522e6755a03245d72f22631d23b24c9cfec9'
test "$(git hash-object 'support.html')" = 'f771d384c19a5c25f02d9bc308b8d1aa79ca3b55'
test "$(git hash-object 'test.cjs')" = '220d61e3927205db89bf5a0e99daf4c2a5b75feb'
test "$(git hash-object 'tests/campaign-steering.cjs')" = '82564e1e8a03430f07fb49ed4d9ae7da9b4e014b'
test "$(git hash-object 'tests/connectivity-mobile.cjs')" = '17eb2c9fe9173d439916411fb9c3c1fee15033f8'
test "$(git hash-object 'tests/daily-campaign-mobile.cjs')" = '196019d93effe367bd9609b10eca076bb55507dd'
test "$(git hash-object 'tests/endless-fuel-route.cjs')" = '2ad8addc14d9cbbc740cc2c66fde61bae7f8ca34'
test "$(git hash-object 'tests/endless-orbit-smoke.cjs')" = '95a74589b9f4a770aecf5dabbcd93df3e8b4f8d2'
test "$(git hash-object 'tests/fuel-feedback.cjs')" = '8d95ffe999ebd8ef8d720b1bed15cb0d41b34914'
test "$(git hash-object 'tests/lane-mileage-touch.cjs')" = '11e107c296920ed05573049b71a662f18eb0e2ea'
test "$(git hash-object 'tests/lane-mileage.cjs')" = 'b3e29d6cb2a4d01c98dddc9482d81db68663667d'
test "$(git hash-object 'tests/leaderboard-recovery.cjs')" = '47cee7235d7f53f39ddfe8b5907eb629e7792cfc'
test "$(git hash-object 'tests/moving-traffic.cjs')" = '565b79ffd7a75356b84776fa4edff1ee8ca9f372'
test "$(git hash-object 'tests/native-save-layout.cjs')" = '6dd3fe3ebc430e1396fc5b1f383e62d10a4d6864'
test "$(git hash-object 'tests/pause-perfect-mobile.cjs')" = '725e83798dcf96f6e35d7319f848466dd57240b2'
test "$(git hash-object 'tests/rewarded-fuel.cjs')" = '8adf2a161964e53fef813c88be648b0137388ad7'
test "$(git hash-object 'tests/sequential-mobile-smoke.cjs')" = '0447465331ae005fcf02e86cd28727f674a86fb3'
test "$(git hash-object 'tests/support-mobile.cjs')" = 'e6314ca580a5e372fc50e12f7a8f861ca64d3fcc'
test "$(git hash-object 'tests/weekly-progress.cjs')" = '9cb55c17675f4fbb8952f8d0678f64f1fcc36cec'
test "$(git hash-object '.github/workflows/physical-ad-qa.yml')" = 'f8cccc975d66bd6d724424a1728d5d1bfd862bba'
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
assert p['RTOProductionRewardedEnabled'] is False
assert p['GADDelayAppMeasurementInit'] is True
assert '8693607094016406' not in repr(p)
print('Verified private physical demo-only metadata and requested build number.')
PY
strings "$app/RushToOrbit" > /tmp/rto-handoff-qa-strings.txt
for marker in 'PRIVATE AD QA' 'game-save-physical-ad-qa.json' 'pending-campaign-physical-ad-qa.json'; do grep -Fq "$marker" /tmp/rto-handoff-qa-strings.txt; done
test -s "$app/Assets.car"
echo "Unsigned physical QA build 4.23 ($build); NOT installable, no upload or Apple build reservation."
