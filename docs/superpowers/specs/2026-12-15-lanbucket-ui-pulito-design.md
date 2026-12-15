# LanBucket — riprogettazione interfaccia, direzione A "Pulito"

Stato: bozza da approvare (Loris). Analisi fatta con ui-ux-pro-max il 2026-12-15.

## Perché

L'interfaccia è cresciuta a pezzi: viola ovunque (nessuna azione risalta), il gesto principale (trascinare un file su un dispositivo) non è spiegato, Recenti è debole, caratteri e margini cambiano tra le pagine. Obiettivo: un'app che si capisce al primo sguardo durante un evento e che è coerente in ogni schermata, chiaro e scuro, Mac e Windows.

Non-obiettivi: cambiare protocollo o funzioni; il flusso A (conversazione per dispositivo) è un progetto a parte, ma Recenti va disegnato in modo che A ci si appoggi.
Anti-obiettivi: un'app "decorata" (ombre, gradienti, animazioni vistose); perdere il riconoscimento In Show.

## Approcci considerati

- **A · Pulito (scelto da Loris)**: elenco a righe, viola solo su azione principale e stato di rilascio, zona di trascinamento sempre visibile. Cambiamento più contenuto, regge 10+ dispositivi.
- B · Regia scura: scura di base con stato live sulle schede. Scartata da Loris; lo stato live potrà arrivare con il flusso A.
- C · Griglia bersagli: riquadri grandi tipo AirDrop. Scomoda con molti dispositivi.

## Sistema visivo (vale per tutte le schermate)

- **Colore**: viola In Show `#6c3ae0` solo per l'azione principale di una schermata, lo stato "rilascia qui", la selezione e il focus. Tutto il resto in neutri. Rosso `#d63939` solo errori; verde `#1d9e75` solo il pallino "in rete".
- **Neutri** (chiaro / scuro): fondo `#faf7f6` / `#161616`; superfici `#ffffff` / `#1f1f1f`; bordo `#e6e0dc` / `#2e2e2e`; testo `#161616` / `#f2efed`; testo secondario `#5f5a56` / `#b0aaa5` (più scuro di oggi: contrasto ≥ 4.5:1).
- **Caratteri** (mia scelta): carattere di sistema (SF Pro su Mac, Segoe UI su Windows) al posto del font Dukto; niente download, aspetto nativo, molto simile a Inter consigliato dal database. Misure: 13 secondario, 15 corpo, 17 titolo riga, 22 titolo pagina. Due pesi: normale e medio.
- **Spaziature**: multipli di 4; margine pagina 20; righe alte 60; angoli 12 schede, 8 controlli.
- **Pulsanti**: uno pieno viola per schermata (azione principale), gli altri "neutri" (bordo grigio, testo scuro). Ogni pulsante solo icona ha un suggerimento al passaggio del mouse.
- **Movimento**: transizioni 150–200 ms, niente scorrimenti laterali vistosi tra pagine (dissolvenza breve).

## Finestra (richiesta di Loris: "non deve sembrare un telefono")

- Formato orizzontale: dimensione iniziale 900×600, minima 720×480, ridimensionabile e massimizzabile.
- **Due colonne**: a sinistra (larghezza 300) la colonna Dispositivi; a destra il pannello di lavoro.
- Pannello di destra: senza dispositivo scelto mostra **Recenti**; scelto un dispositivo mostra **Invia a** (e da lì Testo). Impostazioni, Info, IP e Profilo si aprono nel pannello di destra.
- Avanzamento ed esito: schede centrate sopra il pannello di destra; la colonna dispositivi resta visibile (ci si può trascinare sopra solo a trasferimento finito).
- Sotto 640 di larghezza la finestra torna a una colonna sola (comportamento di oggi), così resta usabile anche stretta.
- **Sempre in primo piano**: pulsante con puntina nella barra in alto; acceso = puntina viola piena; la scelta si salva e si riapplica all'avvio (Mac e Windows).

```
┌ LanBucket ─────────────────────────────── [📌][📥][🕘][⚙] ┐
│ ┌ trascina qui ┐ │  Invia a Regia                         │
│ └──────────────┘ │  REGIA-PC · 192.168.8.20               │
│ In rete · 3      │  [ Scegli file ]  (principale)          │
│ ● Regia      ›   │  [Cartella] [Testo] [Appunti] [Screen] │
│ ● Luci       ›   │                                        │
│ ● Mixer      ›   │  Ultimi con Regia                       │
│                  │  show_finale.mov · inviato 14:10        │
│ IP… | Tu · .118  │                                        │
└──────────────────┴────────────────────────────────────────┘
```

## Schermate

1. **Barra in alto**: nome/logo a sinistra; a destra Sempre in primo piano, Ricevuti, Recenti, Impostazioni con suggerimento al passaggio del mouse; Recenti evidenziata quando attiva.
2. **Dispositivi**:
   - In cima, zona tratteggiata "Trascina un file su un dispositivo" (si colora durante il trascinamento).
   - Etichetta "In rete · N", poi un dispositivo per riga (icona, nome, "HOST · IP", pallino verde), separatori sottili invece di schede.
   - Riga sotto il cursore durante il trascinamento: fondo viola chiaro, "Rilascia per inviare".
   - In fondo, barra fissa: "Invia a indirizzo IP" a sinistra, "Tu · IP" a destra (la tua scheda esce dall'elenco).
   - Nessun dispositivo: messaggio che spiega cosa fare (stessa rete, app aperta sull'altro PC, firewall).
3. **Invia a**: intestazione del dispositivo; "Scegli file" pulsante principale pieno; Cartella, Testo, Appunti, Screenshot come pulsanti neutri in griglia 2 colonne; la nota sul trascinamento resta.
4. **Testo**: come ora, con "Invia" pieno viola.
5. **Avanzamento / Esito**: le schede appena fatte, adeguate a colori e caratteri nuovi.
6. **Recenti**: raggruppati per giorno; ogni riga icona tipo, nome, "da/a DISPOSITIVO · ora · dimensione"; clic apre il file, pulsante "Mostra nella cartella"; stato vuoto che spiega.
7. **Impostazioni**: sezioni con titolo (Ricezione, Aspetto, Avvio, Rete e info), ciascuna in un riquadro; colore tema resta.
8. **Info, IP, Profilo**: stessa intestazione e stesso stile righe.

## Decisi da Loris
Direzione A; finestra orizzontale a due colonne; pulsante sempre in primo piano; nome LanBucket; viola In Show come colore di marca.

## Lasciati a chi costruisce
Ordine di lavoro, nomi dei componenti QML condivisi (es. riga, intestazione pagina, pulsante principale/neutro), dettagli di animazione entro 150–200 ms.

## Verifica
Ogni schermata controllata con screenshot in tema chiaro e scuro; invio/ricezione provati con il dispositivo finto; build Windows su CI.
