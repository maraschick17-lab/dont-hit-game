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

## Nov 29 release review addendum — unresolved gates

The exact fdf243bd candidate is pinned to Google Mobile Ads 13.13.0 and UMP 3.1.0. Google’s disclosure guide describes 13.12.0; compare the actual 13.13.0 bundled privacy manifests and behavior rather than treating the guide alone as proof. Google documents crash diagnostics, performance data, device IDs, advertising data, coarse location (including IP-derived location), and product interactions. The unsigned distribution preflight inventories these declarations. Confirm linked/tracking classifications, purposes, required-reason APIs, SKAdNetwork IDs and export compliance before entering final answers. Do not mark encryption exempt from the older no-ad build alone.

Google recommends requesting current consent information each app launch, exposing privacy options when required, and checking canRequestAds before any ad request. The current simulator-only implementation refreshes on first opt-in/privacy access, not at launch; the production implementation must explicitly address launch-time refresh without forcing an ad view. Its general-rated ads and disabled personalization are not equivalent to age treatment: UMP under-age parameters and Mobile Ads restricted treatment must be considered separately for a mixed-age audience. Confirm the policy/configuration with Dot; no birthdate or identity collection should be introduced by default. The published web policy remains accurate for the no-ad site. Update the public and in-app native policy before enabling production ads. Do not claim that declining consent disables all data collection.

Google documents that its own earned callback precedes its full-screen dismissal callback. The existing code records the earned callback and waits for dismissal before returning to the game. Earlier provider-modal behavior remains unresolved. Run 46250674795 failed at the earlier fuel-offer entry point (and a relaunch/process-ID failure in RetentionSmoke), so it is not new evidence of the consent/dismissal issue. Preserve reward and single-resume assertions and collect a failure screenshot, actual connection state, and SDK event sequence; do not infer an earned reward from a timed delay or forcibly close a privacy form. Actual physical-device test mode, early dismissal/no-fill/refusal, and production activation gate still need evidence.

Store and ad readiness sequence: owner-reviewed release-eligible archive, private final device QA, approved App Store declarations and submission, public listing, link to existing AdMob iOS app, publish and verify the exact account-provided app-ads.txt record on the developer website, then Google readiness review and separate authorization to enable live ads. No live requests from automated tests or TestFlight. The draft signing workflow stays inactive; the branch/version checks must match this candidate, the owner gate file must remain absent until approved, and the protected testflight review is mandatory. Current Apple minimum is iOS 26 SDK/Xcode 26 since April 28, 2026; SDK 27 becomes minimum in April 2027. The tested Xcode 27 toolchain is appropriate if the actual release build uses a distribution-eligible non-beta version.

Additional official references (checked Nov 29):
- https://developer.apple.com/app-store/submitting/
- https://developer.apple.com/news/upcoming-requirements/?id=04282026a
- https://developers.google.com/admob/ios/privacy/gdpr
- https://developers.google.com/admob/ios/targeting
- https://support.google.com/admob/answer/14538460
- https://support.google.com/admob/answer/9989980

## Production-gate candidate — Nov 29

The isolated release candidate now requires the owner-approved binary flag (still false), a verified StoreKit AppTransaction for the production environment and exact app/bundle identifiers, and an exact uncached first-party HTTPS activation marker. The marker defaults to disabled; missing or malformed responses fail closed. Debug, simulator, sandbox/TestFlight, and unverified transactions cannot request the production unit. The application checks the marker again immediately before ad requests. Launch consent refresh occurs only for an authorized production installation; required forms are deferred to explicit ad/privacy actions to avoid interrupting gameplay. A proposed conservative all-player child-protective treatment sets both UMP under-age and Google Mobile Ads age restriction, with personalization disabled and SDK coarse-location collection disabled. This is a proposal for Dot's policy/configuration review, not an assertion of player age or a completed compliance declaration. Test demo behavior remains separate; no real requests, activation, signing or public submission authorized. Validate actual compiled SDK API, production/sandbox decisions, privacy options, and physical device ad lifecycle before release.
