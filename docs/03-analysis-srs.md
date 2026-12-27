# Phase 3: System Analysis & SRS — PMPP

**Status:** Approved  
**Date:** 2026-12-27

---

## 1. 3D Plan Categorization Model

### 1.1 Horizon (Time Scope)
- **Daily (`daily`):** Actionable plans for a specific day (Today).
- **Short-Term (`shortTerm`):** Weekly or monthly plans/milestones.
- **Long-Term (`longTerm`):** Quarterly, semester, or yearly goals.
- *Optional Hierarchy:* Daily items may be standalone or linked to a Short-Term / Long-Term parent.

### 1.2 Category (Subject Context)
User-customizable color-coded categories (with defaults: *University/Study*, *Project/Work*, *Event/Coordination*, *Personal*). Users can create, edit, and delete categories in Settings.

### 1.3 Five-State Lifecycle
- `todo` — Queued, not yet started.
- `inProgress` — Multi-day / heavy work underway, tracked via Subtasks (smaller steps/chapters) and completion percentage (`0–100%`).
- `waiting` — Blocked waiting on another person/party (`waitingFor` + `followUpAt`).
- `done` — 100% completed.
- `cancelled` — Struck through and archived while preserving history.

---

## 2. Core Screens & Navigation (Logical Scope)
1. **Today (Home Screen):** Displays only today's plans (filterable by Category), alongside a compact rollover prompt for unfinished previous-day tasks and due follow-up alerts.
2. **Short-Term & Long-Term Dashboard:** Dashboard-style overview showing progress metrics, category summaries, and linked short-term/long-term goals with their subtasks.
3. **Waiting / Follow-ups:** Dedicated list of blocked/delegated tasks awaiting external replies.
4. **Settings (Full Control):** Language & calendar switch, balanced theme selector, custom category manager, hashed PIN lock setup, JSON backup export/import, and offline AI module info.
5. **Improved Menu:** Refined, minimal navigation structure finalized in Phase 4 (Design).

---

## 3. Modular System Requirements

| Module | Responsibilities & Requirements |
| :--- | :--- |
| **Storage & Backup** | Offline local persistence (`IndexedDB` on iOS PWA; native SQLite/file on Android/Desktop) + JSON Export/Import backup to prevent data loss. |
| **Security (Hashed PIN)** | 100% local data; optional app lock PIN stored and verified strictly via **salted cryptographic hash (SHA-256)** — plaintext PIN is never stored or compared. |
| **Localization & Calendar** | `fa` (RTL) uses **100% Jalali (Shamsi)** dates *everywhere*, including a custom Jalali date picker; `en` (LTR) uses **100% Gregorian** dates and picker. |
| **Planning Engine** | 3-tier hierarchy, custom categories, 5-state lifecycle, subtasks progress, auto-recurrence (`none/daily/weekly/monthly`), and smart rollover. |
| **Reminder Bridge** | In-app overdue/follow-up alerts + one-tap `.ics` export to Apple Calendar/Reminders for lock-screen alarms on iOS PWA (and native notifications on Android/Desktop). |
| **Offline Modular AI** | Decoupled module (`Raw Input + Context -> Preview Drafts -> User Confirmation`). Ships with fast `<5 ms`, lag-free offline Persian/English parser; no online API in v1.0, extensible for future local/custom models. |

---

## 4. Non-Functional Requirements
- **Responsiveness:** Instant UI feedback (`<100 ms`) with zero freezing during AI preview generation.
- **Visual Comfort:** Balanced, eye-friendly Dark and Light themes (no glaring pure white or harsh pure black).
- **Testability:** Unit tests for every domain, security, calendar, storage, and AI module before integration testing.
