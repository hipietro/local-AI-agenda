# Requisiti e obiettivi di prodotto

**Bozza 0.2 · iPhone · Italiano**

L’utente deve poter registrare un impegno prima di dimenticarlo. Se ha già in mente una frase, può inviarla subito. Se vuole guardare la settimana prima di scegliere un orario, può usare il calendario senza scrivere un comando. Nessuna delle due modalità richiede di scegliere una preferenza iniziale.

## Vincoli e proposte

- **Richiesti** — Schermata iniziale con campo di testo, freccia verso il calendario, gestione manuale completa e interpretazione locale. Obiettivo di compatibilità con gli iPhone da 6 GB di RAM in su, incluso iPhone 15 base.
- **Proposti per la prima versione** — Eventi singoli con orario, calendario mensile con lista giornaliera, un solo calendario di destinazione predefinito e interfaccia in italiano. Preferenza iniziale per iOS 17 o successivo, da verificare sui dispositivi obiettivo.
- **Da decidere** — Durata predefinita degli eventi senza fine esplicita, trattamento delle attività senza orario e scelta del calendario di destinazione quando ce ne sono più di uno.

Per questa fase “attività” indica un evento con data, inizio e fine. Promemoria spuntabili, ricorrenze modificabili, pianificazione automatica, inviti, widget e dettatura sono estensioni successive. Gli eventi ricorrenti già presenti si possono consultare. La modifica di una serie richiederà prima una scelta esplicita dell’ambito.

## Ordine di verifica

Il PoC parte dalle interazioni in bianco e nero su iPhone. Prima si verifica R02 con una bozza di testo, poi R03–R06 con dati in memoria. R01, R07–R13 descrivono il comportamento da valutare progressivamente con EventKit e il modello locale. Nessuna scelta di identità visiva per l’MVP è approvata.

## Criteri di accettazione

| ID | Scenario | Esito osservabile |
| --- | --- | --- |
| R01 | Apro l’app dopo la configurazione iniziale | Posso digitare subito. Nessuna selezione di modalità e nessuna attesa per il modello. |
| R02 | Tocco la freccia in alto a sinistra | In un tocco vedo mese, giorno selezionato e relativa lista. Tornando a Scrivi ritrovo la bozza. |
| R03 | Apro un altro mese e scelgo un giorno | Titolo, selezione e lista concordano. Un giorno vuoto offre comunque la creazione manuale. Oggi ripristina la data corrente. |
| R04 | Scelgo un giorno e tocco + | La scheda eredita la data. Titolo non vuoto e fine successiva all’inizio consentono un solo salvataggio, anche con doppio tocco. |
| R05 | Apro un evento e cambio orario | La scheda è precompilata. Il salvataggio aggiorna lo stesso evento. Se cambia giorno, l’evento sparisce dal vecchio elenco e compare nel nuovo. |
| R06 | Tocco Elimina | Leggo titolo e orario prima di confermare. Annulla conserva l’evento. Conferma lo rimuove anche dal riepilogo. |
| R07 | Invio «Domani palestra dalle 18 alle 19» | Viene creato un solo evento per domani alle 18–19. Vedo data e orario effettivi e posso aprirlo subito. |
| R08 | Dopo aver riaperto l’app scrivo «Sposta l’ultimo evento a venerdì alle 15» | L’app rilegge l’ultimo evento creato tramite l’app, anche a mano. Se il riferimento è valido sposta l’inizio e conserva la durata corrente. |
| R09 | Chiedo «Sposta la riunione» e ci sono due candidati | Nessuna scrittura. Posso distinguere i candidati per titolo, data e ora. L’app chiede solo i dati mancanti. |
| R10 | Il modello non si carica oppure il telefono è offline | Posso consultare e gestire manualmente gli eventi locali autorizzati. Posso trasferire il testo non interpretato nella scheda manuale. |
| R11 | L’accesso è negato, revocato o limitato | La UI distingue il permesso mancante da una giornata vuota e propone il recupero. Nessun falso messaggio di salvataggio. |
| R12 | Un evento cambia in Calendario mentre la scheda è aperta | Al salvataggio confronto la versione riletta con quella iniziale. In caso di differenze mostro i dati aggiornati senza sovrascriverli alla cieca. |
| R13 | Un comando o una modifica produce una sovrapposizione | Mostro i due intervalli e permetto di cambiare orario oppure di mantenere entrambi. Due eventi adiacenti non sono in conflitto. |

## Regole comuni

La richiesta di eliminazione richiede conferma anche se arriva dal prompt. Una data inesistente o un orario ambiguo non autorizzano una scrittura. Un errore mantiene i valori inseriti. Un evento di sola lettura resta consultabile con una spiegazione delle azioni non disponibili.

La misura di semplicità è il numero di azioni necessarie dopo l’avvio, esclusi digitazione e primo consenso di sistema. Per un comando completo puntiamo a un solo Invio. Per raggiungere la scheda di un nuovo evento di oggi puntiamo a due tocchi, freccia e +.
