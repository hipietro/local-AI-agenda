# Architettura proposta

Le [bozze per iPhone](interfaccia.md) descrivono il percorso utente. La prima integrazione usa Qwen3-0.6B tramite llama.cpp. Il modello è facoltativo e i [risultati del confronto](prove-interprete/README.md) motivano la conferma predefinita per Calendario Apple. La modalità di creazione immediata è configurabile separatamente per demo e calendario.

## Un solo percorso di scrittura

```mermaid
flowchart TD
    A["Testo"] --> B["Regole e modello locale"]
    B --> C["Comando strutturato"]
    D["Scheda manuale"] --> C
    C --> E{"Dati validi e completi?"}
    E -->|No| F["Correzione o chiarimento"]
    F --> C
    E -->|Sì| G["Verifica permessi, evento e conflitti"]
    G -->|Dubbio| F
    G -->|Nuovo impegno e invio immediato attivo| H
    G -->|Altri casi| K["Conferma utente"]
    K --> H["EventKit"]
    H --> I["Aggiorna viste e riferimento locale"]
```

| Componente | Responsabilità | Verifica isolata |
| --- | --- | --- |
| Viste SwiftUI | Bozza, data selezionata, scheda e stato di salvataggio | Navigazione con archivio di prova e modello assente |
| Interprete locale | Estrazione di operazione, riferimento e campi espressi | Confronto con comandi attesi in italiano |
| Servizio agenda | Risoluzione date, durata, campi mancanti, permessi, conflitti, conferma delle eliminazioni | Orologio e fuso orario controllabili |
| Adattatore EventKit | Ricerca per intervallo o identificatore, salvataggio e rimozione | Calendario dedicato sul dispositivo |
| Contesto locale | Riferimento all’ultimo elemento creato e preferenze | Riapertura, identificatore scaduto, eliminazione esterna |

## Come viene scelto il comando

1. Swift controlla la frase e risolve orari, date e verbi espliciti. Le richieste incomplete possono aprire la scheda. Se ci sono più date o un orario impossibile, il modello non interviene.
2. Se l’azione resta implicita e l’IA è attiva, [QwenClassifier](../Agenda/AI/QwenClassifier.swift) confronta i punteggi per quattro token, `add`, `move`, `delete` e `ask`. Con meno di 0,3 punti di distanza tra i primi due chiede un chiarimento. È una soglia sperimentale, priva di una calibrazione probabilistica.
3. Il modello riceve soltanto la frase. Swift ricava il riferimento dal testo originale e cerca gli eventi corrispondenti. L’utente sceglie in caso di omonimia. Le modifiche e le eliminazioni richiedono sempre la conferma. Al salvataggio il servizio rilegge l’evento e verifica di nuovo i conflitti.

Il tipo viene determinato in Swift, a partire dalle indicazioni esplicite e poi dal titolo. Il tipo predefinito è Avviso. Le categorie sono associate in locale agli identificatori EventKit. Avvisi, scadenze e promemoria usano un allarme relativo all’inizio dell’evento.

Il classificatore è un actor separato dalla UI. Carica i pesi alla prima richiesta, riusa le istruzioni iniziali e rimuove dalla sequenza i token dell’utente a ogni invio. Se si apre il calendario durante l’inferenza, la risposta viene scartata. Passando in background, disattivando l’IA o ricevendo un avviso di memoria, l’app rilascia il modello. Il calendario manuale funziona anche senza libreria o pesi.

## Esempio di modifica

L’utente crea a mano “Lezione” dalle 10 alle 11:30, chiude l’app e poi scrive «Sposta l’ultimo evento a venerdì alle 15». L’interprete può proporre:

```json
{
  "action": "update",
  "target": "last_created",
  "changes": { "dayExpression": "venerdì", "startTime": "15:00" }
}
```

1. Il servizio recupera l’identificatore registrato dopo l’ultima creazione riuscita. L’ordine di creazione è distinto dall’ordine cronologico degli impegni.
2. Rilegge l’evento da EventKit. Se manca o l’identificatore è cambiato, chiede quale evento usare. Non seleziona automaticamente un omonimo o l’evento precedente.
3. Risolve la data con calendario, ora locale e fuso del dispositivo. Se oggi è venerdì e l’ora proposta è passata, chiede quale venerdì. Verifica gli orari impossibili o doppi nel cambio di ora legale.
4. Applica solo i campi richiesti. Se la durata è ancora 90 minuti, la nuova fine è 16:30. Mantiene luogo, note e avvisi. Esclude l’evento stesso dal controllo delle sovrapposizioni.
5. Verifica che il calendario sia modificabile e i dati non siano cambiati durante la conferma. Salva l’evento esistente. Solo dopo il successo aggiorna il riferimento e ricarica le date interessate.

Lo stesso servizio riceve la nuova data scelta dal selettore manuale. Uno schema JSON valido riduce gli errori sintattici, ma il comando deve ancora superare tutte le verifiche di dominio.

## Dati e autorizzazioni

- EventKit è la fonte degli eventi. Con iOS 17+ il flusso completo richiede `NSCalendarsFullAccessUsageDescription` e `requestFullAccessToEvents()`. La sola scrittura impedisce di rileggere anche gli eventi creati dall’app. Chiedere il consenso quando serve e spiegare la ragione.
- Controllare `allowsContentModifications` e le restrizioni del singolo evento. Al ritorno in primo piano e dopo `EKEventStoreChanged` rileggere i dati visibili preservando le bozze. Un identificatore può cambiare se si cambia calendario.
- Salvare localmente solo riferimento, data dell’operazione e preferenze necessarie. Valutare SwiftData se occorre uno storico. Niente trascrizioni o descrizioni degli eventi nei log ordinari. L’eliminazione dell’ultimo evento invalida il riferimento.
- L’interpretazione del testo avviene sul telefono. La sincronizzazione degli eventi dipende dall’account calendario scelto dall’utente. Il primo test usa un calendario dedicato e dati fittizi.
- Tenere separata l’autorizzazione ai Promemoria fino all’introduzione delle attività spuntabili.

## Riferimenti tecnici

- Apple — [Accesso all’archivio](https://developer.apple.com/documentation/eventkit/accessing-the-event-store), [calendari scrivibili](https://developer.apple.com/documentation/eventkit/ekcalendar/allowscontentmodifications), [identificatori degli eventi](https://developer.apple.com/documentation/eventkit/ekevent/eventidentifier) e [salvataggio](https://developer.apple.com/documentation/eventkit/ekeventstore/save%28_%3Aspan%3Acommit%3A%29).
- Apple — [Memoria disponibile al processo](https://developer.apple.com/documentation/os/os_proc_available_memory).
- llama.cpp — [Integrazione Apple](https://github.com/ggml-org/llama.cpp/blob/master/docs/xcframework.md) e [generazione vincolata](https://github.com/ggml-org/llama.cpp/blob/master/grammars/README.md).
