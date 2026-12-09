# Rush to Orbit 4.23 — App Store submission worksheet
November 29, 2026 • Draft for Dot/owner review; supersedes older v4.22 metadata drafts. Not a declaration, submission, or approval.

## Exact release evidence
- App record: 6839836090; bundle com.maraschick.rushtoorbit; team TFNH5R2U6N; SKU MM17-RTO-001; English (US); iPhone-only, iOS 16.0 deployment target.
- Production web baseline b6193275115620e8d168fc21b99795b24631655b, Render dep-dc66i9g473hc73bdoir0; seller record verified by run 46293123553. PR 28 source 37d3b9bfba838192266ced78a3371dd7a558d4bc already includes this main baseline (17 ahead, zero behind at review).
- Native run 46293384100: toolchain, production read-only, pure gate logic and unsigned device packaging passed; integrated native UI job 141441800581 failed. Demo earned callback observed; dismissal and actual fuel continuation not verified. Prior successful v4.22 native screenshots are historical, not proof of the final binary.
- Private demo build 6 is a separate QA variant, source 5931f8664051f3bddb74577301d2bdb24c883f16; protected run 46271381893 waiting for owner approval as of this review. Do not use it for App Review or release. Preserve installed 4.22(5).

## Proposed product page fields (copy-ready after QA)
Name: Rush to Orbit
Subtitle: Dodge, drive, fly, survive
Primary category: Games; proposed subcategory Arcade.
Price: Free. Owner explicitly approved ads only at launch; no real-money purchases, subscriptions, paid agreements or IAP records. Earn cosmetics with in-game Fuel Credits only. Territories remain for owner review.
Keywords: traffic,boat,jet,rocket,space,reflex,obstacle,runner,highscore,highway,steering,speed
Description:
Drive, steer, fly and launch your way from the highway to orbit. Dodge obstacles, collect fuel and use turbo across four consecutive stages: car, speedboat, jet and rocket.

Complete the campaign to unlock Endless Orbit. Blast asteroids with an automatic cannon, navigate changing space hazards, collect fuel and discover new destinations. Earn vehicle cosmetics, challenge your own personal records and return for daily seeded challenges and weekly personal progress.

Post an eligible standard campaign finish to the optional global leaderboard. Daily and weekly personal records are not global competitions. An internet connection is required to start or resume play. The full game is free to play. Optional rewarded advertisements, when available, offer emergency fuel or crash recovery at genuine interruptions. One in-run crash recovery is free; starting a fresh game is always free. Assisted runs are not eligible for ordinary records or global rankings. No in-app spending.

Marketing URL: https://dont-hit-game.onrender.com/
Support URL: https://dont-hit-game.onrender.com/support.html
Privacy URL: https://dont-hit-game.onrender.com/privacy.html
Support email: mm17studios@outlook.com (owner approved and delivery confirmed).
The live privacy page still needs the candidate's ad-enabled disclosure before activation. Verify exact live HTTP bytes after approved merge.
No promotional claims of live ad availability, global daily/weekly contests, Game Center, IAP or revenue. Do not enter a launch date as a guarantee.

## Review and media
No account or login needed. Reviewer notes: one-finger steering; four stages must be completed in order; Endless unlocks on victory. Optional score posting with short initials, public top 25, report/removal contact in Support. Explain connectivity pause and retry, optional ad offer and free restart. No hidden QA shortcut in distribution archive. If ads are disabled pending store linkage/readiness, disclose that fact explicitly; do not make test ads or unavailable functionality look like production inventory.
Use genuine final-version native screenshots; Apple accepts large Dynamic Island portrait 1260 x 2736, 1290 x 2796 or 1320 x 2868 (or a supported Face ID large set), plus optional medium 1206 x 2622. Independent large native screenshot capture must pass and be visually reviewed. Capture highway, waterway, jet, rocket and victory/replay; preview 20–30 seconds of actual app gameplay, optional. Review all captures for version, privacy, demo-only marks and no test score exposure. No synthetic store screenshots. Copyright field proposed: 2026 MM17 Studios, subject to owner confirmation of rights/seller details. Review contact phone/name must be provided privately by owner in ASC; public support email is not automatically review contact.

## Privacy label worksheet — verify and obtain owner approval
Apple requires disclosure of first-party and third-party collection. Google guide covers 13.12.0; candidate compiles 13.13.0 and UMP 3.1.0. Compare exact archive privacy report, both SDK manifests and actual enabled request configuration. Do not mark Data Not Collected.
| Data category | Candidate evidence / proposed purpose | Open classification |
| --- | --- | --- |
| Other user content / gameplay content / user ID as applicable | Optional initials, random run ID, stage points/time; score validation, deduplication and ranking; retained totals | Confirm mapping and linkage; not anonymous by assertion |
| Email address / support content | Voluntary support email, issue and deletion requests | Confirm whether exception applies; do not omit routinely collected support data automatically |
| Connection information / coarse location | Host receives IP; Google may derive coarse location; SDK coarse location switch off | Verify IP processing and category/purpose separately |
| Device ID | Google may use app/device-scoped identifiers for ads/analytics | SDK declares potential tracking; validate actual config, linkage, ATT applicability |
| Advertising data and product interaction | Views, launch interactions, ad measurement | Confirm linked purposes and actual consent behavior |
| Crash data | SDK diagnostics, operation, analytics/ads as applicable | Manifest and actual settings |
| Performance data | SDK performance telemetry; Google guide describes user-associated data | Resolve linkage discrepancy with compiled manifest; no automatic unlinked answer |
Consent refresh may process data at authorized app launch before opting into a view. Child-protective treatment and non-personalized ads are configured in candidate, not proof of legal compliance or zero tracking. Confirm age policy and privacy options, no precise location or tracking permission request, review actual SDK data uses, tracking domains, required-reason APIs, SKAdNetwork config and export compliance. Do not copy encryption answer from pre-SDK build. No age/identity documents collected by game.
Age rating questionnaire: disclose advertising, public initials/user-generated content as applicable, arcade collisions and asteroid destruction; no gambling, loot boxes, chat, or purchases in this candidate. Apple computes rating; do not promise specific rating or elect Made for Kids without separate owner review. DSA trader/territories, content rights, age declarations, privacy label and encryption require owner review; no fabricated legal identity, public address, or declarations.

