# Dukto In Show — interfaccia A Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Elenco dispositivi moderno con IP, invio trascinando file sulla scheda del dispositivo, icone a linea e intestazione al posto della barra in basso.

**Architecture:** Drag & drop spostato da `DuktoWindow` (C++) al QML (`DropArea` per scheda); nuovo metodo `GuiBehind::sendFilesTo` riusa l'invio esistente. Icone da font Tabler (MIT) caricato con `FontLoader` e usato come testo. Il modello dispositivi espone già l'IP.

**Tech Stack:** Qt 6.12 (Homebrew), QML/QtQuick 2.14, C++17, CMake; build `scripts/build-macos.sh`.

**Spec:** `docs/superpowers/specs/2026-12-14-inshow-ui-a-design.md`

## Global Constraints
- Protocollo Dukto invariato; Windows/Android devono continuare a ricevere.
- Solo `qml/new` (Qt ≥ 5.14 path); `qml/old` non toccato.
- Bundle id resta `it.inshow.dukto` (permesso Rete locale già concesso).
- Testi UI in italiano, sentence case; palette e font del primo restyling.
- Nessuna funzione persa: testo, appunti, file, cartella, screenshot, IP remoto, profilo, impostazioni, indirizzi IP, info, recenti.

## Review Focus
- Rilascio con più dispositivi fuori da ogni scheda → nessun invio, suggerimento "Rilascia sopra un dispositivo".
- Rilascio sulla propria scheda ("tu") o su "Connessione IP" → non è bersaglio, nessun invio.
- Rilascio mentre un trasferimento è in corso (overlay progress) → ignorato.
- Rilascio sulla pagina invio (overlay "send") → invia al dispositivo della pagina, come oggi.
- Dispositivo senza IP leggibile / nome lungo → sottotitolo e nome troncati con elisione, niente sovrapposizioni.

Nessun test automatico esiste per la UI: ogni task si verifica con build + app avviata + controllo con screenshot (`app_screenshot`) e invio reale verso NCE (192.168.8.115).

---

### Task 1: Font icone Tabler

**Files:**
- Create: `qml/common/tabler-icons.ttf`, `qml/common/Tabler-LICENSE.txt`, `qml/new/Icons.js`
- Modify: `qml/common/common.qrc`, `qml/new/main.qrc`, `qml/new/Dukto.qml` (FontLoader `iconfont`)
- Create: `qml/new/Icon.qml`

**Interfaces:**
- Produces: componente `Icon { name: "settings"; size: 20; color: theme.textColor }`; `Icons.js` con mappa `name → codepoint` (solo glifi usati: inbox/folder, history, settings, arrow-left, chevron-right, device-desktop, device-laptop, device-mobile, world, upload, user, network, info-circle, file, folder-up, clipboard, text-size, screenshot).

- [ ] Scaricare `@tabler/icons-webfont@3.58.0` `dist/fonts/tabler-icons.ttf` (2,0 MB) e `LICENSE`; ricavare i codepoint da `dist/tabler-icons.min.css`.
- [ ] `Icon.qml`: `SText` con `font.family: iconfont.name`, `text: Icons.cp[name]`.
- [ ] Verifica: build ok, icona di prova visibile nello screenshot.

### Task 2: Intestazione con icone (via barra in basso)

