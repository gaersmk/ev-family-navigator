# EV Family Navigator — Phase 1: System Design (Implemented Skeleton)

Production-ready start, not a PRD. iOS 18+ / SwiftUI + MVVM, .NET 9 Web API, PostgreSQL 16 + PostGIS, Azure, Apple Sign-In + Passkeys.

## Assumptions (explicit)
- Launch market: Singapore (LTA DataMall, NEA weather, SP Power / Shell Recharge / Charge+ style OCPI feeds via adapters). Expansion: MY, AU, EU, NA.
- No live provider keys are committed. All external providers behind adapter interfaces; `OpenChargeMap` is the default seed, PlugShare/PlugLah via licensed API only — no scraping.
- Money in minor units + ISO currency; distances metres, energy Wh, SoC 0–100.
- iOS target: iOS 18, Xcode 16, Swift 6 (strict concurrency). Backend: .NET 9, C# 13.
- Auth: Sign in with Apple (primary), OAuth2/OIDC, WebAuthn passkeys (FIDO2). No passwords stored.
- Data residency: Singapore (Azure Southeast Asia). PDPA (SG) + GDPR.

## Verify (necessary before release)
No .NET / Xcode toolchain exists on this Linux workspace, so the build could
not be run here. On a Mac with Xcode 16 + .NET 9 SDK:
```bash
sh scripts/verify.sh
```
That runs `dotnet build` + `dotnet test`, XcodeGen + `xcodebuild build test`,
and `docker compose config -q`. Fix anything it reports before App Store submission.
Provider keys go in Key Vault / `.env` (see `apps/backend/.env.example`) — never in git.

## Run — backend (local)
```bash
docker compose -f infra/docker/docker-compose.yml up -d
dotnet run --project apps/backend/src/EVFamilyNavigator.Api
# http://localhost:8080/health  http://localhost:8080/swagger
```

## Run — iOS
Open `apps/ios/EVFamilyNavigator.xcodeproj` (generate with XcodeGen: `scripts/generate-xcodeproj.sh`), select iPhone 16, run. CarPlay: run CarPlay simulator target.

## Layout
- `apps/ios/` SwiftUI MVVM, feature-first, `Core/` shared.
- `apps/backend/src/` Clean Architecture: Domain / Application / Infrastructure / Api / AI.
- `infra/` Docker, Azure Bicep, GitHub Actions, K8s manifests.
- `docs/adr/` Architecture Decision Records.

## Phase status
- [x] Phase 1 — System Design
- [x] Phase 2 — Core Domain Models
- [x] Phase 3 — iOS Application
- [x] Phase 4 — Map and Routing Engine
- [x] Phase 5 — EV Planner
- [x] Phase 6 — Traffic Intelligence
- [x] Phase 7 — Charging Network System
- [x] Phase 8 — Parking Intelligence
- [x] Phase 9 — Family Assistant
- [x] Phase 10 — Apple CarPlay
- [x] Phase 11 — AI Features
- [x] Phase 12 — Backend Implementation
- [x] Phase 13 — Security
- [x] Phase 14 — Quality
- [x] Phase 15 — DevOps
- [ ] Next: compile on macOS (Xcode 16 / .NET 9), wire live provider keys in Key Vault, App Store submission

## Charging photos, lot info, UI polish (28 Dec 2026, local only)
- Every charging card: photo (OpenChargeMap `MediaItems` exact photo first,
  then Google Places photo if the user's key is in Settings), small
  translucent lot pill bottom-left inside the photo, name/distance,
  operator/kW/price sub-line, photo-source badge, availability, green bar.
  No licensed photo yet = labelled "Photo pending" placeholder, never a
  fake/example photo. Lot unknown = "Lot not listed", never invented.
- SG lot/level + live status/price from LTA DataMall `EVChargingPoints`
  (`chargingPoints[].position`, e.g. "L1 Lot 123"; `plugTypes[].evIds[]`
  status). Google Places lookups capped at 12/load and cached on-device
  (1,000 free photo requests/month, then US$7/1,000; billing account and
  restricted key required, key stored on phone only).
- Mystic Purple ambient gradient + green ring/bars on planning screens
  only; no animation over live navigation; no hotlinked car photo.
- Local parse-check only so far: GitHub upload, CI build/screenshots and
  any IPA still pending (IPA needs a fresh ask).