## Ordered release gates — do not bypass
1. Owner approves existing run 46271381893; after successful Apple processing/compliance and owner-only group assignment install RTO AD QA build 6. Verify actual demo reward, close, resume, assisted record isolation, early close/no grant, no-fill and privacy choices. No test scores in public service.
2. Resolve any physical failure in real app; rerun exact native candidate and preserve full assertions. Retain old stable TestFlight build. Obtain authentic final screenshots and inspect exact distribution privacy report.
3. Dot/owner approve metadata, current published privacy policy, encryption, age treatment, DSA/territories, final config and production-gate design. Checked-in project capability stays off. Generated distribution-only project permits future ads; verified production AppTransaction and disabled-by-default HTTPS marker are required independently. Retain explicit owner approval before signing or activation. No credentials in repo. Use the next unused build number after build 7, verified in App Store Connect.
4. Review and enable existing inactive distribution workflow template only after approval, protected testflight environment intact. Use App Store Connect distribution export with testFlightInternalTestingOnly=false, not demo/QA archive. Exact tested SHA, archive contents and privacy report recorded. Protected owner review required. Upload does not submit to App Review.
5. Verify processing, export status and assign only MM17 Owner Testing; owner physical QA of distribution-eligible binary. Explicit final approval before App Review submission. Manual public release recommended pending owner decision. No public submission without approval.
6. After public listing, link existing AdMob app, set developer website through Marketing URL, verify seller record and Google app readiness. Publisher account approved is not app readiness. Enable live ad requests only after specific authorization and verified release/consent gates. Never test real units or click live ads.
November 30 morning is submission-readiness target, not guaranteed approval or revenue.

## Official references checked November 29
- https://developer.apple.com/help/app-store-connect/reference/app-information/app-information/
- https://developer.apple.com/help/app-store-connect/manage-app-information/set-an-app-age-rating
- https://developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications
- https://developer.apple.com/app-store/app-privacy-details/
- https://developer.apple.com/help/app-store-connect/test-a-beta-version/add-internal-testers/
- https://developer.apple.com/help/app-store-connect/test-a-beta-version/provide-export-compliance-information-for-beta-builds
- https://developers.google.com/admob/ios/privacy/data-disclosure
- https://developers.google.com/admob/ios/privacy
- https://developers.google.com/admob/ios/targeting


## Pending consolidated recovery candidate (not yet release validated)
- Progressive Endless burn curve from tested v4.24 candidate; standard campaign burn unchanged. Fuel Credits display preserves stored keys and vehicle IDs.
- Repeated optional fuel rewards at distinct real depletion events; one free collision recovery per run, later voluntary ad recoveries. Fresh restart always free. Assisted results excluded from ordinary records, unlocks and global submissions. Reconcile ad unit reward/configuration and metadata before activation. Stage warp remains pending, not a launch claim.
- Owner confirmed physical build 4.23(6) demo reward and dismissal Nov 29. This consolidated source requires integrated CI and physical QA; simulator dismissal failure remains a release gate. No live ads or public submission.

## November 30 UTC — ads-only launch and private build 7
- Owner approved ads-only release, no in-app spending. Native StoreKit import exists only for AppTransaction environment verification, not purchase functionality. Unsigned packaging checks for purchase APIs and UI, and retains the verified production provenance gate.
- Exact private handoff 375fee0418d383844eb3aa42501bae2ca35eddd5; preflight 46344287922 passed and protected upload 46348034273 job 141614880839 completed successfully. Apple processing, assignment and repeated physical recovery test are not yet verified. No duplicate upload.
- Consolidated source a64394dc6d59f6c19f7ecf9887364b7db1466bbe: mobile regression 46332036446 and unsigned archive 46332036390 passed, native 46332036453 retained the simulator ad dismissal failure. Build 6 proved one real physical demo fuel reward, not repeat/crash recovery. Stage warp is deferred; not advertised.
- Distribution project capability is independent of activation. The exact HTTPS marker stays disabled, and TestFlight cannot authorize live requests. The unsigned archive and new isolated large-display capture still require fresh CI evidence. No production requests or signing in validation jobs.

## Exact approval record and distribution workflow (November 30)
The inactive upload template now requires a reviewed source SHA and a single next-unused build number, not merely the presence of an approval file. After Dot and owner review, create one direct child of the exact validated source containing ONLY the owner approval JSON and an identical copy of the reviewed template at .github/workflows/distribution-upload.yml. No other source change is allowed in that commit. The JSON must include approved_source_commit (full SHA string), approved_build_number (decimal string), and Boolean true values for physical_qa_passed, privacy_disclosure_approved, export_compliance_approved, age_treatment_approved, public_policy_verified, and distribution_upload_approved. These are actual owner/Dot decisions, not values for engineering to assert. The protected testflight environment approval remains mandatory and separate. No real approval file or active workflow is created by this PR. Dot must separately coordinate default-branch workflow registration as required by GitHub for manual dispatch, without enabling signing from main. No public submission or live ad authorization is implied.
