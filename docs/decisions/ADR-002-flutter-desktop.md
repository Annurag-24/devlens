# ADR-002: Flutter Desktop Application

**Date:** 2024-12-07
**Status:** Accepted

## Context

DevLens needs a desktop application that runs on macOS and Windows. The team has existing Flutter expertise and the Flutter SDK for the mobile inspector. A choice of desktop technology affects the total skill set required, the UI capability available, and the ability to share code between the desktop app and Flutter SDK.

## Decision

Build the desktop application using Flutter targeting macOS and Windows. This reuses the same language (Dart), toolchain, and state management (Riverpod) across the desktop app and the Flutter mobile SDK.

## Alternatives Considered

**Electron:** Wide adoption, rich ecosystem, familiar web technologies. However, it ships a Chromium instance (~100MB overhead), and the team would need to context-switch to TypeScript/JavaScript for the desktop while using Dart for the Flutter SDK. Performance for high-frequency event rendering is lower than native Flutter.

**Swift/AppKit (macOS only):** Best-in-class macOS integration and performance. However, it excludes Windows entirely and requires a different language stack from the mobile SDK team.

**Tauri (Rust + WebView):** Smaller binary size than Electron, Rust backend. High performance but introduces Rust as a required skill, and Windows WebView2 rendering fidelity varies.

**Qt:** Cross-platform with native rendering, but requires C++ expertise and a commercial license for some use cases, which conflicts with the open-source model.

## Consequences

- Single language (Dart) for all Dart components reduces context switching.
- Flutter's rendering engine provides consistent UI across macOS and Windows.
- The `devlens_protocol` package can be used directly by the desktop app without an FFI boundary.
- Flutter desktop is production-ready as of Flutter 3.x but has less ecosystem depth than Electron for desktop-specific features (system tray, native menus) — these will need to use platform channel plugins as needed.
- Windows builds require Visual Studio Build Tools, adding setup overhead for new contributors.
