# Local AI Agenda

Agenda nativa per iPhone. All’apertura si può scrivere un impegno. Con un tocco su **‹ Calendario** si passa alla gestione manuale degli stessi eventi. L’obiettivo è poter usare l’agenda anche senza rete e con il modello disattivato.

## PoC · Cosa vogliamo dimostrare

La prima prova riguarda il flusso su iPhone in verticale, in bianco e nero. Le [tre bozze di schermata](docs/interfaccia.md) sono disegni statici per discutere gli spazi e i tocchi necessari. L’implementazione Swift e SwiftUI deve ancora iniziare.

1. **Navigazione.** Scrivere una frase, aprire il calendario con la freccia e tornare senza perdere la bozza.
2. **Agenda manuale.** Scegliere una data, aggiungere un impegno, modificarlo ed eliminarlo. Per iniziare bastano eventi di prova in memoria.
3. **Integrazione.** Ripetere le operazioni su un calendario di test con EventKit, inclusa la riapertura dell’app.
4. **AI locale.** Misurare se un comando in italiano sul telefono produce lo stesso risultato della scheda manuale, con tempi e consumi accettabili.

Per l’MVP valuteremo le funzioni da consolidare e la veste grafica dopo le prove. La priorità attuale è imparare a costruire e verificare ogni passaggio.

## Documentazione

- [Percorso di apprendimento e metodo di lavoro](docs/percorso-swift.md)
- [Bozze per iPhone e interazioni](docs/interfaccia.md)
- [Requisiti e criteri di accettazione](docs/requisiti.md)
- [Architettura proposta](docs/architettura.md)
- [Prove manuali e misure sul dispositivo](docs/verifica.md)
