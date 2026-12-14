# Idea futura: catalogo condiviso con versioni

Stato: idea, non progettata. Da riprendere dopo i flussi A (conversazione), B (invio a più dispositivi), C (invio rapido).

## Cosa vuole Loris

Una "cartella dello show" condivisa tra i PC in rete locale, senza internet e senza server centrale, ma **non** una sincronizzazione automatica di tutto:

- Ogni PC vede cosa c'è sugli altri (catalogo), senza scaricare nulla in automatico.
- Per ogni file o cartella si sceglie: **Scarica** (copia una volta), **Sincronizza** (resta aggiornato), oppure niente (solo visibile).
- **Versioni come salvataggi**: v1, v2, v3… ciascuna con **ora dell'ultima modifica** e **PC che l'ha fatta**; si vede se la propria copia è vecchia, si può scaricare o ripristinare una versione precedente.
- **Nessuna fonte di origine unica**: un file si prende da qualunque PC che ha la versione richiesta.
- Conflitti espliciti: due salvataggi contemporanei diventano due versioni affiancate, l'utente sceglie.

## Schizzo

```
Show "Concerto Arena" ─ 3 PC online
────────────────────────────────────────────────────────────
📁 Grafiche/              su REGIA, LUCI             [Sincronizza]
📄 rider_tecnico.pdf  v3  mod. 14:02 · Regia         [Scarica]  ✓ hai v2 → aggiorna
📄 show_finale.mov    v1  mod. 12:40 · Mixer         [Scarica]
📄 cue_list.xlsx      v5  mod. 14:10 · Luci          ● sincronizzato
     └ v5 14:10 Luci · v4 13:52 Regia · v3 13:20 Regia   [Ripristina]
```

## Versioning (deciso da Loris)

- Le versioni **non** si basano sul nome del file: si confrontano **hash del contenuto** e **data di ultima modifica**.
- Stesso hash = stesso contenuto, anche se il file ha nome o posizione diversa su un altro PC (nessun trasferimento inutile).
- Hash diverso sullo stesso elemento = nuova versione; la data di ultima modifica (e il PC che l'ha prodotta) ordina le versioni e indica la più recente.
- Due hash diversi con date sovrapposte da PC diversi = conflitto, mostrato come due versioni affiancate.
- Nome dell'app: **LanBucket**.

## Note tecniche iniziali

- Ogni PC tiene un indice dei propri file: percorso, dimensione, hash del contenuto, data ultima modifica, autore, catena di versioni.
- Gli indici si scambiano sulla LAN (come la discovery UDP attuale); i contenuti passano solo su richiesta, identificati dall'hash.
- Versioni: copia per ogni salvataggio (limite configurabile) oppure, più avanti, delta.
- Riferimenti: Syncthing (sync totale, niente selezione per file), Resilio Sync (selezione per file, ma chiuso e a pagamento).
- Rischi: conflitti, PC che rientrano dopo ore offline, file molto grandi, spazio disco delle versioni.
