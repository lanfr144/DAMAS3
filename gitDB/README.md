# gitDB : Git vu comme une petite base de données

Travail de laboratoire : observer Git comme un **magasin d'objets** (identité par le contenu, objets immuables,
liens entre objets, atteignabilité, nettoyage, compression en packs).

## Contenu

| Fichier | Rôle |
|---|---|
| `docs/git_lab.md` | Énoncé du laboratoire *Git Object Store Lab* (converti du PDF du cours) |
| `docs/Git_Object_Store_Lab.md` | Mon compte rendu : commandes exécutées et sorties observées, étape 0 à 24 (converti du DOCX) |
| `demo-odb/` | Fichiers de travail de la démonstration (`hello.txt`, `conflict.txt`, `notes/`…), **sans** le dossier `.git` |

## Rejouer la démonstration

Git ne permet pas de versionner un dépôt dans un dépôt : le `.git` de `demo-odb/` n'est donc pas inclus. Pour le
recréer et suivre le laboratoire :

```bash
mkdir -p /tmp/demo-odb && cd /tmp/demo-odb
git init -b main
echo "Hello World" > hello.txt
git add hello.txt && git commit -m "First commit"
git cat-file -p HEAD          # puis suivre l'énoncé : docs/git_lab.md
```

Les identifiants d'objets (hachages) du compte rendu dépendent du contenu **et** de la date et de l'auteur des
commits : les vôtres seront différents, c'est normal. Les identifiants de blobs, eux, ne dépendent que du contenu.

## Remarques

- Le compte rendu est converti automatiquement : les sorties de commandes sont du texte simple, sans blocs de code.
- Le fichier d'origine contient l'adresse e-mail « noreply » GitHub de l'auteur, sans autre donnée personnelle.

Licence : MIT (voir [../LICENSE](../LICENSE)).
