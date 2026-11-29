# Ad-enabled release privacy and verification worksheet (draft, not public)

Current production web policy remains the no-ad policy. The simulator candidate uses Google's demo app and rewarded unit only; physical builds do not request ads. Do not publish this worksheet as a statement of already-live behavior.

## Proposed disclosure for the ad-enabled iPhone release

If you choose to watch an optional rewarded advertisement, Rush to Orbit uses Google Mobile Ads and Google's consent tools to deliver and measure the ad. Depending on configuration, your location and privacy choices, Google may process device or app identifiers, IP-derived approximate location, advertising and interaction data (including ad views), performance data and crash diagnostics. This data may be used for advertising, fraud prevention, measurement, analytics and service operation. The game does not require tracking permission, a purchase, or an ad view to play. Privacy choices, when available, can be revisited in the game's Privacy menu. The reward is one 40% emergency fuel recharge in an Endless Orbit run, only after the provider confirms completion; assisted flights do not count toward normal records. Free replay remains available. The existing score and support policy still applies. Google privacy policy: https://policies.google.com/privacy . Support: mm17studios@outlook.com.

## App Store Connect review (not final declarations)

Review SDK manifests in the exact archive and actual request configuration against Google's current data disclosure guide. Potential categories: coarse location, device ID, advertising data, product interaction, crash data and performance data; purpose may include third-party advertising and analytics. Separately review first-party score ID/initials, gameplay data, and voluntary support contact. Do not classify data as unlinked or not used for tracking merely because IDFA is unavailable. Confirm actual use and applicable ATT requirements before owner approval. No tracking prompt, mediation, or live ad requests in this QA candidate. Confirm age treatment, UMP regional/privacy options and refusal flow; do not claim consent is collected until tested. Verify SDK privacy manifests, required-reason APIs, SKAdNetwork identifiers and encryption status of linked dependencies in final archive; no invented seller record or policy guarantees.

Official references:
- https://developers.google.com/admob/ios/rewarded
- https://developers.google.com/admob/ios/privacy
- https://developers.google.com/admob/ios/privacy/data-disclosure
- https://developers.google.com/admob/ios/test-ads
- https://developer.apple.com/app-store/app-privacy-details/

## QA evidence required

The native demo test starts from an isolated local unlock and a simulator-only near-empty tank fixture. Production HTML and the real reward transport stay unchanged. The test only accepts the SDK reward after actual presentation/dismissal; no-fill and consent failures fail the test. Capture actual demo creative, earned-reward UI, explicit resume, second depletion with no second offer and unchanged unassisted personal record. Early close, UMP consent denial/required form, offline/no-fill, physical device and production-vs-beta activation gates remain separate checks. Never automate clicks on ad content, advertiser calls to action or production units.
