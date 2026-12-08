# Release Readiness Checklist

This checklist tracks what must be true before each release milestone.

---

## Internal Beta (current milestone)

### Must-pass ✓
- [x] All 338 automated tests pass across all five packages
- [x] `flutter analyze --fatal-infos` passes on desktop and Flutter SDK
- [x] `dart analyze --fatal-infos` passes on protocol package
- [x] `swift build && swift test` passes for iOS SDK
- [x] `./gradlew build test` passes for Android SDK
- [x] macOS debug build succeeds (`flutter build macos --debug`)
- [x] Known limitations documented in `docs/known-limitations.md`
- [x] Security findings documented in `docs/internal-beta-audit.md`
- [x] No hardcoded secrets or credentials in codebase
- [x] Pairing tokens are 32-byte cryptographically random values
- [x] Pairing token replay protection verified by test
- [x] All third-party GitHub Actions pinned to full SHA

### Must-verify before distribution (manual)
- [ ] Pairing flow tested with a physical Flutter iOS device
- [ ] Pairing flow tested with a physical Android device
- [ ] Network capture verified end-to-end (request appears in inspector)
- [ ] Log capture verified end-to-end (log entries appear in inspector)
- [ ] Session export produces valid JSON that re-imports cleanly
- [ ] Onboarding flow completes without error on a fresh install
- [ ] Settings persistence survives app restart

---

## Public v0.1.0

All internal beta items above, plus:

### Additional must-pass
- [ ] End-to-end integration tests automated in CI
- [ ] Windows desktop build verified in CI
- [ ] Demo app APK builds without error
- [ ] Release notes complete in `CHANGELOG.md`
- [ ] All docs reviewed for accuracy
- [ ] iOS SDK reviewed by iOS security engineer for ATS compliance
- [ ] Privacy policy drafted

### Performance gates
- [ ] Desktop handles 1000 network events without visible lag
- [ ] Desktop handles 5000 log entries without visible lag
- [ ] Session with 10 000 events exports in under 5 seconds

---

## Versioning Policy

DevLens follows [Semantic Versioning](https://semver.org/):

- **MAJOR**: Breaking protocol change (EventEnvelope schema incompatible with prior SDK versions)
- **MINOR**: New inspector module or new SDK capability (additive)
- **PATCH**: Bug fix, documentation update, or non-breaking improvement

All three packages (protocol, flutter-sdk, desktop) must be released together when the protocol version changes. SDK versions may diverge for patch-level fixes.
