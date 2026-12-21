# Local AI Agenda · 0.1.0

Agenda per iPhone in SwiftUI, in italiano, da iOS 17. Puoi scrivere un impegno o gestirlo dal calendario mensile. Il testo viene interpretato sul dispositivo con regole per comandi semplici. La prova con un modello linguistico è ancora da fare.

## Avvio in Xcode

1. Apri **Agenda.xcodeproj**. Dal terminale nella cartella del progetto puoi usare `open Agenda.xcodeproj`.
2. Nella barra in alto scegli lo schema **Agenda Demo** e un simulatore iPhone installato.
3. Premi **⌘R**. La scritta “Prova in memoria · Dati temporanei” conferma che sei in demo. Gli eventi di questa sessione spariscono quando termini l’app.

Lo schema Demo parte senza debugger per evitare attese durante il collegamento al simulatore. Per usare i breakpoint nella demo, attiva **Debug executable** in **Product → Scheme → Edit Scheme → Run → Info**. Lo schema **Agenda** mantiene il debugger attivo.

Per l’iPhone fisico scegli il dispositivo come destinazione. Se Xcode richiede la firma, seleziona il target **Agenda**, poi **Signing & Capabilities** e il tuo **Team**.

## Prima prova

| Scrivi e premi Invia | Cosa succede |
| --- | --- |
| Domani palestra dalle 18 alle 19 | Vedi la conferma con giorno e orari. Toccala per aprire la scheda. |
| Sposta l’ultimo evento a domani alle 15 | Lo stesso impegno passa alle 15–16. Anche gli eventi creati a mano possono essere l’ultimo evento. |
| Elimina l’ultimo evento | Leggi il riepilogo. Annulla per tenere l’evento o conferma per eliminarlo. |
| Domani alle 10 | Completa il titolo nella scheda prima di salvare. |

Scrivi qualche parola e tocca **‹ Calendario**. Con **Oggi** torni alla data corrente, con **+** aggiungi al giorno selezionato. Tocca **Scrivi** per ritrovare la bozza. La scheda con **Annulla** e **Salva** è comune a tutti i flussi.

## Calendario Apple

Lo schema **Agenda** usa EventKit. L’app chiede l’accesso completo quando serve. Mostra gli eventi dei calendari accessibili e crea nel calendario predefinito di iPhone. Un comando completo può salvare subito. Prima della prova imposta un calendario di test come predefinito. Le modifiche agli eventi esistenti riguardano il calendario di origine. Se l’account sincronizza gli eventi, anche queste modifiche si sincronizzano.

Lo schema Demo passa l’argomento di avvio `--demo` da Xcode. Se riapri l’app dall’icona, parti in modalità Calendario Apple. Controlla la scritta in alto prima di fare prove.

## Comandi e limiti

- Usa oggi, domani, dopodomani, un giorno della settimana, una data come 24/12/2026 o 24 dicembre. Per gli orari usa “alle 15:30” oppure “dalle 15 alle 16:30”. Una nuova voce senza fine esplicita dura un’ora.
- “Sposta la riunione” cerca i titoli da oggi per i prossimi 12 mesi. Se ci sono più corrispondenze, scegli quale aprire. Per gli spostamenti per titolo controlla la scheda e salva.
- L’interprete gestisce un impegno alla volta. Se una frase non viene riconosciuta, puoi portarla nella scheda manuale. Le sovrapposizioni richiedono una scelta. Le eliminazioni richiedono sempre conferma.
- Le serie, gli inviti e gli eventi di giornata intera si consultano in sola lettura. Per modificarli usa Calendario Apple.

## Codice e verifiche

- [AgendaApp.swift](Agenda/AgendaApp.swift) seleziona l’archivio e mostra le viste.
- [AgendaModel.swift](Agenda/Core/AgendaModel.swift) conserva la bozza, il giorno e lo stato delle operazioni.
- [ItalianInterpreter.swift](Agenda/Core/ItalianInterpreter.swift) interpreta un comando e prepara la proposta.
- [AgendaService.swift](Agenda/Core/AgendaService.swift) verifica le scritture manuali e quelle dal testo. [EventKitStore.swift](Agenda/EventKitStore.swift) le applica a Calendario.
- [AgendaTests.swift](AgendaTests/AgendaTests.swift) usa dati fittizi. Esegui i test in Xcode con **⌘U** oppure sul Mac con `swift test` dalla radice. Il pacchetto Swift serve solo ai test della logica.

## Documentazione di progetto

- [Percorso di apprendimento e metodo di lavoro](docs/percorso-swift.md)
- [Bozze per iPhone e interazioni](docs/interfaccia.md)
- [Requisiti e criteri di accettazione](docs/requisiti.md)
- [Architettura proposta](docs/architettura.md)
- [Prove manuali e misure sul dispositivo](docs/verifica.md)
