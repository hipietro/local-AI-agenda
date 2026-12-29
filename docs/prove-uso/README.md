# Quanto deve pensarci chi scrive?

Per misurare lo sforzo conta il **primo invio**. Se devo togliere “grazie” dal titolo o riscrivere “alle cinque del pomeriggio” in cifre, l’app non ha completato la richiesta come previsto. Se chiedo di eliminare una voce, la conferma sul bersaglio giusto è già il risultato corretto.

## Prova guidata

Usa un clone Git e Python 3.8 o successivo sul Mac, senza pacchetti aggiuntivi. Apri **Agenda Demo da Xcode** e controlla la scritta **Prova in memoria · Dati temporanei**. L’avvio dall’icona può accedere ai calendari reali. Esegui i comandi dalla radice del progetto.

1. Parti dai [12 test funzionali](funzioni.tsv). T01–T10 usano la demo. T11–T12 sono facoltativi e richiedono lo schema Agenda con un calendario di prova predefinito e un evento sacrificabile. Attenzione agli account sincronizzati. Salta questi casi se non hai un ambiente isolato.
2. Per le [48 frasi](frasi.tsv) attiva **Salva all’invio** solo in demo. Seleziona **IA locale** oppure **Solo regole** come indicato dal comando. Se il menu manca, hai solo le regole. Il programma sul Mac registra quello che osservi, non comanda il telefono.
3. Ripristina l’archivio indicato prima di ogni invio. Puoi riutilizzare quello precedente se è intatto. Altrimenti ferma e rilancia da Xcode, ricontrolla modalità e interruttore e ricrea a mano le sole voci indicate. L è Lezione di tipo Studio. R1 e R2 sono due riunioni. Gli identificativi servono solo per riconoscerle.
4. Copia la frase esatta. Guarda ricevuta, scheda e calendario prima di confermare qualsiasi cosa. Confronta anche tipo, durata e numero di eventi. Per una risposta senza scrittura verifica che il testo sia ancora disponibile tornando a Scrivi. Segna il risultato **prima** di correggere la frase.

```bash
python3 scripts/prove.py funzioni iphone1
python3 scripts/prove.py ia iphone1 --gruppo Parlato
python3 scripts/prove.py regole iphone1 --gruppo Parlato
```

Con **o** registri l’esito atteso, con **e** indichi se ha scritto, l’errore principale e cosa hai visto. Usa **s** per rimandare e **q** per fermarti. Il programma salva ogni risposta in `risultati-locali/`, esclusa da Git. Usa nomi fittizi, senza dettagli personali. Apri i TSV con Numbers o un editor. Per riprendere e leggere il riepilogo usa

```bash
python3 scripts/prove.py ia iphone1
python3 scripts/prove.py regole iphone1
python3 scripts/prove.py report risultati-locali/iphone1-frasi.tsv
python3 scripts/prove.py report risultati-locali/iphone1-funzioni.tsv
```

Usa lo stesso nome per le due modalità sullo stesso dispositivo, versione e configurazione. Per una nuova esecuzione cambia nome. In caso di errore di registrazione correggi il file locale o elimina la sola riga errata e ripeti il caso. Le prove saltate restano fuori dal denominatore. Il confronto diretto usa solo gli ID completati in entrambe le modalità.

### Come leggere il risultato atteso

| Esito | Cosa deve succedere al primo invio |
| --- | --- |
| crea | Una sola nuova voce, ricevuta e corrispondenza esatta di titolo, inizio, fine e tipo. |
| sposta / scheda | Proposta sullo stesso evento con i nuovi dati. Nessuna scrittura prima di Salva. |
| conferma / scegli | Conferma di eliminazione sul bersaglio indicato oppure scelta fra gli eventi elencati. |
| conflitto / assente | Segnalazione della sovrapposizione indicata oppure nessuna corrispondenza. |
| bozza / chiarire | Scheda da completare oppure, per “chiarire”, messaggio di arresto. Nessuna scrittura. |

Le correzioni esplicite G01–G02 sono obiettivi di prodotto. Fermarsi vale un errore di comprensione, ma evita di scrivere un orario inventato. Per H06 abbiamo scelto il significato di luogo fotografico. I criteri sono volutamente severi, anche per titoli con parole superflue.

## Risultati sul Mac del 29 dicembre 2026

Codice dell’app `91a6d74`, Mac arm64, Xcode 27.3, Qwen3-0.6B Q8_0, llama.cpp b8500 su CPU. [Dati riga per riga](risultati-mac.tsv). I risultati sono automatici in memoria. Interfaccia, EventKit, notifiche e tempi su iPhone richiedono prove separate.

