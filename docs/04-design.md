# Phase 4: System & UI Design — PMPP

**Status:** Approved  
**Date:** 2026-12-27

---

## 1. Modular Architecture
PMPP is structured as decoupled modules communicating through explicit contracts:

```text
lib/
├── core/
│   ├── theme/            # Apple-inspired balanced Light (Warm Paper) & Dark (Midnight Slate)
│   ├── l10n_calendar/    # fa (RTL, 100% Jalali) & en (LTR, 100% Gregorian) + custom calendar math
│   └── storage/          # Local persistence (IndexedDB / IO) + JSON backup export/import
├── modules/
│   ├── security/         # Optional app lock via Salted SHA-256 PIN hash (no plaintext stored)
│   ├── categories/       # Customizable color-coded subject categories
│   ├── planning/         # 3 horizons, 5-state lifecycle, subtasks, rollover, recurrence
│   ├── reminder/         # In-app follow-up alerts + RFC 5545 .ics iOS Calendar bridge
│   └── ai_planner/       # Decoupled offline NLU engine -> Preview Drafts -> User Confirmation
└── app/                  # Apple HIG shell, collapsing headers, frosted tab bar, unified sheets
```

### AI Module Contract
- **Input (`AiParseRequest`):** `rawText`, `categories`, `now`, `localeCode`
- **Output (`List<AiPlanDraft>`):** Editable preview drafts (`title`, `horizon`, `categoryId`, `status`, `targetDate`, `waitingFor`, `subtaskTitles`).
- **Safety Invariant:** Drafts are never persisted without explicit user confirmation.

---

## 2. Data Model
- **`PlanCategory`:** `id`, `nameFa`, `nameEn`, `colorHex`, `iconKey`, `isDefault`, `sortOrder`
- **`PlanItem`:** `id`, `title`, `notes`, `horizon` (`daily|shortTerm|longTerm`), `categoryId`, `status` (`todo|inProgress|waiting|done|cancelled`), `progress` (`0..100`), `parentId`, `subtasks[]`, `waitingFor`, `followUpAt`, `targetDate`, `reminderAt`, `recurrence`, `sortOrder`, `createdAt`, `updatedAt`, `completedAt`
- **`SecurityConfig`:** `isEnabled`, `salt`, `pinHash` (`SHA-256(salt + pin)`)
- **`AppSettings`:** `localeCode` (`fa|en`), `themeMode` (`system|light|dark`)

---

## 3. Apple HIG Balanced Design System
- **Navigation:** Collapsing Large Title headers (`CupertinoSliverNavigationBar` feel), frosted translucent `CupertinoTabBar` (4 tabs: *Today*, *Dashboard*, *Waiting*, *Settings*), and `CupertinoIcons` throughout.
- **Surfaces & Lists:** Apple `InsetGrouped` rounded cards with hairline dividers, `CupertinoSwitch`, `CupertinoSlidingSegmentedControl`, and iOS-style sheets with grabber handle and single unified `+` entry (AI Preview tab + Manual tab).
- **Eye-Friendly Palettes:**
  - *Light (Warm Paper):* Background `#F3F1EC`, Card `#FAF8F4`, Hairline `#E2DDD3`, Text `#1C1E24`, Accent `#007AFF`.
  - *Dark (Midnight Slate):* Background `#151921`, Card `#1E242E`, Hairline `#2D3544`, Text `#EAECEF`, Accent `#4DA3FF`.
- **Custom 100% Jalali Picker & iOS Passcode Lock:** Dedicated Jalali monthly calendar picker in `fa` mode and iPhone-style dot + circular keypad lock screen backed by salted SHA-256 verification.
