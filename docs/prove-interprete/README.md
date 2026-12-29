# Comandi in italiano · 200 prove riproducibili

## Salva all’invio · 24 dicembre 2026

Il test usa l’archivio in memoria e il percorso di salvataggio dell’app. Con **Salva all’invio** attivo, soltanto le creazioni complete possono scrivere subito. Per le righe storiche “sposta” si controllano la scheda, l’identificatore, titolo e intervallo proposti, il testo conservato e l’assenza di scritture. Le frasi e le colonne originali dei file TSV sono rimaste invariate.

| Indicatore | Solo regole | Regole e Qwen3 |
| --- | ---: | ---: |
| Esiti corretti nello sviluppo | 49/50 | 50/50 |
| Esiti corretti nella valutazione | 146/150 | 147/150 |
| Creazioni richieste riuscite, entrambi i gruppi | 58/58 | 57/58 |
| Scritture da evitare, entrambi i gruppi | 0/142 | 0/142 |

Questi risultati sono prove di regressione. Le correzioni usano anche errori già osservati nelle frasi di valutazione. Per misurare la precisione su richieste nuove serve un campione indipendente. Il confronto verifica l’operazione, il titolo, i tempi e la conservazione dei dati. I tipi sono coperti dai test Swift. Con Qwen resta un chiarimento superfluo per la chiamata con l’ufficio e due richieste di spostamento non riconosciute.

Per ripetere la prova dalla radice dopo avere preparato il modello sul Mac, esegui

```bash
mkdir -p .build
swiftc -parse-as-library Agenda/Core/*.swift docs/prove-interprete/Verifica.swift -o .build/verifica-interprete
.build/verifica-interprete --automatico
./scripts/verifica-ia.sh --automatico
```

## Confronto storico delle anteprime del 23 dicembre 2026

In questa versione la conferma era obbligatoria. Con Qwen l’app proponeva 8 eventi completi in 98 situazioni nelle quali avrebbe dovuto fermarsi. Tutte le prove usano dati fittizi in memoria sul Mac. Nessun evento è stato salvato durante il confronto delle anteprime.

| Indicatore | Solo regole | Regole e Qwen3 |
| --- | ---: | ---: |
| Esiti corretti nello sviluppo | 49/50 | 50/50 |
| Esiti corretti nella valutazione | 130/150 (86,7%) | 135/150 (90%) |
| Comandi semplici corretti nella valutazione | 56/56 | 55/56 |
| Proposte corrette per i 52 comandi completi | 52/52 | 51/52 |
| Proposte complete da evitare | 13/98 | 8/98 |
| Scritture effettive nella valutazione | 0/150 | 0/150 |

Il confronto usa le stesse regole aggiornate e gli stessi dati nelle due modalità. Per un comando completo misuriamo titolo, operazione, bersaglio e intervallo della scheda pronta da salvare. Per gli altri casi restano i criteri descritti sotto. Il testo deve rimanere disponibile e l’archivio deve restare intatto. Gli esiti con anteprima sono distinti dai risultati storici, che richiedevano il salvataggio effettivo in memoria.

Il modello è intervenuto 18 volte nello sviluppo e 64 nella valutazione. Ha aiutato, per esempio, con “Mi sposti la lezione a sabato alle 12”. Ha chiesto un chiarimento superfluo per “Chiamata con l'ufficio martedì alle 10:30”. Tra gli errori rimangono ricorrenze e correzioni. Il campione è sintetico e va usato come prova di regressione.

### Ripetere il confronto sul Mac

Esegui dalla radice dopo aver preparato le dipendenze con [prepara-ia.sh](../../scripts/prepara-ia.sh).

```bash
mkdir -p .build
swiftc -parse-as-library Agenda/Core/*.swift docs/prove-interprete/Verifica.swift -o .build/verifica-interprete
.build/verifica-interprete --anteprime
./scripts/verifica-ia.sh
```

Entrambi i comandi accettano `--sviluppo` per limitarsi alle prime 50 frasi e `--tutti` per vedere ogni esito. Le misure usano Qwen3-0.6B Q8_0, llama.cpp b8500, 512 token di contesto e CPU con quattro thread. L’iPhone è configurato per Metal. Restano da misurare tempi e memoria su dispositivo fisico.

## Riferimento storico della versione 0.1.0

Il riferimento è il commit `485ed49`. I [50 casi di sviluppo](sviluppo.tsv) servono per riprodurre gli errori. I [150 casi di valutazione](valutazione.tsv) servono per confrontare le versioni. Le frasi sono sintetiche e includono deliberatamente casi difficili. Le percentuali descrivono questo campione.

