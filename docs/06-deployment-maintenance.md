# Phase 7: Deployment & Maintenance Plan — PMPP

**Status:** Complete  
**Date:** 2026-12-27

---

## 1. Deployment Architecture (Priority 1: iPhone XS PWA)
- **Hosting:** GitHub Pages (HTTPS enabled by default, $0 cost).
- **Automated Pipeline:** [.github/workflows/ci-pwa.yml](file:///d:/projects/رزومه/PMPP/.github/workflows/ci-pwa.yml)
  - Every push or PR to `main` runs `dart analyze --fatal-infos` and `flutter test`.
  - Pushes to `main` automatically build `build/web` with `--base-href "/<repo-name>/"` and publish to GitHub Pages.

### Installing on iPhone XS
1. Enable **Settings → Pages → Source: GitHub Actions** on the GitHub repository.
2. Push `main` to GitHub and wait for the `CI & Deploy iOS-First PWA` workflow to turn green.
3. Open the published HTTPS URL in **Safari** on your iPhone XS.
4. Tap **Share** → **Add to Home Screen**.
5. Launch **PMPP** from the Home Screen icon (runs standalone & offline with local IndexedDB persistence).

---

## 2. Maintenance & Operations Plan

### 2.1 Data Safety & Backup Routine
- **Routine:** Export a local JSON backup from **Settings → Local Backup & Restore** weekly or before major iOS/Safari resets.
- **Schema Evolution:** `BackupService.currentSchemaVersion = 1` ensures future migrations remain backward-compatible without wiping existing user plans.

### 2.2 Extending the Modular AI Engine
- Implement `AiPlannerEngine` (`lib/modules/ai_planner/domain/ai_planner_engine.dart`) to plug in a custom trained model, local Python service, or future on-device inference without touching Storage, Security, or UI layers.

### 2.3 Platform Expansion Roadmap
- **Priority 2 (Android):** Add native `flutter_local_notifications` adapter inside `modules/reminder/` and build release `.apk` / `.aab` via `flutter build apk`.
- **Priority 3 (Desktop):** Enable Windows/macOS/Linux targets (`flutter create . --platforms windows,macos,linux`) and adapt multi-column layout if desired.
