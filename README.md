# Local AI Agenda

Un’agenda per iPhone che si apre con il cursore già pronto. Scrivi «domani palestra dalle 18 alle 19» oppure tocca **‹ Calendario** e aggiungi l’impegno a mano. In entrambi i casi ritrovi lo stesso evento, con gli stessi strumenti per correggerlo o eliminarlo.

**Stato del progetto** · Progettazione iniziale. Il prototipo è interattivo. L’app SwiftUI, il modello locale e l’integrazione con Calendario sono ancora da implementare.

## Prova il flusso

Apri [agenda.html](docs/prototipo/agenda.html) nel browser dopo aver clonato il repository. Su GitHub usa **Download raw file** e apri il file scaricato. Non servono server o dipendenze. Dal Mac, nella radice del progetto, puoi eseguire:

```sh
open docs/prototipo/agenda.html
```

1. Tocca il suggerimento sotto il campo e premi Invio.
2. Apri **‹ Calendario**. Seleziona l’evento appena aggiunto e cambiane l’ora.
3. Usa **+** per creare un altro evento. Riaprilo e prova sia ad annullare sia a confermare l’eliminazione.
4. Torna a **Scrivi** e verifica il riepilogo del giorno.

La demo usa esempi inventati e un interprete a regole limitate. I dati restano nella pagina fino al ricaricamento. Non legge né modifica il calendario del dispositivo.

## Documentazione di progetto

| Documento | Domanda a cui risponde |
| --- | --- |
| [Requisiti e criteri di accettazione](docs/requisiti.md) | Cosa deve poter fare l’utente nella prima versione? |
| [Schermate e interazioni](docs/interfaccia.md) | Dove portano i comandi e cosa succede nei casi limite? |
| [Architettura proposta](docs/architettura.md) | Come condividono i dati il calendario manuale e l’assistente? |
| [Piano di verifica](docs/verifica.md) | Come misureremo affidabilità e velocità su iPhone con 6 GB? |

Il primo traguardo nativo è completare un’intera operazione manuale su un calendario di prova, rileggerla dall’app Calendario di Apple e modificarla dopo aver riaperto l’app. Questo percorso servirà anche per verificare i comandi dell’assistente.
