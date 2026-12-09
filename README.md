# xitnode

Blog personale di **ste-hue** pubblicato con [GitHub Pages](https://pages.github.com/)

🌐 **Live**: [ste-hue.github.io/xitnode](https://ste-hue.github.io/xitnode)

## Setup

Questo blog usa Jekyll con il tema `minima`. La struttura è intenzionalmente minimale:

```
xitnode/
├── _config.yml          # Configurazione Jekyll
├── index.md            # Homepage
├── _posts/             # Post del blog
│   ├── 2024-01-15-primo-post.md
│   └── 2024-01-20-tools-minimal.md
├── assets/             # Immagini, CSS, JS
└── README.md           # Questo file
```

## Deploy

### Prima volta

```bash
git init
git remote add origin https://github.com/ste-hue/xitnode.github.io
git add .
git commit -m "Primo deploy"
git push -u origin main
```

### Aggiornamenti

```bash
git add .
git commit -m "Nuovo post: titolo"
git push
```

## Scrivere un post

1. Crea un file in `_posts/` con formato: `YYYY-MM-DD-titolo-del-post.md`
2. Aggiungi il front matter:

```yaml
---
layout: post
title: "Titolo del Post"
date: YYYY-MM-DD
categories: [categoria1, categoria2]
tags: [tag1, tag2]
---
```

3. Scrivi il contenuto in Markdown
4. Commit e push

## Pubblicare un draft

```bash
./sync-drafts.sh 2026-12-09-titolo.md
```

Il nome è un file dentro `_drafts/`, senza path: solo lettere, cifre, punto, trattino e underscore. Lo script fa commit di quel solo file, `git pull --rebase` e push. La Action `publish-drafts.yml` sposta in `_posts/` i draft con `date` <= oggi, ogni giorno alle 7:00.

Un file per volta, di proposito: gli altri draft presenti in `_drafts/` restano fuori dal push e non possono essere pubblicati per errore.

| Exit | Significato |
|---|---|
| 0 | Il file è su `origin/main` |
| 1 | Non pubblicato. Il motivo è su stderr: file inesistente, checkout non su `main` o bloccato, draft già spostato in `_posts/`, altri commit locali in attesa, pull o push falliti |
| 2 | Argomento mancante o non valido |

Test: `bash tests/sync-drafts.test.sh`

## Test locale

```bash
# Installa Jekyll (una volta)
gem install jekyll bundler

# Serve il sito localmente
jekyll serve

# Apri http://localhost:4000
```

## Filosofia

**Minimale**. **Diretto**. **Funzionale**.

Niente fronzoli, solo contenuto che vale la pena condividere.

---

*Costruito con ❤️ e Jekyll*