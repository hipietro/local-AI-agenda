# Imparare Swift costruendo l’agenda

Pietro scrive il codice dell’app. L’assistente spiega in italiano un concetto alla volta, discute le alternative e propone una piccola prova. Prima di suggerire la correzione esamina il tentativo di Pietro e l’eventuale errore di Xcode. Fornisce una soluzione completa o modifica i sorgenti solo su richiesta esplicita. Gli eventuali commenti nel codice sono in inglese.

Per ogni passo concordiamo prima il comportamento osservabile. Dopo la prova, Pietro spiega con parole proprie cosa è cambiato e perché. Manteniamo separati i commit relativi a obiettivi diversi.

## Prima prova · Conservare una frase

**Domanda di partenza.** Se la persona scrive «Domani alle 10» e apre il calendario per controllare un impegno, chi deve ricordare la frase fino al suo ritorno?

1. Su carta, separare il testo digitato dall’etichetta fissa del campo. Quale dei due può cambiare? Quale tipo Swift può rappresentarli?
2. In un Playground, provare a cambiare il contenuto di una stringa dichiarata con `let` e poi con `var`. Leggere il messaggio del compilatore e descrivere perché i due casi differiscono.
3. In SwiftUI, studiare come una vista legge un valore e come un campo ne scrive gli aggiornamenti. Prima di scegliere dove tenere lo stato, individuare quale vista resta in vita quando si apre il calendario.

**Verifica.** Digitare una frase e tornare dal calendario due volte. Il testo deve rimanere identico e non deve comparire nessun nuovo evento. Per questa prova non servono permessi di Calendario o un modello.

## Passi successivi

| Domanda | Concetto da studiare | Piccola prova |
| --- | --- | --- |
| Come distinguo due lezioni con lo stesso titolo? | Strutture e identità | Modificare solo la seconda |
| Come mostro gli impegni del giorno scelto? | Collezioni, filtri e date | Confrontare due giorni consecutivi |
| Perché Annulla non deve cambiare la lista? | Semantica dei valori e stato temporaneo | Cambiare il titolo e uscire senza salvare |
| Cosa succede se iOS nega l’accesso? | Operazioni asincrone e gestione degli errori | Distinguere accesso negato da elenco vuoto |
