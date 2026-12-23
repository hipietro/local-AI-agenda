# Piano di verifica

Le soglie sono obiettivi iniziali. Non sono ancora disponibili misure su un iPhone fisico.

## Stato della versione 0.1.0

Per ripetere le verifiche automatiche sul Mac, esegui `swift test` nella radice del progetto. I 14 test usano un archivio in memoria e un orologio di prova con fuso Europe/Rome. Coprono la conservazione della bozza, l’annullamento, la selezione del giorno, il doppio invio, le modifiche, la richiesta di conferma della cancellazione, i conflitti, l’accesso revocato, i riferimenti scaduti e l’ora legale. Il test di riapertura ricrea il servizio sullo stesso archivio di prova.

Per provare le viste usa lo schema **Agenda Demo** da Xcode. Con lo schema **Agenda**, su un calendario di test, verifica separatamente il consenso di iOS, la sincronizzazione con Calendario Apple, il riferimento dopo la chiusura del processo e la modifica esterna. Non concedere permessi al simulatore per le sole prove in memoria.

## 1. Prove del PoC su iPhone

Confrontare le [bozze statiche](interfaccia.md) con le viste SwiftUI usando dati in memoria. Controllare che la freccia resti raggiungibile con la tastiera aperta.

| Prova | Passi | Esito atteso |
| --- | --- | --- |
| Bozza | Digitare “Prova”, aprire il calendario e tornare | Testo intatto |
| Manuale | Aprire il prossimo mese, scegliere il 2, premere + e salvare “Corso” dalle 15 alle 16 | Una riga il 2 |
| Validazione | Aprire Corso, impostare fine alle 14 e salvare | Errore leggibile, scheda ancora aperta |
| Spostamento | Cambiare giorno al 3, fine alle 16 e salvare | Una riga il 3, nessuna il 2 |
| Eliminazione | Annullare la prima conferma, poi ripetere e confermare | Prima la riga resta, poi scompare |

Le prove seguenti richiedono anche l’interprete locale.

| Prova | Passi | Esito atteso |
| --- | --- | --- |
| Dal testo alla scheda | Inviare “Domani palestra dalle 18 alle 19”, aprire la ricevuta e cambiare titolo | Titolo aggiornato anche nel calendario |
| Dalla scheda al testo | Creare un evento manuale di 45 minuti, poi inviare “Sposta l’ultimo evento a domani alle 15” | Stesso evento domani dalle 15 alle 15:45 |
| Caso non riconosciuto | Inviare “Un giorno andiamo al mare” | Nessuna scrittura, possibilità di completare a mano |

## 2. Primo incremento nativo

1. Costruire in SwiftUI la navigazione e la scheda su un archivio in memoria. Ripetere le prove manuali con il motore AI disabilitato.
2. Collegare EventKit su un calendario di test. Creare un evento, leggerlo in Calendario Apple, modificarlo lì, riaprire l’app e controllare i dati. Eliminare dalla nostra app e verificare la rimozione in Calendario.
3. Coprire accesso negato, sola scrittura, revoca durante la modifica, eventi non modificabili, doppio invio, cambio di mese, mezzanotte, ora legale e identificatore che non risolve più un evento.
4. Testare con VoiceOver e caratteri grandi. Registrare tocchi e ostacoli per aggiunta, ricerca, correzione ed eliminazione.

## 3. Scelta del modello locale

Il [confronto di riferimento con 200 frasi italiane](prove-interprete/README.md) è stato eseguito sulla versione a regole `485ed49`. In 21 dei 98 casi di valutazione che richiedevano di attendere, l’app ha scritto un evento. Usare **Agenda Demo** per riprodurre questi errori prima di provare il salvataggio automatico con dati personali.

Confrontare prima una versione a sole regole, poi candidati leggeri come Qwen3 0.6B e LFM2.5 1.2B Instruct. Annotare versione, licenza, quantizzazione, dimensione del contesto, runtime e configurazione. Prima di distribuire i pesi verificare i termini di redistribuzione.

Usare le 200 frasi italiane sintetiche con orologio, fuso, eventi iniziali ed esito atteso. Tenere separati i 50 esempi di sviluppo e i 150 di valutazione. Il campione comprende date relative, correzioni, durate, richieste incomplete, conflitti e più attività nella stessa frase. Per funzionalità non supportate l’esito atteso è un chiarimento senza scrittura.

| Indicatore | Criterio proposto |
| --- | --- |
| Comandi semplici corretti | Almeno 95% con operazione, bersaglio, campi e valori conservati tutti corretti |
| Scritture su casi ambigui e cancellazioni senza conferma | Zero nel campione. Ogni caso blocca l’automazione di quel flusso |
| Da Invio alla ricevuta, modello già in memoria | 95° percentile inferiore a 1 s |
| Da Invio alla ricevuta, caricamento incluso | 95° percentile inferiore a 3 s |
| Picco di memoria dell’intera app | Sotto 2 GB come traguardo iniziale, senza terminazioni o degrado del percorso manuale |

Misurare su build Release senza debugger. Partire dall’iPhone 15 base, poi dall’iPhone 12 Pro e da altri dispositivi da 6 GB prima di dichiarare la compatibilità. Usare almeno 30 avvii a freddo e 100 richieste a caldo per configurazione. Registrare versione iOS, stato termico, mediana, 95° percentile, errori e picco di memoria con Instruments. Distinguere il caricamento anticipato durante la digitazione dal tempo effettivo dopo Invio. Ripetere offline con il modello già disponibile.

Se la precisione è insufficiente, presentare una bozza modificabile prima del salvataggio. Se i tempi sono eccessivi, misurare separatamente caricamento, interpretazione, validazione e scrittura. Il percorso manuale deve restare utilizzabile durante tutte le prove.
