# Schermate e interazioni

[Apri il prototipo locale](prototipo/agenda.html) · [Requisiti](requisiti.md)

## 01 · Scrivi

La prima riga ospita **‹ Calendario** e la data. Al centro c’è un campo ampio con il pulsante di invio raggiungibile con il pollice. Sotto il campo, il riepilogo della giornata apre direttamente la scheda di ciascun evento. Quando compare la tastiera ha precedenza il campo. La freccia deve restare raggiungibile.

Dopo il salvataggio il campo si svuota e compare una ricevuta con titolo, giorno e intervallo. Toccandola si apre la scheda. Se il comando è incompleto, il campo conserva il testo. Un’azione secondaria passa alla compilazione a mano senza obbligare l’utente a riscrivere il titolo.

## 02 · Calendario

La freccia è sempre visibile, anche al primo avvio. In SwiftUI proponiamo il calendario come radice della navigazione e Scrivi come schermata inizialmente aperta sopra la radice. Il gesto indietro e la freccia hanno così lo stesso effetto. Dal calendario si torna con **Scrivi** senza creare una catena di viste duplicate.

- **Barra superiore** — Oggi, ritorno a Scrivi e creazione con +.
- **Mese** — Settimane da lunedì a domenica. Le frecce cambiano mese. Un segno sotto al numero indica la presenza di eventi. Il contorno identifica oggi e il fondo pieno distingue il giorno selezionato.
- **Giorno** — Lista in ordine di inizio con orario, titolo ed eventuale luogo. Toccando la riga si modifica l’evento. Nessuna operazione essenziale richiede uno swipe.
- **Giorno vuoto** — Testo “Nessun impegno” e azione Aggiungi evento. La selezione resta visibile.

All’apertura si torna all’ultima data selezionata nella sessione, inizialmente oggi. Dopo un salvataggio la selezione segue l’evento anche quando cambia mese. Il riepilogo in Scrivi continua a riferirsi a oggi.

## 03 · Scheda evento

La stessa scheda serve per aggiungere e modificare. In alto Annulla e Salva, poi titolo, giorno, inizio, fine e luogo facoltativo. La versione nativa deve supportare una fine nel giorno successivo. La demo limita l’intervallo a una sola giornata. Il calendario di destinazione va indicato prima del salvataggio nell’app nativa.

**Elimina evento** appare solo in modifica, separato da Salva. La conferma riporta titolo, data e ora. Annullando la conferma si resta nella scheda, annullando la scheda si torna al punto di ingresso. Le modifiche non salvate non alterano la lista.

## Passaggi da verificare

| Partenza | Azione | Destinazione |
| --- | --- | --- |
| Scrivi con una frase a metà | ‹ Calendario → Scrivi | Stessa frase nel campo |
| Scrivi | Invio → ricevuta | Scheda dell’evento appena creato |
| Calendario | Giorno → + → Salva | Giorno dell’evento salvato |
| Calendario | Riga → nuova data → Salva | Nuovo giorno, nessuna copia sul precedente |
| Scheda | Elimina → Annulla | Stessa scheda con dati intatti |
| Scheda | Elimina → conferma | Schermata di provenienza aggiornata |

## Accessibilità e adattamento

Nell’app nativa i controlli principali avranno aree attive di almeno 44 × 44 pt. Con Dynamic Type grande si passa dalla griglia a un elenco di giorni se i numeri non entrano. VoiceOver deve leggere ad esempio “Lunedì 14 dicembre, selezionato, due eventi”. I pulsanti con icone hanno un nome esplicito. Un errore descrive come risolverlo vicino al campo e viene annunciato. Durata, stato e disponibilità restano comprensibili senza colore.

Verificare su schermo piccolo, con tastiera aperta, in modalità scura, con testo ingrandito e con Riduci movimento. La demo HTML illustra la disposizione e i percorsi principali. Non simula tastiera iOS, autorizzazioni, conflitti, dati esterni e memoria tra riavvii.
