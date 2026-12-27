# PMP — Program Management Plan

> **An offline-first, Apple HIG-styled, bilingual (Persian/Shamsi & English/Gregorian) personal planning system engineered strictly across all 7 SDLC phases.**

[![Flutter](https://img.shields.io/badge/Flutter-3.44%2B-02569B?logo=flutter)](https://flutter.dev)
[![Dart](https://img.shields.io/badge/Dart-3.12%2B-0175C2?logo=dart)](https://dart.dev)
[![SDLC](https://img.shields.io/badge/SDLC-7--Phase%20Gated-2E9E5B)](#7-phase-sdlc-documentation)
[![Platform](https://img.shields.io/badge/Priority%201-iOS%20PWA%20%7C%20Android%20%7C%20Desktop-007AFF)](#platform-roadmap)

---

## Overview

PMPP replaces fragile paper checklists with a calm, modular digital planner designed for real-world task behavior:
- **Quick 1–2h tasks** that finish in one sitting.
- **Blocked / delegated tasks** stalled waiting on someone else's reply (`Waiting` with follow-up dates).
- **Large multi-day undertakings** (software projects, dense university courses) broken into trackable subtasks.
- **Disrupted days** with one-tap smart rollover for unfinished previous-day tasks.

---

## Key Capabilities

- **3D Categorization Model:**
  - **Horizons:** `Daily`, `Short-Term`, `Long-Term` (with optional parent-child linking and rolled-up progress).
  - **Custom Subject Categories:** Color-coded & icon-tagged (*Study & Uni*, *Project & Work*, *Events & Ops*, *Personal*, plus user-created categories).
  - **5-State Lifecycle:** `Todo`, `In Progress`, `Waiting`, `Done`, `Cancelled` (struck through while preserving history).
- **100% Localized Calendars & Date Pickers:**
  - **Persian (`fa`, RTL):** 100% Jalali (Shamsi) dates everywhere, including a custom Jalali monthly date picker.
  - **English (`en`, LTR):** 100% Gregorian dates and date picker.
- **Apple HIG Balanced Themes:** Soft `Warm Paper` Light (`#F3F1EC`) and `Midnight Slate` Dark (`#151921`) with collapsing Large Titles and frosted `CupertinoTabBar`.
- **Short-Term & Long-Term Dashboard:** KPI summary tiles, per-category progress breakdown, and linked goal trees.
- **Security (Hashed PIN Lock):** Optional iPhone-style passcode lock backed strictly by **salted SHA-256** digests (plaintext PINs are never stored).
- **Offline Storage & JSON Backup:** Persists locally on-device (`IndexedDB` on iOS PWA, file DB on Native) with validated `Export / Import JSON` backups.
- **Modular Offline AI Planner:** Instant (`<5 ms`) zero-network parser turning raw Persian/English sentences into editable **Preview Drafts** (nothing saved until confirmed). Decoupled behind `AiPlannerEngine` for future custom models.
- **iPhone Offline Alarm Bridge:** One-tap RFC 5545 `.ics` export to Apple Calendar/Reminders.

---

## 7-Phase SDLC Documentation

| Phase | Artifact | Summary |
| :--- | :--- | :--- |
| 1. Planning | [01-planning.md](docs/01-planning.md) | Scope, stakeholders, platform priority, 7-phase roadmap |
| 2. Feasibility | [02-feasibility.md](docs/02-feasibility.md) | Technical, economic, operational, security & iOS PWA analysis |
| 3. Analysis | [03-analysis-srs.md](docs/03-analysis-srs.md) | 3D categorization, modular boundaries, SRS & NFRs |
| 4. Design | [04-design.md](docs/04-design.md) | Modular architecture, schema, Apple HIG palettes & UX |
| 5. Implementation | `lib/` & `test/` | 6 decoupled modules + 4-step Apple HIG UI with unit/widget tests |
| 6. System Testing | [05-system-testing.md](docs/05-system-testing.md) | E2E integration tests, static analysis & PWA release verification |
| 7. Deployment & Maintenance | [06-deployment-maintenance.md](docs/06-deployment-maintenance.md) | GitHub Pages CI/CD, iPhone XS install guide, maintenance plan |

---

## Modular Project Structure

```text
lib/
├── core/
│   ├── l10n_calendar/    # Bilingual fa/en + 100% Jalali/Gregorian formatting & calendar grid
│   ├── storage/          # Cross-platform Sembast factory + validated JSON BackupService
│   └── theme/            # Balanced Apple HIG Light (Warm Paper) & Dark (Midnight Slate)
├── modules/
│   ├── security/         # Salted SHA-256 PIN hasher & repository
│   ├── categories/       # Customizable subject categories
│   ├── planning/         # 3-horizon entities, 5-state lifecycle, rollover, dashboard metrics
│   ├── reminder/         # In-app alert detector + RFC 5545 .ics exporter
│   ├── ai_planner/       # Decoupled AiPlannerEngine contract + fast offline NLU parser
│   └── settings/         # Locale & theme persistence
└── app/                  # Controllers, Apple HIG screens, Jalali picker, PIN lock, unified sheet
```

---

## Local Development & Verification

```bash
flutter pub get
dart analyze --fatal-infos
flutter test
flutter run -d chrome
```

### Deploy & Install on iPhone XS (PWA)
1. Push this repository to GitHub (`main` branch).
2. In GitHub: **Settings → Pages → Source: GitHub Actions**.
3. Wait for [ci-pwa.yml](.github/workflows/ci-pwa.yml) to deploy.
4. Open the GitHub Pages URL in **Safari** on your iPhone XS → **Share** → **Add to Home Screen**.

---

## Platform Roadmap
- [x] **Priority 1:** iOS-first Offline PWA (`web`)
- [ ] **Priority 2:** Native Android (`android`) + native local notifications
- [ ] **Priority 3:** Desktop (`windows` / `macos` / `linux`) + custom local AI model adapter
