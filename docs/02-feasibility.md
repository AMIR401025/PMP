# Phase 2: Feasibility Study — PMPP

**Status:** Approved (Option 2 Selected)  
**Date:** 2026-12-27

---

## 1. Technical Feasibility

### 1.1 Platform Strategy (Flutter: iOS-First PWA -> Android -> Desktop)
- **Local Toolchain:** Windows host with Flutter `3.44.0`, Dart `3.12.0`, Git, and Chrome verified operational.
- **Selected Delivery Option (Option 2 — iOS-First PWA):**
  - Priority 1 targets **iPhone XS via Safari PWA ("Add to Home Screen")**, eliminating the 7-day sideload expiry of unpaid Apple Developer accounts while keeping `$0` cost.
  - Priority 2 (Android native) and Priority 3 (Desktop) reuse the same modular Dart/Flutter core.

### 1.2 Local Persistence & Zero Data Loss
- **PWA Storage:** Offline browser storage (`IndexedDB`) preserves planning data locally without internet access.
- **Mitigation for Safari Cache/Eviction Risk:** Include a dedicated **Local Backup & Restore (JSON Export/Import)** capability in the storage module so user plans are never trapped or lost. (Priority 2 Android / Priority 3 Desktop will use native SQLite/file storage.)

### 1.3 Offline Modular AI Engine
- **Feasibility:** Fully feasible.
- **Design Constraint:** A heavy multi-GB LLM cannot run inside iOS Safari's ~1 GB tab memory cap on iPhone XS without crashing or freezing.
- **Decision:** Build a decoupled, modular `AiEngine` interface shipping in v1.0 with an **ultra-fast, 100% offline, deterministic/rule-based NLU engine** (`<5 ms` latency, zero UI freeze, zero external API calls). The contract remains open for future custom/local models in native builds or user-controlled local services.

### 1.4 Notifications When Phone Is Locked
- **Platform Constraint:** iOS Safari PWAs cannot schedule offline background local notifications when the app is closed/phone is locked (and Web Push requires an online server, violating the 100% offline requirement).
- **Approved Mitigation (Option 2):**
  1. Prominent in-app overdue, daily, and waiting follow-up alerts upon opening PMPP.
  2. One-tap **`.ics` calendar/reminder export** handing reminders directly to iOS Calendar/Reminders so iOS triggers true offline lock-screen alarms.
  3. Native offline local notifications reserved cleanly behind the `ReminderModule` abstraction for Priority 2 (Android) and Priority 3 (Desktop).

### 1.5 Security & Privacy
- 100% offline execution with zero telemetry or third-party servers.
- Optional local PIN lock and local storage protection supported natively inside the Security module.

---

## 2. Economic Feasibility
- **Total Cost:** `$0` (open-source stack, Windows dev machine, free GitHub Pages HTTPS hosting for PWA).

---

## 3. Operational Feasibility
- High daily usability on iPhone XS with permanent Home Screen icon, bilingual Persian (Jalali) / English (Gregorian) support, and eye-friendly balanced themes designed with user sign-off in Phases 3 and 4.

---

## 4. Risk Register

| Risk | Likelihood | Mitigation |
| :--- | :--- | :--- |
| iOS Safari PWA cannot fire offline lock-screen alarms directly | High (Platform Rule) | `.ics` export to Apple Calendar/Reminders + in-app alert banners + native notification adapter for Android |
| Safari data clearing wipes local IndexedDB | Low–Medium | Built-in one-tap JSON backup export/import |
| UI/UX or categorization mismatch | Medium | Iterative review & sign-off of categorization (Phase 3) and wireframes/theme palette (Phase 4) before coding |
| Heavy AI slowing UI | Prevented | Lightweight `<5 ms` offline parser in decoupled module; no blocking calls on main thread |