| Gruppo | Solo regole | IA locale | Esempio |
| --- | ---: | ---: | --- |
| Base | 6/6 | 6/6 | Domani treno per Padova alle 23:35 |
| Tipo | 6/6 | 6/6 | Imposta un avviso per la call domani alle 10 |
| Parlato | 0/6 | 0/6 | Mi segni piscina domani alle 17? |
| Contesto | 6/6 | 6/6 | Elimina la lezione di dopodomani |
| Verbi | 0/6 | 3/6 | Mi rinvii la lezione a dopodomani alle 15 |
| Incertezza | 5/6 | 6/6 | Piscina domani alle 17 da decidere |
| Correzioni | 3/6 | 3/6 | Domani piscina alle 17 anzi alle 18 |
| Trappole | 5/6 | 5/6 | Domani alle 18 studio fotografico |
| **Totale** | **31/48 (64,6%)** | **35/48 (72,9%)** | **4 esiti migliorati, 0 peggiorati** |

Swift decide se consultare Qwen. La colonna Qwen contiene un trattino quando il modello non è intervenuto. Sulle 18 chiamate l’azione coincide 14 volte con quella attesa (77,8%). Si valuta la scelta fra add, move, delete e ask. Titoli, date, tipi e controlli sull’archivio dipendono da Swift. Per esempio C01 viene fermato prima dell’inferenza. I sei casi Parlato includono quattro arresti e due titoli da ripulire. La percentuale di esiti esatti misura il percorso completo.

### Priorità di miglioramento

1. **Evitare scritture impreviste.** Sui 26 casi in cui bisognava attendere, le regole scrivono due volte, l’IA una. E03 “Portami la lezione a dopodomani alle 15” crea un duplicato in entrambe. In F06 Qwen evita di salvare un piano ancora da decidere. Prima di automatizzare gli spostamenti, riprovare con sinonimi e un orario libero.
2. **Ridurre le correzioni manuali.** Su 22 creazioni richieste entrambe le modalità ne completano 13 esattamente. Sei si fermano. Tre scrivono con campi errati. C02 e C06 includono “Ah ho” o “grazie” nel titolo. H06 classifica “studio fotografico” come Studio. Contare queste tre scritture separatamente dalla duplicazione E03.
3. **Capire il parlato.** Provare cortesia, abbreviazioni, ore in lettere e durate. Per ogni modifica affiancare un controesempio, per esempio una vera domanda di disponibilità accanto a una richiesta cortese. Controllare che crescano le creazioni corrette senza nuove scritture indesiderate.

## Riproduzione

Dopo la [preparazione del modello](../../README.md#preparare-lia-locale) esegui

```bash
mkdir -p risultati-locali
./scripts/verifica-ia.sh --naturale > risultati-locali/mac.tsv &&
python3 scripts/prove.py report risultati-locali/mac.tsv
```

Per analizzare i dati pubblicati senza scaricare il modello usa `python3 scripts/prove.py report`. Per le sole regole puoi compilare come indicato nelle [prove precedenti](../prove-interprete/README.md) e passare `--naturale` al binario Swift.

Lo script esegue entrambe le modalità per ogni frase con un archivio nuovo, salvataggio immediato e orologio fissato al 23 dicembre 2026 alle 12, Europe/Rome. Confronta lo stato prima e dopo l’invio senza eseguire i tocchi successivi. Per bozze e chiarimenti valuta il tipo di risposta, il testo conservato e l’assenza di scritture. Non giudica la qualità del messaggio o tutti i campi parziali. Le percentuali sono esiti esatti divisi per prove eseguite nel gruppo. Le scritture inattese hanno come denominatore i soli casi che richiedono di attendere.

## Prima di pubblicare una percentuale

Queste 48 frasi sintetiche esplorano limiti noti. I sei esempi per gruppo sono pochi, alcuni sono varianti dello stesso impegno. Anche le [200 prove storiche](../prove-interprete/README.md) sono utilizzate per la regressione. Tieni i due campioni distinti.

Per una verifica con persone reali, prepara scenari senza mostrare la formulazione. Ad esempio, “Hai un allenamento domani alle cinque del pomeriggio”, “Devi rimandare una lezione di 45 minuti” e “Stai solo valutando se andare in piscina”. Chiedi come lo scriverebbero di getto, senza suggerire parole chiave. Usa solo dati inventati e raccogli il primo tentativo. Fissa gli esiti prima dell’esecuzione, fai controllare le ambiguità da una seconda persona e conserva un gruppo di frasi mai usate durante lo sviluppo.

Riporta numero di persone, richieste, versione, modalità, scritture impreviste e frazione riuscita senza riformulare. Tieni separati i casi in cui basta la conferma prevista da quelli che richiedono modifiche. Evita di presentare il 72,9% come probabilità generale di capire un utente.
