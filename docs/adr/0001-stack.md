# ADR-0001 — Stack: SwiftUI/MVVM, .NET 9, PostgreSQL+PostGIS, Azure
- Status: Accepted (Phase 1)
- Frontend SwiftUI+MVVM (not TCA): smaller team, Apple-first, CarPlay templates map cleanly to MVVM; TCA's testability is gained via injected services + Swift Testing instead.
- Backend .NET 9 (not Node/Go): team C# strength, EF Core + NetTopologySuite for PostGIS, strong typing for money/geo, Azure-native.
- DB PostgreSQL+PostGIS (not Mongo/Dynamo): geospatial queries (nearest station, route corridor) are first-class; relational integrity for bookings/payments matters more than schemaless flexibility.
- Cloud Azure Southeast Asia: PDPA residency, Azure Maps fallback, Key Vault, Container Apps.
- Maps: MapKit (display + routing, Apple-native, CarPlay) primary; Mapbox routing fallback; TomTom traffic fallback. No single-vendor lock-in.
