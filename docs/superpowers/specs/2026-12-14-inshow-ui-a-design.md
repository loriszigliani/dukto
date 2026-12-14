# Dukto In Show — nuova interfaccia "A: trascina sul dispositivo"

Data: 2026-12-14 · Branch: `feat/inshow-restyle`

## Perché
Il primo restyling (palette, font Funnel, logo) ha lasciato la struttura del 2012: icone PNG vecchie,
barra viola in basso, schede testuali. Loris vuole un'interfaccia moderna e mandare un file a un PC
con un gesto solo, trascinandolo. Uso tipico: file tra Mac e PC Windows in LAN (ufficio/regia).

## Obiettivi
- Trascinare file/cartelle **sopra la scheda di un dispositivo** → invio immediato a quel dispositivo.
- Ogni dispositivo in elenco mostra **sistema + indirizzo IP** (es. `Windows · 192.168.8.115`).
  La propria scheda ("tu") mostra il proprio IP principale.
- Icone moderne a linea al posto dei PNG; via la barra viola in basso.
- Resta compatibile col protocollo Dukto (Windows/Android invariati).

## Non obiettivi
- Niente finestra larga a due colonne (opzione C scartata).
- Niente cambi al protocollo di rete, alla ricezione o alle notifiche.
- Android/iOS e qml/old non toccati.

## Anti-obiettivi
- Mandare un file al dispositivo sbagliato per un rilascio impreciso.
- Perdere funzioni esistenti (testo, appunti, cartella, screenshot, IP remoto, profilo, impostazioni).

## Approcci considerati
- **A — trascina sul dispositivo (scelto da Loris)**: un gesto, schede come bersagli di rilascio.
- B — area di rilascio fissa + scelta destinatario a pillole: più sicuro, ma due passaggi.
- C — finestra larga, dispositivi a sinistra e attività a destra: più spazio, finestra grande.

## Design
**Intestazione** (sostituisce schede + barra in basso): logo inshow a sinistra; a destra icone
- Ricevuti (apre cartella destinazione)
- Recenti (pagina file ricevuti)
- Impostazioni (da cui si raggiungono anche Indirizzi IP e Info)

**Elenco dispositivi**: schede arrotondate (avatar 40px arrotondato, nome, `sistema · IP`, freccia).
- Clic → pagina invio attuale (testo, appunti, file, cartella, screenshot).
- Trascinando file sulla finestra, ogni scheda diventa bersaglio: bordo tratteggiato viola +
  "Rilascia per inviare" sulla scheda sotto il puntatore; rilascio → invio a quel dispositivo.
- Rilascio fuori dalle schede: se c'è un solo dispositivo va a lui (comportamento attuale),
  altrimenti nulla e un suggerimento "Rilascia sopra un dispositivo".
- Scheda "Connessione IP" resta in fondo, tratteggiata, non è bersaglio di rilascio.
- La pagina invio continua ad accettare il rilascio ovunque (comportamento attuale).

**Icone**: font Tabler Icons (MIT) incluso nell'app, usato come testo → colore dal tema, nitide a
ogni dimensione, chiaro/scuro automatici. Sostituisce anche freccia "indietro" e avatar generici.

## Come (scelte tecniche, mie)
- Rilascio gestito in QML (`DropArea` su ogni scheda e sulla pagina); `DuktoWindow` smette di
  intercettare drag/drop così gli eventi arrivano al QML.
- Nuovo `GuiBehind::sendFilesTo(ip, port, urls)` (Q_INVOKABLE) che riusa il percorso di
  `sendDroppedFiles`.
- IP: il modello dispositivi espone già l'IP; il sottotitolo diventa `sistema · IP`.
  Proprio IP dal modello indirizzi esistente (primo IPv4 non loopback).

## Lasciato a chi implementa
Dimensioni esatte, animazioni, scelta dei singoli glifi Tabler, testo dei suggerimenti.
