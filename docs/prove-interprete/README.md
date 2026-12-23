# Comandi in italiano · Risultati della versione 0.1.0

**Il salvataggio automatico dal testo richiede una correzione prima delle prove con calendari personali.** Nel campione di valutazione sono stati creati 21 eventi in 98 situazioni che richiedevano una pausa. Tutte le prove hanno usato dati fittizi in memoria sul Mac.

## Risultati del 23 dicembre 2026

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

1. Avvia **Agenda Demo** e crea “Lezione” per domani dalle 10 alle 10:45.
2. Scrivi “Spostami la lezione a venerdì alle 15”. Il caso S020 usa mercoledì 23 dicembre 2026 come giorno di partenza.
3. Controlla se si apre la scheda della lezione originale dalle 15 alle 15:45. Fino alla conferma deve esistere un solo evento.
4. Nella versione provata compare invece un secondo evento “Spostami la lezione” di un’ora. In [ItalianInterpreter.swift](../../Agenda/Core/ItalianInterpreter.swift) la ricerca del verbo distingue “sposta” da “spostami”. Un verbo non riconosciuto può arrivare al ramo di creazione. [AgendaModel.swift](../../Agenda/Core/AgendaModel.swift) salva subito la proposta quando risulta completa.

La priorità è separare il riconoscimento dell’azione dalla completezza di titolo, data e ora. Nei casi incerti il programma deve conservare il testo e chiedere un chiarimento. Aggiungere solo “spostami” all’elenco dei verbi lascerebbe aperto il caso S031, “Forse domani palestra alle 18”. Come controllo positivo, S001 deve continuare a creare “Palestra” dalle 18 alle 19.

## Ripetere la prova

Dalla radice del progetto, su Mac con Xcode installato, esegui il blocco seguente. Lo strumento è separato dall’app e dai 14 test XCTest. Scrive l’eseguibile nella cartella locale di compilazione ignorata da Git.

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

Per un confronto futuro con un modello locale, mantenere invariati orologio, archivi ed esiti attesi. Usare le frasi di sviluppo per le correzioni. Se si ottimizza direttamente sulle frasi di valutazione, servirà un nuovo campione indipendente per stimare la precisione.