**Files:** Modify `qml/new/TabBar.qml`, `qml/new/DuktoInner.qml`, `qml/new/ToolBar.qml` (rimosso dall'uso), `qml/new/SettingsPage.qml` (link Indirizzi IP e Info)

**Interfaces:**
- Consumes: `Icon` (Task 1).
- Produces: `TabBar` emette `clicked("recent"|"buddies")`, `openReceived()`, `showSettings()`; `DuktoInner` senza `ToolBar`, pagine ancorate al fondo.

- [ ] Logo a sinistra; a destra icone Ricevuti (`guiBehind.openDestinationFolder()`), Recenti (toggle `recent`/`buddies`, attiva in viola), Impostazioni.
- [ ] In Impostazioni, in fondo: righe "I tuoi indirizzi IP" (→ overlay `ip`) e "Info su Dukto In Show" (→ pagina about come overlay o stato `about`).
- [ ] Verifica: screenshot; ogni icona apre la pagina giusta; Indietro torna all'elenco.

### Task 3: Scheda dispositivo moderna con IP

**Files:** Modify `qml/new/BuddyListElement.qml`, `qml/new/BuddiesPage.qml`, `buddylistitemmodel.cpp:85` (sottotitolo), `buddylistitemmodel.cpp:48-59,216` (scheda "tu")

**Interfaces:**
- Produces: `BuddyListElement` con `property bool dropTarget` (vero per dispositivi reali: `buddyIp !== "" && buddyIp !== "IP"`), `property bool dropHover`.

- [ ] Sottotitolo dispositivi: `sistema · IP` (es. `Windows · 192.168.8.115`), con `System` = nome OS/host esistente.
- [ ] Scheda "tu": sottotitolo = primo IPv4 non loopback (dal modello indirizzi; `ipAddressesData`).
- [ ] Layout: card radius 12, bordo `theme.borderColor`, avatar 40px radius 10, freccia `chevron-right`; "Connessione IP" tratteggiata con icona `world`; via Flipable/rotazione.
- [ ] Verifica: screenshot mostra `NCE · … · 192.168.8.115` e il tuo IP.

### Task 4: Trascina sulla scheda → invio

**Files:** Modify `duktowindow.cpp:174-202` (rimuovere override drag/drop, tenere `setAcceptDrops`), `guibehind.h`/`guibehind.cpp` (nuovo metodo), `qml/new/BuddyListElement.qml`, `qml/new/BuddiesPage.qml`, `qml/new/SendPage.qml`

**Interfaces:**
- Consumes: `dropTarget` (Task 3).
- Produces: `Q_INVOKABLE void GuiBehind::sendFilesTo(const QString &ip, const QList<QUrl> &urls)` — imposta il destinatario come `showSendPage(ip)` e invia come `sendDroppedFiles`; ignora se `overlayState()` è `progress`/`termspage`/`initerr`.

- [ ] `DropArea` su ogni scheda bersaglio: in hover bordo tratteggiato viola + "Rilascia per inviare"; `onDropped` → `guiBehind.sendFilesTo(buddyIp, drop.urls)`.
- [ ] `DropArea` di sfondo in `BuddiesPage`: un solo dispositivo → invia a lui; più dispositivi → suggerimento "Rilascia sopra un dispositivo" per 2 s.
- [ ] `DropArea` su `SendPage`: comportamento attuale (`sendDroppedFiles`).
- [ ] Verifica (Review Focus 1–4): rilascio su NCE arriva su Windows; rilascio fuori/scheda "tu"/"Connessione IP" non invia; rilascio durante trasferimento ignorato.

### Task 5: Icone nelle altre pagine, pacchetto e commit

**Files:** Modify pagine con `BackIcon*.png` (`SettingsPage`, `SendPage`, `IpPage`, `ProfilePage`, `ShowTextPage`, `MessagePage`, `RecentPage`), pulsanti di `SendPage` con icone.

- [ ] Freccia indietro → `Icon { name: "arrow-left" }` in tutte le pagine; pulsanti invio con icona a sinistra.
- [ ] `./scripts/build-macos.sh`; installare in `/Applications/Dukto In Show.app`; invio reale verso NCE.
- [ ] Commit su `feat/inshow-restyle` e push su `origin`.

### Task 6: Icona app con frecce di trasferimento

**Files:** Create `macos/icon/DuktoInShowIcon.svg`; Modify `dukto.icns`, `dukto.png` (rigenerati), `qml/common/InShowSymbol.svg` (stesso disegno, usato in Info)

- [ ] Base: squircle viola `#6c3ae0` del simbolo In Show; dentro, al posto di cerchio e quadrato bianchi, due frecce bianche opposte (una verso destra in alto, una verso sinistra in basso) che richiamano lo scambio di file, mantenendo cerchio e quadrato del marchio come punte o estremità delle frecce.
- [ ] Mostrare 2–3 varianti a Loris prima di scegliere; poi rigenerare `.icns` (16–1024 px, come nel primo restyling: `qlmanage` → `sips` → `iconutil`).
- [ ] Verifica: icona nitida nel Dock e a 16 px nella barra menu.
