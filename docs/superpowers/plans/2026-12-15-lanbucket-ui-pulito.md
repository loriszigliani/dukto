# LanBucket UI "Pulito" Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Apply direction A "Pulito" with a landscape two-column window and an always-on-top toggle.

**Architecture:** `Dukto.qml` decides `wide = width >= 640`. `DuktoInner` lays out the devices column (300 px) and a right pane (Recenti / Info); in wide mode `DuktoOverlay` covers only the right column below the top bar, so send/settings/progress open beside the device list. Page switching becomes opacity-only (180 ms) with x bound to layout, replacing state-driven x slides. Always-on-top is a persisted `GuiBehind` property applied to the `DuktoWindow` flags.

**Tech Stack:** Qt 6 / QML (QtQuick 2.14 imports), C++17, CMake. No test suite exists: verification is build + QML warning scan + screenshots (light and dark) + fake peer transfers (`scratchpad/fake/fakepeer.py`).

**Spec:** `docs/superpowers/specs/2026-12-15-lanbucket-ui-pulito-design.md`

## Global Constraints

- Purple `theme.themeColor` only for: primary action, drop target, selection, focus, active toggle.
- Secondary text: light `#5f5a56`, dark `#b0aaa5`.
- Spacing multiples of 4; page margin 20; list rows 60 high; radius 12 cards, 8 controls.
- Transitions 150–200 ms, fades not slides.
- Wide layout ≥ 640 px window width; devices column 300 px.
- Default window 900×600 on first run of this layout; minimum stays 380×480 so the narrow fallback is reachable.
- Bundle id `it.inshow.dukto` and settings storage unchanged.
- All visible strings Italian.

## Review Focus

1. Drop on a device row while the right pane shows send/settings/recent must still send (only blocked during progress / terms / init error).
2. Resizing across 640 px must not leave a page invisible or a hidden page catching clicks (`enabled` follows visibility).
3. Always-on-top toggled on Windows: `setWindowFlag` hides the window; it must be shown again at the same geometry.
4. Old saved geometry (420×672) is replaced once by 900×600, not on every launch.
5. Dark theme: every new surface uses theme colors (no hard-coded light values except the error red and online green).

---

### Task 1: Theme tokens, always-on-top, window size

**Files:** `theme.cpp`, `settings.h/.cpp`, `guibehind.h/.cpp`, `duktowindow.cpp`, `qml/new/Icons.js`, `qml/new/TabBar.qml`

- [ ] Secondary text colours per Global Constraints in `theme.cpp`.
- [ ] `Settings::alwaysOnTop()/saveAlwaysOnTop(bool)` and `layoutVersion()/saveLayoutVersion(int)`.
- [ ] `GuiBehind` `Q_PROPERTY(bool alwaysOnTop READ … WRITE setAlwaysOnTop NOTIFY alwaysOnTopChanged)`; setter saves, sets `Qt::WindowStaysOnTopHint` on `mView`, re-`show()`s keeping geometry. Applied once at startup.
- [ ] At startup: if `layoutVersion() < 2` → `resize(900, 600)`, centre, save version 2.
- [ ] TabBar: pin button first (icons `pin`, `pinned` filled look via purple + active background), tooltip text on hover for all icon buttons ("Sempre in primo piano", "Apri cartella ricevuti", "Recenti", "Impostazioni").
- [ ] Build, launch, toggle pin, confirm window stays above another app; relaunch keeps it.
- [ ] Commit `feat: always-on-top toggle, landscape default window, darker secondary text`.

### Task 2: Two-column shell

**Files:** `qml/new/Dukto.qml`, `qml/new/DuktoInner.qml`, `qml/new/TabBar.qml`, `qml/new/DuktoOverlay.qml`, `guibehind.cpp` (`sendFilesTo`, `canAcceptDrop`)

**Interfaces:** `DuktoInner.wide: bool`, `DuktoInner.leftWidth: int` (300 wide, full width narrow); `TabBar.wide`, `TabBar.leftWidth`; `TabBar.topHeight` (56) used to place the overlay.

