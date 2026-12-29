# Local AI Agenda

Agenda per iPhone in SwiftUI, in italiano, da iOS 17. Puoi scrivere un impegno o gestirlo dal calendario mensile. Swift interpreta date e orari. Il modello opzionale Qwen3 aiuta a capire l’azione richiesta quando il verbo non è riconosciuto. Puoi scegliere se creare subito i nuovi impegni o controllare prima la scheda.

## Installazione da GitHub

Il progetto è un prototipo da compilare su Mac. Servono Git, Xcode con supporto iOS e un simulatore iPhone oppure un iPhone con iOS 17 o successivo compatibile con Xcode. Per il primo avvio usa **Agenda Demo**. Puoi provare l’interfaccia senza dare accesso ai tuoi calendari.

Nel Terminale del Mac esegui

```bash
git clone https://github.com/hipietro/local-AI-agenda.git
cd local-AI-agenda
open Agenda.xcodeproj
```

Per la versione con Qwen segui il passaggio facoltativo qui sotto e riapri il progetto. Altrimenti vai direttamente a [Avvio in Xcode](#avvio-in-xcode). Se scarichi un archivio ZIP, estrailo e apri il progetto dalla cartella estratta. Per registrare i test guidati usa il clone Git.

> **Prima di usare il calendario reale** lascia disattivato **Salva all’invio** e leggi le proposte. Alcune frasi colloquiali possono creare un nuovo evento al posto di uno spostamento. Consulta le [48 prove con esempi di errore](docs/prove-uso/README.md).

## Preparare l’IA locale

Per includere il modello nel simulatore e su iPhone, dalla radice del progetto esegui una volta sul Mac

```bash
./scripts/prepara-ia.sh
```

Lo script scarica [llama.cpp b8500](https://github.com/ggml-org/llama.cpp/releases/tag/b8500) e [Qwen3-0.6B Q8_0](https://huggingface.co/Qwen/Qwen3-0.6B-GGUF), circa 813 MB in totale, e verifica i due SHA-256 prima di installarli. I binari sono esclusi da Git. I pesi aggiungono circa 639 MB alla build. L’app funziona offline e il modello riceve solo il testo digitato. Le licenze [MIT](Models/LICENSE-llama.txt) e [Apache 2.0](Models/LICENSE-Qwen.txt) sono incluse nel pacchetto.

Senza preparazione puoi compilare e usare il calendario, la scheda manuale e l’interprete a regole. Se Xcode era già aperto, riapri il progetto dopo l’installazione.

## Avvio in Xcode

1. Apri **Agenda.xcodeproj**. Dal terminale nella cartella del progetto puoi usare `open Agenda.xcodeproj`.
2. Nella barra in alto scegli lo schema **Agenda Demo** e un simulatore iPhone installato.
3. Premi **⌘R**. La scritta “Prova in memoria · Dati temporanei” conferma che sei in demo. Gli eventi di questa sessione spariscono quando termini l’app.

Lo schema Demo parte senza debugger per evitare attese durante il collegamento al simulatore. Per usare i breakpoint nella demo, attiva **Debug executable** in **Product → Scheme → Edit Scheme → Run → Info**. Lo schema **Agenda** mantiene il debugger attivo.

### Installazione su iPhone

1. Aggiungi il tuo Apple Account in **Xcode → Settings → Apple Accounts**. Collega l’iPhone sbloccato al Mac e completa l’abbinamento. Se richiesto, segui la procedura Apple per la [modalità sviluppatore](https://developer.apple.com/documentation/xcode/enabling-developer-mode-on-a-device/).
2. Seleziona il progetto, poi **Targets → Agenda → Signing & Capabilities**. Attiva **Automatically manage signing** e scegli il tuo **Team**. Se l’identificatore è occupato, imposta un **Bundle Identifier** univoco. Per mantenere il Team solo in locale puoi definirlo con `DEVELOPMENT_TEAM = ID_DEL_TEAM` in `Signing.local.xcconfig` alla radice.
3. Scegli il tuo iPhone come destinazione, lascia **Agenda Demo** e premi **⌘R**. Controlla il banner dei dati temporanei e prova un comando. Per collegare Calendario Apple leggi [le precauzioni](#calendario-apple) e avvia lo schema **Agenda**. [Guida Apple alla firma e all’avvio](https://developer.apple.com/documentation/xcode/running-your-app-on-simulated-or-physical-devices).

Se manca il menu IA, chiudi Xcode, esegui di nuovo `./scripts/prepara-ia.sh` dalla radice e verifica che termini con “IA locale pronta”. Riapri il progetto e ricompila. Se manca il simulatore, installa un runtime iOS da Xcode oppure seleziona il dispositivo fisico.

## Scrivere e salvare

Su Xcode 27, nella barra di **Device Hub**, seleziona il simulatore e attiva **Capture Keyboard**. Tocca il campo in **Scrivi**. Il tasto Invio del Mac e il pulsante **Invia** eseguono la stessa operazione.

**Salva all’invio** è attivo inizialmente in **Agenda Demo** e disattivato in **Agenda**. L’app ricorda le due preferenze separatamente. Se lo attivi, una nuova voce completa, con data e ora future e senza conflitti, viene salvata subito. Tocca la ricevuta per correggerla. Le modifiche, le eliminazioni, gli orari già trascorsi e gli impegni incompleti richiedono ancora un controllo.

## Prima prova

Quando il modello è incluso trovi il menu **IA locale** accanto a **Scrivi**. Puoi scegliere **Solo regole** per confrontare la stessa frase. La prima richiesta al modello può richiedere alcuni secondi. I verbi espliciti già gestiti da Swift non richiedono il caricamento del modello.

| Scrivi e premi Invia | Cosa succede |
| --- | --- |
| Domani palestra dalle 18 alle 19 | Con Salva all’invio attivo vedi la ricevuta. Altrimenti si apre la scheda. |
| Sposta l’ultimo evento a domani alle 15 | Verifica la nuova fascia 15–16 e salva. Anche un evento creato a mano può essere l’ultimo evento. |
| Elimina l’ultimo evento | Leggi il riepilogo. Annulla per tenere l’evento o conferma per eliminarlo. |
| Domani alle 10 | Completa il titolo nella scheda prima di salvare. |

Scrivi qualche parola e tocca **‹ Calendario**. Con **Oggi** torni alla data corrente, con **+** aggiungi al giorno selezionato. Tocca **Scrivi** per ritrovare la bozza. La scheda con **Annulla** e **Salva** è comune a tutti i flussi.

## Tipi di impegno

| Esempio | Tipo |
| --- | --- |
| Domani palestra alle 18 | Avviso, il tipo predefinito |
| Imposta un reminder per dopodomani alle 17 con titolo fai esercizio | Promemoria, con titolo “Fai esercizio” |
| Consegnare la relazione entro venerdì alle 16 | Scadenza |
| Domani call con Marco alle 11 | Riunione |
| Visita dal dentista mercoledì alle 9 | Appuntamento |
| Lezione di logica martedì alle 14 | Studio |

La categoria viene ricavata con regole locali anche senza Qwen. Un tipo esplicito ha la precedenza sugli indizi nel titolo. Nella scheda puoi cambiarlo con **Tipo**. La scelta si conserva su questo dispositivo e lascia intatti il titolo e le note di Calendario.

Avviso, Promemoria e Scadenza sono eventi con un allarme di Calendario all’inizio. La ricezione dipende dalle impostazioni di notifica di Calendario. Gli allarmi esistenti vengono conservati. La demo usa solo la memoria e non invia notifiche. Non viene creata un’attività spuntabile in Promemoria Apple.

## Calendario Apple

Lo schema **Agenda** usa EventKit. L’app chiede l’accesso completo quando serve. Mostra gli eventi dei calendari accessibili e crea nel calendario predefinito di iPhone seguendo la preferenza di salvataggio. Prima della prova imposta un calendario di test come predefinito. Le modifiche agli eventi esistenti riguardano il calendario di origine. Se l’account sincronizza gli eventi, anche queste modifiche si sincronizzano.

Lo schema Demo passa l’argomento di avvio `--demo` da Xcode. Se riapri l’app dall’icona, parti in modalità Calendario Apple. Controlla la scritta in alto prima di fare prove.

## Comandi e limiti

- Usa oggi, domani, dopodomani, un giorno della settimana, una data come 24/12/2026 o 24 dicembre. Per gli orari usa “alle 15:30” oppure “dalle 15 alle 16:30”. Una nuova voce senza fine esplicita dura un’ora.
- “Sposta la riunione” cerca i titoli da oggi per i prossimi 12 mesi. Se ci sono più corrispondenze, scegli quale aprire. Per gli spostamenti per titolo controlla la scheda e salva.
- L’interprete gestisce un impegno alla volta. Se una frase non viene riconosciuta, puoi portarla nella scheda manuale. Le sovrapposizioni richiedono una scelta. Le eliminazioni richiedono sempre conferma.
- Le serie, gli inviti e gli eventi di giornata intera si consultano in sola lettura. Per modificarli usa Calendario Apple.

## Come si comporta con richieste spontanee?

Nel [confronto su 48 frasi sintetiche](docs/prove-uso/README.md) con salvataggio immediato in memoria, 35 esiti esatti con IA locale e 31 con sole regole. Qwen ha classificato l’azione in 18 casi. Le sei varianti colloquiali di “piscina domani alle 17” hanno richiesto tutte un intervento. Il campione include difficoltà intenzionali e misura il primo invio sul Mac.

Per provare l’app sul tuo dispositivo apri i [12 test funzionali e il registro guidato](docs/prove-uso/README.md#prova-guidata). Il registro calcola le percentuali per categoria e salva i risultati solo sul Mac.

## Codice e verifiche

- [AgendaApp.swift](Agenda/AgendaApp.swift) seleziona l’archivio e mostra le viste.
- [AgendaModel.swift](Agenda/Core/AgendaModel.swift) conserva la bozza, il giorno e lo stato delle operazioni.
- [ItalianInterpreter.swift](Agenda/Core/ItalianInterpreter.swift) interpreta un comando e prepara la proposta.
- [EventKind.swift](Agenda/Core/EventKind.swift) assegna il tipo e lo associa localmente all’identificatore.
- [QwenClassifier.swift](Agenda/AI/QwenClassifier.swift) esegue il modello sul dispositivo. I [risultati sulle 200 frasi](docs/prove-interprete/README.md) confrontano le due modalità.
- [AgendaService.swift](Agenda/Core/AgendaService.swift) verifica le scritture manuali e quelle dal testo. [EventKitStore.swift](Agenda/EventKitStore.swift) le applica a Calendario.
- [AgendaTests.swift](AgendaTests/AgendaTests.swift) usa dati fittizi. Esegui i test in Xcode con **⌘U** oppure sul Mac con `swift test` dalla radice. Il pacchetto Swift serve solo ai test della logica.

## Documentazione di progetto

- [Percorso di apprendimento e metodo di lavoro](docs/percorso-swift.md)
- [Bozze per iPhone e interazioni](docs/interfaccia.md)
- [Requisiti e criteri di accettazione](docs/requisiti.md)
- [Architettura proposta](docs/architettura.md)
- [Prove manuali e misure sul dispositivo](docs/verifica.md)
