# Build 8 private owner QA handoff — preparation only

Proposed source: `1d6f299db14d32525c2baaf224e8461a77cd8bec` from draft PR #28. Proposed version: **4.23 (8)**, subject to confirming 8 remains unused in App Store Connect. This is an unsigned packaging candidate, not a signed, uploaded or installable build. Do not dispatch the protected upload until exact native validation and this handoff preflight pass. Exact native/mobile CI and this branch's unsigned preflight must pass before Dot coordinates the existing protected manual workflow.

## Scope and isolation

The source contains the consolidated pause/menu, perfect-campaign Endless unlock, legacy-save safeguards, assisted recovery and unsupported-leaderboard handling. No level-selection shortcut is introduced. Physical QA uses the proven `RTO_PHYSICAL_AD_QA` overlay: Google demo app/unit IDs only, production ad flag false, production score mode disabled, private native save files, ephemeral WebKit storage and the visible PRIVATE AD QA badge. All game HTML/JS remains byte-identical to the proposed source.

Unlike builds 6/7, this handoff does **not** seed an Endless unlock. Existing generic QA completion flags cannot satisfy the new perfect-run requirement. Existing credits, cosmetics and records in the private QA file remain; normal production saves and score retry files remain separate. The debug simulator alone retains explicit reset/legacy/perfect-run fixtures for automated tests.

The current production provenance, redirect rejection, consent refresh, disabled activation marker and post-consent request gates are preserved. The StoreKit AppTransaction check is provenance only: no purchases or IAP flow. The SDK's own consent storage may persist across this app's TestFlight updates; physical demo testing is not proof of production consent configuration. The release must refresh consent under its actual app identity before any independently approved ad activation.

## Validation and approval gates

- Exact native run: 46545853598, pending. The preceding source fb753506 passed the full mobile run 46542940978, including 120.06 seconds of real campaign play; subsequent revisions change simulator setup/runner configuration and resolve the observed native/WebKit close-control indexing defect in XCTest. Application assets remain identical. Inspect the exact SHA checks before handoff.
- Unsigned handoff preflight: not run yet. It must compile both ordinary distribution and isolated physical demo variants, compare bundled assets, audit IDs and QA markers, and validate the requested build number.
- Simulator QA retains actual campaign duration, pause/resume, saved perfect unlock, isolated score POST/retry, production GET-only and two genuine Google demo earned/dismissed recovery cycles. Fixture-driven transition tests are reported separately from the real-duration journey.
- Proposed runner: standard `macos-26-intel`, matching current successful compilation. The manual workflow keeps `workflow_dispatch`, the exact handoff-branch guard, `environment: testflight`, read-only repository permissions, non-cancelling signing concurrency and the seven existing secret references. No credentials are read outside that protected run.
- Dot verifies the next-unused build number and coordinates one manual dispatch. Michael's required environment review remains mandatory. No automatic reviewer approval, duplicate upload or secret transfer.
- This workflow exports **TestFlight Internal Only**. After Apple processing/compliance, assign solely to the existing **MM17 Owner Testing** group; automatic distribution remains off. Upload acceptance alone is not install availability.
- Michael gets a physical iPhone test before any public submission. A later public or external-testing candidate requires a separately approved release-eligible archive. No live ads, public submission or spending is authorized by this draft.

## Owner's final test once installed

Confirm pause/resume and Exit confirmation; play the highway, waterway, air and rocket in order; verify a crash, fuel exhaustion or any recovery prevents a perfect unlock; earn a genuine perfect campaign; relaunch and confirm Endless stays unlocked. Test a first free crash continue, a free fresh restart and separate voluntary demo-ad recoveries after genuine crashes/fuel-outs. Cancel/unavailable ads must leave free restart accessible. Check that unsupported public rankings are hidden and assisted runs cannot change unassisted records. Report device/control/audio issues; engineering owns automated regression and diagnosis.

Build 7 remains preserved at `375fee0418d383844eb3aa42501bae2ca35eddd5`. The handoff branch update prepares unsigned CI only; no signed dispatch is authorized by a passing packaging job alone. The physical overlay explicitly resets the distribution project’s advertising capability flag to false before its demo-only metadata checks.
