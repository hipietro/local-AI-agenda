# PoC · Flusso su iPhone

Tre bozze statiche in bianco e nero, ciascuna in formato verticale 393 × 852. Dimensioni e posizioni servono a ragionare sulla raggiungibilità dei comandi. Tipografia, icone e stile dell’MVP restano da scegliere.

## 1. Scrivi

<img src="schermi/scrivi.svg" width="320" alt="Schermata iniziale con freccia Calendario in alto, frase in corso, invio e spazio riservato alla tastiera.">

Al primo avvio della vista il cursore è nel campo. La frase disegnata è un esempio di bozza. **‹ Calendario** apre il calendario in un tocco senza inviare il testo. Con la tastiera aperta devono rimanere raggiungibili la freccia e Invio.

**Da provare** — È utile vedere il prossimo impegno mentre si scrive o distrae? La prima bozza lascia libero lo spazio tra campo e tastiera.

## 2. Calendario

<img src="schermi/calendario.svg" width="320" alt="Calendario di dicembre 2026 con il 14 selezionato, due eventi, pulsante più e ritorno a Scrivi.">

Si parte da oggi. Le frecce accanto al mese cambiano mese. Si seleziona un giorno per leggerne gli eventi in ordine di inizio. **+** apre la scheda con quel giorno già impostato. Una riga apre l’evento esistente. **Scrivi** ripristina la bozza. Una giornata vuota mantiene il pulsante + disponibile.

**Da provare** — La griglia mensile lascia abbastanza spazio alla lista? Con testo ingrandito provare anche l’elenco dei giorni. Per VoiceOver il 14 deve essere annunciato come “Lunedì 14 dicembre, selezionato, due eventi”.

## 3. Evento

<img src="schermi/evento.svg" width="320" alt="Modifica della lezione di Tecnologie web del 14 dicembre con titolo, giorno, orari, Salva, Annulla ed Elimina.">

La stessa scheda serve per creare e modificare. **Annulla** scarta la modifica. **Salva** aggiorna la lista e porta al giorno dell’evento. Se l’ora finale precede quella iniziale nella stessa data, la scheda resta aperta e spiega l’errore.

**Elimina evento** appare solo per un evento esistente. Prima della rimozione si confermano titolo, giorno e orario. Annullando la conferma si resta nella scheda con i dati intatti.

## Verifica su dispositivo

Controllare le aree di tocco, la leggibilità con testo ingrandito e l’ordine di lettura con VoiceOver. Provare il flusso su iPhone 15 e sullo schermo più piccolo supportato. Nessuna azione essenziale deve richiedere un gesto nascosto. Le [prove funzionali](verifica.md) si eseguiranno sull’implementazione nativa.
