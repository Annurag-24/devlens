# ADR-003: Separate Native SDKs per Platform

**Date:** 2024-12-07
**Status:** Accepted

## Context

DevLens needs to intercept platform-specific behavior on mobile: HTTP traffic, database queries, logs, and performance counters. These interception points differ significantly between Flutter (Dart), iOS (Swift/ObjC), and Android (Kotlin/Java). A decision is needed on whether to create a single cross-platform SDK or separate native SDKs.

## Decision

Create separate SDKs for each platform:
- `sdks/flutter` — Dart package wrapping `devlens_protocol`, using Dart HTTP interceptors and Flutter engine hooks
- `sdks/ios` — Swift package using URLProtocol, OSLog, and SQLite hooks
- `sdks/android` — Kotlin library using OkHttp interceptors, Logcat, and SQLiteOpenHelper hooks

All three SDKs serialize events using the same `devlens_protocol` envelope.

## Alternatives Considered

**Flutter SDK only (defer native SDKs):** Acceptable for v1 since Flutter is the primary target audience. This is the actual v1 approach — iOS and Android native SDKs are deferred.

**Single Kotlin Multiplatform (KMP) SDK:** KMP could share business logic across iOS and Android. However, KMP adds Kotlin to the iOS SDK's dependency chain, which may be undesirable for iOS-only teams. KMP's HTTP interception on iOS still requires Swift bridges for URLProtocol. The complexity is not justified at this stage.

**React Native SDK:** Out of scope for v1. React Native apps can be instrumented using the Flutter SDK's pattern as a template if needed later.

## Consequences

- Each SDK is maintained independently with platform-idiomatic code.
- iOS and Android developers can adopt their SDK without depending on Flutter.
- Protocol compatibility between all SDKs is enforced by the shared `devlens_protocol` schema.
- Three separate CI pipelines are needed (Dart, Xcode, Gradle) once native SDKs are introduced.
- Flutter SDK ships in v1; native SDKs ship in v1.1 (iOS) and v1.2 (Android).
