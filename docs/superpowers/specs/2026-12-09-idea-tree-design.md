# xitnode come notebook, albero di idee e blog: design

Data: 2026-12-09. Stato: in attesa di approvazione.

## Intento

Oggi xitnode è una catena lineare: nota del giorno → daily compressa → bozza del venerdì → post. Un'idea che non diventa post entro il venerdì resta sepolta nella sua data. Non c'è modo di tornare su un'idea, vedere cosa le è stato aggiunto nel tempo, o sapere da quali note nasce un post.

Il design aggiunge il livello mancante tra notebook e blog: un albero di idee. Coincide con il processo dichiarato in `CLAUDE.md` (scomponi → semplifica → ricorri → output atomico): un nodo è un'idea, i figli sono la sua scomposizione.

## Obiettivi

- Ogni cosa scritta da Stefano finisce agganciata a un'idea, non solo a una data.
- Un'idea accumula materiale nel tempo e ha uno stato leggibile.
- Un post nasce da un'idea matura e rimanda a essa.
- "pubblica" pubblica un solo file, quello scelto.

## Non obiettivi

- Nessuna modifica visibile al sito in questa fase.
- Nessuna pagina pubblica dell'albero. Si valuta dopo qualche settimana di uso.
- Nessun cambio a newsletter, Action di deploy, worker.

## Anti-obiettivi

- Materiale grezzo o personale delle note che finisce nel repo. Il repo `ste-hue/xitnode.github.io` è pubblico.
- Un post pubblicato perché è venerdì, non perché l'idea è pronta.
- Un albero che richiede manutenzione manuale a Stefano. Lo mantiene l'agente.

## Vincoli

- L'agente NanoClaw gira in container. Vede solo ciò che è montato: oggi `notes_daily`, `drafts`, e questo repo.
- `Xitnode/drafts` nel vault è un symlink a `_drafts` di questo repo.
- La Action `publish-drafts.yml` (7:00 CET) sposta in `_posts` ogni file di `_drafts` con `date` nel front matter <= oggi. Non distingue bozze vecchie da nuove.
- L'agente non invia newsletter.

## Approcci considerati

1. **Albero in Obsidian, un file per idea (scelto).** L'agente monta già il vault. Il materiale resta privato. Obsidian mostra link e backlink senza altro lavoro.
2. **Albero nel repo come collection Jekyll.** Scartato: il repo è pubblico e i nodi contengono materiale grezzo.
3. **Solo tag sui post.** Scartato: i tag sono una lista piatta e coprono solo ciò che è già pubblicato.
4. **Notion o altro strumento.** Scartato: secondo posto da tenere allineato, e un mount o connettore in più per l'agente.

## Componenti

### 1. Notebook: `Xitnode/notes_daily/`

Invariato come posto. Cambia una regola: è solo in aggiunta. L'agente non riscrive note passate.

### 2. Albero: `Xitnode/ideas/` (nuovo)

Un file per idea: `ideas/<slug>.md`. Slug in kebab-case, senza data.

```markdown
---
parent: primitives-of-intelligence   # slug del genitore; vuoto per una radice
status: crescita                     # seme | crescita | matura | pubblicata | scartata
sources:
  - 2026-07-30-daily
  - 2026-07-30-primitives
draft:                               # nome del file in _drafts, quando esiste
post:                                # nome del file in _posts, quando esiste
updated: 2026-12-09
---

# Products are temporary

## Tesi
Una frase.

## Tensioni
- ...

## Domande aperte
- ...

## Collegate
- [[certified-beats-observed]]
```

Regole:

