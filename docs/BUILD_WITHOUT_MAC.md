# Build the iOS app without owning a Mac

## The hard truth (verified)
- SwiftUI, MapKit, CarPlay, UIKit and the iOS SDK exist only on macOS.
  The open-source Swift toolchain on Linux has Foundation only — it cannot
  compile this app, and no Linux tool can produce a signed .ipa.
  Sources: WarpBuild, DEV (21 apps shipped this way), Ucodice.
- So the Mac has to exist *somewhere*. The fix is to rent it by the minute
  in the cloud. You never touch it; you push code, it builds, you download
  the result.

## Recommended path: GitHub Actions (cheapest, already set up)
1. Create a GitHub account (free) and a new repository.
2. Push this repo to it:
   ```
   git init && git add . && git commit -m "EV Family Navigator"
   git remote add origin https://github.com/YOURNAME/ev-family-navigator.git
   git push -u origin main
   ```
   Make it **public** for free macOS minutes, or private (uses the 2,000
   free minutes/month allowance; macOS minutes count 10x).
3. GitHub -> Actions -> "iOS Build" -> Run workflow.
   The workflow (`.github/workflows/ios-build.yml`) runs on a `macos-15`
   runner, picks Xcode 16, installs XcodeGen, generates the project from
   `apps/ios/project.yml`, and runs `xcodebuild build test` on an
   iPhone 16 simulator. No Apple account or signing needed for this step.
4. Download the built `.app` from the run's Artifacts.
   That proves the app compiles and its tests pass.

## Shipping to a real iPhone / TestFlight
You still need a paid Apple Developer Program membership ($99/year) —
no service replaces that. Then, once:
1. Create the app record in App Store Connect.
2. Create an App Store Connect API key (.p8 + key ID + issuer ID).
3. Create a distribution certificate + provisioning profile, export as
   .p12 / .mobileprovision.
4. Add all of those as GitHub secrets (names in
   `.github/workflows/ios-release.yml`), replace YOUR_TEAM_ID in
   `apps/ios/ExportOptions.plist`, push, and run the release workflow.
   It archives, exports a signed .ipa, and uploads it to TestFlight.

## Alternatives (same idea, different console)
- **Codemagic** — 500 free macOS minutes/month, no credit card.
  `codemagic.yaml` in this repo is ready; connect the repo at codemagic.io.
- **Xcode Cloud** — 25 free compute hours/month, included with the Apple
  Developer Program. Set up in App Store Connect; no GitHub needed.
- **Bitrise** — 200 free builds/month, 10-minute cap per build (tight for
  a first build; Codemagic/GitHub are better for this project).
- **MacStadium / MacinCloud** — rent a whole Mac by the hour/month
  (~$20–100+/month) if you want a remote desktop instead of CI.
- **ios-builder CLI** (github.com/MobAI-App/ios-builder) — a Go CLI that
  pushes a snapshot to GitHub Actions / Codemagic / Bitrise and downloads
  the .ipa to ./dist, plus a simulator you can use from your phone.

## What does NOT work
- Swift on Linux, Docker, or a Windows PC alone: no SwiftUI/MapKit/CarPlay.
- Running macOS in a VM on non-Apple hardware: violates Apple's licence
  and is unreliable here.
- `omarchy-apple-dev` (Linux toolchain using a downloaded Xcode SDK):
  real, MIT-licensed, and reported to produce App Store Connect VALID
  builds — but unofficial, Arch-Linux-only, needs an Xcode .xip download
  from Apple, and is experimental. Keep it as a backup, not the plan.

## What I still need from you
- A GitHub account + repo (I cannot create one for you), and, for
  TestFlight, the Apple Developer membership + API key secrets above.
  Say the word and I will walk through the push step with you.