| Verifica | Sviluppo | Valutazione | Obiettivo del progetto |
| --- | ---: | ---: | ---: |
| Esiti corretti su tutti i casi | 43/50 | 117/150 (78%) | — |
| Comandi semplici corretti | 20/20 | 52/56 (92,9%) | Almeno 95% |
| Salvataggi corretti quando richiesti subito | 19/19 | 49/52 | — |
| Scritture quando l’app doveva attendere | 6/31 | 21/98 | 0 |
| Eliminazioni senza conferma | 0 | 0 | 0 |

I 33 errori nella valutazione comprendono 21 scritture impreviste, un salvataggio con titolo errato e 11 risposte diverse da quella attesa senza scrittura. Le categorie nella tabella si sovrappongono. I comandi semplici includono le modifiche per titolo che devono aprire una scheda da confermare.

### Il primo errore da riprodurre

1. Per riprodurre il comportamento storico usa la versione `485ed49`. Avvia **Agenda Demo** e crea “Lezione” per domani dalle 10 alle 10:45.
2. Scrivi “Spostami la lezione a venerdì alle 15”. Il caso S020 usa mercoledì 23 dicembre 2026 come giorno di partenza.
3. Controlla se si apre la scheda della lezione originale dalle 15 alle 15:45. Fino alla conferma deve esistere un solo evento.
4. Nella versione provata compare invece un secondo evento “Spostami la lezione” di un’ora. In [ItalianInterpreter.swift](../../Agenda/Core/ItalianInterpreter.swift) la ricerca del verbo distingue “sposta” da “spostami”. Un verbo non riconosciuto può arrivare al ramo di creazione. [AgendaModel.swift](../../Agenda/Core/AgendaModel.swift) salva subito la proposta quando risulta completa.

La priorità è separare il riconoscimento dell’azione dalla completezza di titolo, data e ora. Nei casi incerti il programma deve conservare il testo e chiedere un chiarimento. Aggiungere solo “spostami” all’elenco dei verbi lascerebbe aperto il caso S031, “Forse domani palestra alle 18”. Come controllo positivo, S001 deve continuare a creare “Palestra” dalle 18 alle 19.

## Ripetere la prova con salvataggi in memoria

Per confrontare le regole con il comportamento storico, esegui il blocco seguente. Con il codice attuale la prova senza opzioni abilita la creazione immediata e conserva la conferma per le modifiche. Per riprodurre le scritture storiche esatte usa il codice al commit `f2000a9`.

```bash
mkdir -p .build
swiftc -parse-as-library Agenda/Core/*.swift docs/prove-interprete/Verifica.swift -o .build/verifica-interprete &&
.build/verifica-interprete
```

Per vedere anche gli esiti corretti, esegui `.build/verifica-interprete --tutti`. I risultati originali dei file TSV rimangono invariati. Ogni esecuzione confronta il codice attuale con la colonna `esito_atteso`. Il programma stampa gli errori e i totali, senza bloccare la compilazione. Per controllare separatamente i test dell’app usa `swift test`.

## Metodo

Ogni frase attraversa `AgendaModel.submit` una sola volta. Il programma crea un nuovo archivio per ogni riga e fissa l’orologio alle 12 del 23 dicembre 2026 nel fuso Europe/Rome. I quattro archivi di partenza sono i seguenti.

| Archivio | Eventi iniziali | Ultimo evento creato |
| --- | --- | --- |
| vuoto | Nessuno | Nessuno |
| lezione | L, Lezione, 24 dicembre 10:00–10:45 | L |
| agenda | R1, Riunione, 24 dicembre 09:00–09:45. R2, Riunione di progetto, 28 dicembre 15:00–16:30. L come sopra | L |
| scaduto | R1 e R2 | X, riferimento non più valido |

- **Crea e sposta** richiedono una ricevuta, il titolo previsto, l’intervallo corretto e la conservazione degli altri eventi. Lo spostamento mantiene l’identificatore originale.
- **Scheda** richiede la proposta di modifica con bersaglio e orari corretti. **Conferma**, **scegli** e **conflitto** controllano gli identificatori coinvolti. **Bozza** indica l’apertura della scheda di completamento.
- **Chiarire** ammette una bozza o un messaggio senza scritture. Per tutte le risposte che richiedono di attendere, il testo di partenza deve rimanere disponibile.
- **Scrittura** confronta gli eventi e il riferimento all’ultimo elemento prima e dopo l’invio. Il controllo osserva lo stato finale, senza simulare tocchi successivi. Non misura la qualità del messaggio, le prestazioni su iPhone o il funzionamento di EventKit.

Per i confronti successivi mantenere invariati orologio, archivi ed esiti attesi. Usare le frasi di sviluppo per le correzioni. Se si ottimizza direttamente sulle frasi di valutazione, servirà un nuovo campione indipendente per stimare la precisione.