- Un solo genitore per nodo. Le relazioni laterali vanno in "Collegate". Motivo: un albero resta leggibile; un grafo libero no.
- `ideas/_index.md` contiene l'albero intero come lista indentata con stato. Lo rigenera l'agente a ogni modifica. Serve come vista d'insieme e come input del venerdì.
- Un nodo non viene mai cancellato. `scartata` è uno stato. Lo imposta solo Stefano.
- Criterio di `matura` (proposta, da tarare con l'uso): tesi scritta in una frase, almeno una tensione esplicita, almeno due fonti in date diverse.

### 3. Blog: `_drafts/` → `_posts/`

Il front matter del post guadagna un campo: `idea: <slug>`. Il nodo riceve `post:` e passa a `pubblicata`. I figli del nodo restano aperti e possono generare altri post.

## Flussi

### Sera, lun-gio 21:00

1. Legge la nota del giorno.
2. La aggancia a un nodo esistente oppure crea un nodo `seme`. Aggiorna `sources` e `updated`.
3. Manda 2 domande sul nodo toccato. Priorità: punti in cui la nota di oggi contraddice o estende ciò che il nodo già dice.
4. Dopo la risposta scrive la daily compressa (come oggi) e aggiorna il nodo.

Se non c'è nota del giorno: una domanda su un nodo `crescita` non toccato da più tempo. Motivo: è l'unico meccanismo che riporta su idee vecchie.

### Venerdì 18:00

1. Manda un riepilogo: nodi toccati in settimana, nodi nuovi, nodi `matura`.
2. Propone un nodo maturo come post, con una riga di motivazione.
3. Se Stefano accetta: 2-3 domande, poi scrive la bozza in `_drafts/` a partire dal nodo e dal suo ramo.
4. Se nessun nodo è maturo: nessuna bozza. Lo dice.

### "pubblica"

1. L'agente imposta `date` della bozza scelta a oggi e rinomina il file di conseguenza.
2. Esegue `sync-drafts` passando il nome del file.
3. La Action delle 7:00 lo sposta in `_posts` il mattino dopo.

## Modifiche

### In questo repo

`sync-drafts.sh`:

- accetta un nome file come argomento; senza argomento esce con errore;
- fa `git pull --rebase origin main` prima del commit;
- fa `git add` del solo file indicato;
- elimina il ciclo di copia Obsidian → `_drafts`. Dato che `drafts` è un symlink a `_drafts`, il `cp` copia un file su se stesso: su macOS esce con codice 1 e, con `set -e`, ferma lo script alla prima bozza. Verificato in locale con il path di default; non verificato se NanoClaw imposta `OBSIDIAN_ROOT` su un altro path.

### Lato NanoClaw (li esegue la sessione nanoclaw)

- mount in lettura-scrittura di `Xitnode/ideas/`;
- riscrittura dei prompt delle due task secondo i flussi sopra;
- aggiornamento di `groups/xitnode/CLAUDE.md`: formato del nodo, regole dell'albero, nuovo uso di `sync-drafts`.

## Avvio

1. Creare `ideas/` e i primi nodi da ciò che esiste: le note tematiche in `notes_daily` (`primitives`, `simple-statements`, `kernel-discovery`, `abstract-concepts`, `backlog-materiale-non-usato`) e i 5 draft fermi.
2. Per ognuno dei 5 draft Stefano decide: pubblicare con data nuova, far crescere, scartare. Finché non decide restano non tracciati; con il nuovo `sync-drafts` non possono più partire per errore.
3. La parentela iniziale tra i nodi la propone l'agente e la corregge Stefano una volta sola.
4. Allineare main locale a origin (2 commit indietro) prima del primo "pubblica".

## Modi di rottura

| Rottura | Effetto | Contenimento |
|---|---|---|
| L'agente aggancia la nota al nodo sbagliato | L'idea si sporca | Il messaggio serale nomina il nodo; Stefano corregge in chat |
| Proliferazione di nodi `seme` | Albero illeggibile | Il riepilogo del venerdì elenca i semi mai ritoccati da 30 giorni e chiede se scartarli |
| Nessun nodo matura | Nessun post per settimane | Accettato. Il riepilogo del venerdì dice quale nodo è più vicino e cosa gli manca |
| Push rifiutato | La bozza resta locale | Lo script esce con errore; l'agente lo riporta in chat |
| Bozza con data passata lasciata in `_drafts` e tracciata | Pubblicata alle 7:00 | `sync-drafts` aggiunge un solo file; la data la imposta "pubblica" |

## Verificato (2026-12-09)

- Il vault è `~/dev/Projects/obsidian/Obsidian Vault/Xitnode`: è quello montato nel container e quello che Obsidian apre. `~/dev/Projects/obsidian-vault` era un secondo clone fermo dello stesso repo: spostato nel Cestino il 2026-12-09.
- NanoClaw non imposta `OBSIDIAN_ROOT` e chiama `sync-drafts.sh` senza argomenti. Lo script oggi fallisce in produzione sul `cp`. Cambiare la firma richiede di aggiornare `src/ipc.ts` e il wrapper nel container.

- In NanoClaw il comando `sync_drafts` è accettato solo dal gruppo main (`src/ipc.ts`, commit 29d1c74 del 2026-10-09). Il gruppo xitnode non è main: oggi "pubblica" da quel gruppo non arriva allo script e il wrapper va in timeout dopo 60 secondi. Il flusso "pubblica" di questa spec richiede di autorizzare il gruppo xitnode. È l'allentamento di una restrizione messa apposta: lo decide Stefano. Proposta di nanoclaw: solo il gruppo xitnode, con validazione lato host (basename, estensione `.md`).

## Lasciato a chi costruisce

- Testo esatto dei prompt delle task.
- Formato del riepilogo del venerdì su WhatsApp.
- Taratura del criterio di `matura` dopo le prime settimane.