- [ ] `Dukto.qml`: `wide` binding; content uses full width in wide mode (no 680 cap); overlay anchored to the right column below `tabBar.topHeight` in wide mode, to the whole inner area in narrow mode.
- [ ] `DuktoInner`: devices page always visible in wide mode; right pane shows Recenti for state `buddies`/`recent`, Info for `about`; opacity-only transitions 180 ms; `enabled` mirrors visibility; vertical divider.
- [ ] TabBar title row: in wide mode "Dispositivi" over the left column and the right-pane title (Recenti / Info with back arrow for Info) over the right.
- [ ] `sendFilesTo`/`canAcceptDrop`/card DropArea: allowed unless overlay is `progress`, `termspage`, `initerr`.
- [ ] Verify: wide and narrow screenshots; drag-free check via fake peer: click device → send page on right, list still visible; send text completes; resize below 640 returns to old single column.
- [ ] Commit `feat: landscape two-column layout`.

### Task 3: Devices column

**Files:** `qml/new/BuddiesPage.qml`, `qml/new/BuddyListElement.qml`, `buddylistitemmodel.h/.cpp`, `guibehind.h/.cpp`

**Interfaces:** `GuiBehind.myAddressLine: QString` (NOTIFY when the me subtitle refreshes) = `"hostname · ip · ip"`; `GuiBehind.peerCount: int`.

- [ ] Dashed drop zone at top ("Trascina un file su un dispositivo"), purple tint while a drag is over the window.
- [ ] Label "In rete · N"; rows 60 high, separators instead of cards, green online dot, chevron; drop hover = purple tint row + "Rilascia per inviare".
- [ ] Me and IP entries removed from the list; bottom bar: "Invia a indirizzo IP" (opens IP send page) and "Tu · <myAddressLine>" (opens profile).
- [ ] Empty state when N = 0: "Nessun dispositivo in rete" + three checks (stessa rete, LanBucket o Dukto aperto sull'altro PC, firewall porta 4644).
- [ ] Verify with fake peer announce/goodbye (N=0 → empty state, N=1 → row), light and dark.
- [ ] Commit `feat: devices column redesign`.

### Task 4: Send, Recenti, Settings, secondary pages

**Files:** `qml/new/SendPage.qml`, `qml/new/RecentPage.qml`, `recentlistitemmodel.h/.cpp`, `guibehind.h/.cpp`, `qml/new/SettingsPage.qml`, `qml/new/AboutPage.qml`, `qml/new/IpPage.qml`, `qml/new/ProfilePage.qml`, `qml/new/ButtonDark.qml`

**Interfaces:** `ButtonDark.primary: bool` (filled purple, white label); `RecentListItemModel` role `day` ("Oggi", "Ieri", or locale short date); `GuiBehind.showInFolder(path)`.

- [ ] Send page: device header; "Scegli file" primary full width; Cartella, Testo, Appunti, Screenshot as neutral 2-column grid; drag note.
- [ ] Text page: "Invia" primary.
- [ ] Recenti: ListView sections by `day`; rows icon by type (Tabler file/folder/message), name, "da SENDER · ora · dimensione"; click opens; "Mostra nella cartella" icon button for files/dirs; empty state "I file ricevuti compariranno qui" replacing ":-(".
- [ ] Settings: sections Ricezione, Aspetto, Avvio, Rete e info, each in a bordered box with a small heading.
- [ ] About/IP/Profile: same header and row style.
- [ ] Verify each page light + dark; receive a file and a text from fake peer → Recenti groups under "Oggi", open and show-in-folder work.
- [ ] Commit `feat: send, recent, settings pages in the new style`.

### Task 5: Final check

- [ ] Full pass light/dark, wide/narrow; package, install to /Applications; Windows CI build after push (push only with Loris's OK).
- [ ] Whole-branch review by a fresh reviewer; fix Critical/Important.
