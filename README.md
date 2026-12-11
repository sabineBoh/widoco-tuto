# Documenter vos ontologies avec WIDOCO et Docker

Tutoriel pratique pour générer automatiquement la documentation HTML d'une ontologie OWL/RDF avec [WIDOCO](https://dgarijo.github.io/Widoco/) (*WIzard for DOCumenting Ontologies*), sans rien installer d'autre que Docker.

---

## 1. Objectifs du tutoriel

À la fin de ce tutoriel, vous saurez :

1. Lancer WIDOCO dans un conteneur Docker, sans installer Java ni télécharger le jar ;
2. Transformer une ontologie locale (`.owl`, `.ttl`, …) en documentation HTML complète ;
3. Fournir les métadonnées de l'ontologie (auteurs, licence, versions, abstract…) selon deux modes complémentaires ;
4. Utiliser les options avancées : visualisation WebVOWL, évaluation OOPS, documentation multilingue, fichier unique.

**Public visé** : étudiants ayant déjà créé ou manipulé une ontologie (Protégé par exemple), mais sans prérequis en Docker.

---

## 2. Prérequis

| Logiciel | Rôle | Lien |
|---|---|---|
| Docker Desktop | Exécute le conteneur WIDOCO | https://www.docker.com/products/docker-desktop/ |
| Git (recommandé) | Récupérer le projet | https://git-scm.com/ |

> 💡 Sous Windows, Docker Desktop utilise WSL2 : acceptez son installation lors du premier lancement. Vérifiez que Docker fonctionne avec :
>
> ```powershell
> docker --version
> ```

---

## 3. Qu'est-ce que WIDOCO ?

WIDOCO lit une ontologie et génère un site de documentation HTML comprenant :

- une **page d'accueil** avec les métadonnées (titre, auteurs, licence, versions, abstract) ;
- une **vue d'ensemble** (overview) de l'ontologie ;
- une **section « Cross-reference »** décrivant automatiquement chaque classe et chaque propriété ;
- les **sérialisations** de l'ontologie (RDF/XML, Turtle, JSON-LD, N-Triples) ;
- éventuellement, une **visualisation interactive** (WebVOWL), une **évaluation** des bonnes pratiques (service OOPS) et un **changelog** automatique entre deux versions publiées en ligne.

Vous connaissez peut-être l'interface graphique de WIDOCO (le fichier `.jar` à double-cliquer). Ici, nous utilisons **la même version, en ligne de commande, dans un conteneur** : c'est reproductible, ça s'installe en une commande, et ça marche identiquement sur Windows, macOS et Linux.

---

## 4. Récupérer le projet

```powershell
git clone https://github.com/<votre-organisation>/widoco-tuto.git
cd widoco-tuto
```

Structure du projet :

```
widoco-tuto/
├── README.md                 ← ce tutoriel
├── docker-compose.yml        ← la configuration du conteneur
├── Dockerfile                ← (optionnel) surcouche de l'image officielle
├── .env.example              ← modèle de variable d'environnement
├── config/
│   └── metadata.properties   ← métadonnées (mode « config » uniquement)
├── Ontologies/
│   └── exemple.ttl           ← petite ontologie d'exercice fournie
└── out/                      ← la documentation générée arrive ici (vide au départ)
```

**Le principe est simple :**

```
C:\...\widoco-tuto\Ontologies\   ──montage──▶  /usr/local/widoco/ontologies  (ENTRÉE)
C:\...\widoco-tuto\out\          ──montage──▶  /usr/local/widoco/out          (SORTIE)
C:\...\widoco-tuto\config\       ──montage──▶  /usr/local/widoco/config       (MÉTADONNÉES)
```

Tout ce que WIDOCO écrit dans `out` (dans le conteneur) apparaît immédiatement dans votre dossier `out` local, et inversement pour les entrées. Aucune copie manuelle.

> ⚠️ **Utilisez `git clone`, pas le copier-coller.** Récupérer les fichiers par copier-coller depuis la vue web de GitHub (ou pire, depuis Word) peut tronquer ou réencoder les fichiers (UTF-16, guillemets « intelligents », BOM…) et provoquer des échecs mystérieux — c'est LE piège classique de ce tutoriel (voir dépannage). Git préserve les octets exacts.

> 💡 Si le projet est synchronisé par OneDrive, une modification « enregistrée » peut mettre quelques secondes à être réellement écrite sur disque. Si le compose semble ignorer vos modifications, fermez l'éditeur, patientez, puis vérifiez avec `docker compose config` (voir section 10).

---

## 5. Premier lancement

Depuis le dossier du projet :

```powershell
docker compose run --rm widoco
```

Que se passe-t-il ?

1. Docker télécharge l'image `ghcr.io/dgarijo/widoco:v1.4.26` (première fois seulement, ~quelques centaines de Mo) ;
2. WIDOCO s'exécute sur l'ontologie `Ontologies/exemple.ttl` ;
3. La documentation est écrite dans `out/` ;
4. Le conteneur s'arrête et s'efface (`--rm`) : WIDOCO est un outil ponctuel, pas un service qui tourne en fond.

Ouvrez ensuite `out/index-fr.html` dans un navigateur : vous avez la documentation de l'ontologie d'exemple. 🎉

**Trace de succès — 4 lignes à retrouver dans la console :**

```
Generating documentation for ontologies/exemple.ttl in lang fr
Load properties from the ontology in lang fr      ← preuve que l'extraction des métadonnées est active
- ontology IRI: https://exemple.org/ontologies/famille  ← l'IRI de l'ontologie a bien été identifié
Doc successfully generated for lang fr             ← puis la même ligne « for lang en »
```

Si l'une de ces lignes manque, rendez-vous directement à la section 10 (dépannage).

> ⚠️ **Piège classique** : ne lancez pas `docker compose up`. Cette commande sert aux services qui tournent en continu (serveurs web, bases de données). WIDOCO s'exécute une fois puis se termine : on utilise `docker compose run`.

---

## 6. Comprendre le `docker-compose.yml`

```yaml
services:
  widoco:
    image: ghcr.io/dgarijo/widoco:v1.4.26     # image officielle, version figée
    volumes:                                   # montages disque local <-> conteneur
      - ./Ontologies:/usr/local/widoco/ontologies   # entrée : vos ontologies
      - ./out:/usr/local/widoco/out                 # sortie : la documentation
      - ./config:/usr/local/widoco/config           # métadonnées (mode config)
    command: >                                 # options passées à WIDOCO
      -ontFile ontologies/${ONTO_FILE:-exemple.ttl}
      -outFolder out
      -getOntologyMetadata
      -lang fr-en
      -rewriteAll
```

Ligne par ligne :

- **`image:`** : version **figée** de WIDOCO (`v1.4.26`). Tout le monde a exactement le même outil — c'est l'intérêt du conteneur.
- **`volumes:`** : les trois montages décrits plus haut. Les chemins **conteneur** sont relatifs au répertoire de travail interne de l'image (`/usr/local/widoco`), d'où des valeurs courtes comme `out`.
- **`command:`** : les options de WIDOCO (les mêmes que celles du jar en ligne de commande).

En particulier :

| Option | Effet |
|---|---|
| `-ontFile ontologies/…` | L'ontologie à documenter (fichier local) |
| `-outFolder out` | Dossier de sortie (→ votre dossier `out` local) |
| `-getOntologyMetadata` | Extraire les métadonnées présentes dans l'ontologie elle-même (**mode extraction**) |
| `-lang fr-en` | Générer la documentation en français **et** en anglais |
| `-rewriteAll` | Écraser les générations précédentes |

> ⚠️ **RÈGLE D'OR n°1 — pas de caractères spéciaux dans les options.**
> L'image Docker de WIDOCO repasse la commande à un shell interne (`sh -c`). Cela signifie que les caractères `;` `|` `>` `<` **coupent ou détournent la commande** au lieu d'être passés à WIDOCO.
>
> Conséquences pratiques :
> - langues multiples : séparées par des **tirets** (`-lang fr-en`), **jamais** par des `;` (les `;` sont en outre interprétés par PowerShell sur votre poste, même hors Docker) ;
> - valeurs contenant espaces ou accents : à éviter dans la ligne de commande (mettez-les dans `config/metadata.properties`).

> ⚠️ **RÈGLE D'OR n°2 — `-getOntologyMetadata` et `-confFile` sont incompatibles.**
> La documentation officielle de WIDOCO précise que `-confFile` est incompatible avec `-getOntologyMetadata`. On choisit donc **un** des deux modes :
> - **mode extraction** (par défaut dans ce projet) : `-getOntologyMetadata`, sans `-confFile` — les métadonnées viennent de l'ontologie elle-même ;
> - **mode config** : `-confFile config/metadata.properties`, **sans** `-getOntologyMetadata` — les métadonnées viennent du fichier properties (utile si plusieurs ontologies partagent les mêmes métadonnées, ou si l'ontologie n'est pas annotée).
>
> Combiner les deux rend la configuration instable : le `-confFile` court-circuite l'extraction, l'IRI d'ontologie peut ressortir `null` et la génération échoue. **Symptôme caractéristique à connaître** : en mode extraction, la ligne `Load properties from the ontology in lang xx` doit apparaître dans la trace. Si elle est absente, votre configuration n'a pas été appliquée.

### Changer d'ontologie sans éditer le fichier

La syntaxe `${ONTO_FILE:-exemple.ttl}` signifie : « prendre la variable d'environnement `ONTO_FILE`, sinon `exemple.ttl` ». Copiez d'abord `.env.example` en `.env` :

```powershell
copy .env.example .env
notepad .env
```

```
ONTO_FILE=monOntologie.ttl
```

Relancez `docker compose run --rm widoco` : c'est `Ontologies/monOntologie.ttl` qui est documentée.

### Surcharger toutes les options à la volée

Pour une exécution ponctuelle avec d'autres options (remplace entièrement la `command` du compose) :

```powershell
docker compose run --rm widoco -ontFile ontologies/exemple.ttl -outFolder out -webVowl -rewriteAll
```

---

## 7. Fournir les métadonnées : deux modes

La qualité d'une documentation dépend surtout de ses métadonnées (titre, auteurs, licence, versions, abstract…). WIDOCO les obtient de deux manières — **mais jamais les deux en même temps** (voir règle d'or n°2).

### Mode extraction — les annotations de l'ontologie elle-même (recommandé)

WIDOCO reconnaît une quarantaine de propriétés standard annotées dans l'en-tête `owl:Ontology` : `dcterms:title`, `dcterms:abstract`, `dc:creator`, `dcterms:license`, `owl:versionInfo`, `owl:priorVersion`, `vann:preferredNamespacePrefix`, etc. Le flag `-getOntologyMetadata` (déjà dans notre compose) les extrait automatiquement.

👉 **C'est la meilleure pratique** : les métadonnées vivent avec l'ontologie. Voyez l'en-tête de `Ontologies/exemple.ttl` pour un modèle.

**Important** : l'ontologie doit comporter un en-tête `<IRI-de-l'ontologie> rdf:type owl:Ontology` valide. Sans lui, WIDOCO ne sait pas identifier l'ontologie et la génération échoue (voir dépannage).

**Note sur `owl:priorVersion`** : WIDOCO fait de la documentation *liée* — si vous déclarez une version précédente, il tentera de la **télécharger en ligne** pour générer automatiquement un changelog (comparaison des deux versions). L'URL doit donc être réellement accessible sur le web ; sinon WIDOCO affiche `Failed to download vocabulary …` et poursuit sans changelog (la documentation est quand même générée). Pour un exercice local, le plus simple est de ne pas déclarer `owl:priorVersion`.

### Mode config — un fichier `metadata.properties`

Pour les ontologies non annotées, ou pour partager des métadonnées entre plusieurs ontologies, passez en **mode config** : dans `docker-compose.yml`, remplacez `-getOntologyMetadata` par `-confFile config/metadata.properties` (la ligne alternative est déjà présente, commentée, dans le compose). Puis éditez `config/metadata.properties` :

```properties
ontologyIRI=https://exemple.org/ontologies/famille
ontologyTitle=L'ontologie des familles
abstract=Une ontologie de demonstration sur les familles et les relations de parente.
authors=Alice Dupont;Bob Martin
authorsURI=https://exemple.org/alice;https://exemple.org/bob
authorsInstitution=Universite de Lyon;INSA Lyon
license=https://creativecommons.org/licenses/by/4.0/
thisVersion=https://exemple.org/ontologies/famille/1.0.0
previousVersion=https://exemple.org/ontologies/famille/0.9.0
```

Règles :

- format `clé=valeur` ; valeurs multiples séparées par `;` (dans le fichier properties, contrairement à la ligne de commande, les `;` sont sans danger) ;
- le fichier est monté dans le conteneur via le dossier `config/` — **son nom doit correspondre exactement** à ce qui est passé à `-confFile`, sinon WIDOCO affiche un avertissement `Error while reading configuration properties` et continue sans ces métadonnées ;
- gardez la clé `ontologyIRI` renseignée : elle garantit que WIDOCO connaît toujours l'identité de l'ontologie, même si l'ontologie n'est pas annotée ;
- la liste complète des clés est dans le [guide des métadonnées](https://github.com/dgarijo/Widoco/blob/master/doc/metadataGuide/guide.md).

### Générer un gabarit avec `-saveConfig`

Très pratique pour passer du mode extraction au mode config : demandez à WIDOCO d'écrire lui-même un fichier de configuration pré-rempli depuis votre ontologie, puis complétez-le :

```powershell
docker compose run --rm widoco -ontFile ontologies/exemple.ttl -outFolder out -getOntologyMetadata -saveConfig config/gabarit.properties
```

Ouvrez `config/gabarit.properties`, complétez les champs manquants, renommez-le en `metadata.properties`, puis basculez le compose en mode config et relancez.

---

## 8. Exercice guidé (~20 min)

**Objectif** : documenter entièrement votre propre ontologie.

1. **Copiez** votre fichier d'ontologie (`.owl`, `.ttl`, `.rdf`…) dans `Ontologies/`.
2. **Déclarez-la** : copiez `.env.example` en `.env` et mettez `ONTO_FILE=votreFichier.ttl`.
3. **Première passe** : `docker compose run --rm widoco` — regardez `out/index-fr.html`. Quels champs de métadonnées sont vides ?
4. **Annotez l'ontologie** : ouvrez-la dans Protégé et ajoutez au minimum `dcterms:title`, `dcterms:abstract`, `dc:creator`, `dcterms:license` sur l'entité `owl:Ontology`.
5. **Gabarit** : générez un `config/gabarit.properties` avec `-saveConfig` (section 7) et complétez les champs manquants (institutions, versions…).
6. **Seconde passe** : relancez et vérifiez que toutes les métadonnées apparaissent.
7. **Bonus** : ajoutez `-webVowl` et `-oops` (voir section 9) et comparez le résultat.

**Question de réflexion** : pourquoi vaut-il mieux annoter les métadonnées dans l'ontologie (mode extraction) que dans le `metadata.properties` (mode config) ? (Indice : que se passe-t-il si quelqu'un récupère votre `.owl` sans votre dossier `config/` ?)

---

## 9. Options avancées

À ajouter dans `command:` du compose, ou dans une commande `docker compose run --rm widoco …` ponctuelle.

| Option | Effet |
|---|---|
| `-uniteSections` | **Tout en un seul fichier HTML** : toutes les sections dans un unique `index-xx.html` autonome — idéal pour partager/imprimer la doc. Par défaut, WIDOCO génère au contraire une collection de fichiers (sections séparées) reliés par `index-xx.html` |
| `-webVowl` | Visualisation interactive de l'ontologie (WebVOWL) |
| `-oops` | Évaluation de l'ontologie par le service en ligne OOPS (bonnes pratiques) — nécessite Internet |
| `-includeImportedOntologies` | Documente aussi les termes des ontologies importées |
| `-displayDirectImportsOnly` | Limite l'affichage aux imports directs |
| `-htaccess` | Génère un `.htaccess` pour servir la doc et l'ontologie avec négociation de contenu (Apache) |
| `-crossRef` | Mise à jour incrémentale : régénère uniquement overview et cross-reference en préservant vos sections éditées (après une première génération) |
| `-useCustomStyle` | Style CSS alternatif |
| `-lang fr-en` | Documentation multilingue, **séparée par des tirets** (les autres langues sont générées à la suite) |
| `-excludeIntroduction` | Ne pas générer la section d'introduction |
| `-analytics CODE` | Insère un code Google Analytics (ex. `UA-1234-X`) |

### Fichier unique ou fichiers séparés ?

- **Fichiers séparés (défaut)** : c'est le format adapté au workflow itératif d'un vrai projet —
  1. première génération complète avec `-rewriteAll` ;
  2. édition manuelle des fichiers HTML du dossier `sections/` (introduction, description…) ;
  3. regénérations suivantes avec `-crossRef` pour ne pas écraser vos edits.
- **Fichier unique (`-uniteSections`)** : pratique pour consulter, archiver ou envoyer la doc d'un coup (un seul `index-fr.html`). Attention : à partir du moment où vous éditez manuellement des sections, préférez le mode séparé.

---

## 10. Dépannage

**Méthode universelle** : quand quelque chose échoue, réduisez la commande au minimum (`-ontFile … -outFolder out -rewriteAll`), puis réajoutez les options une à une pour isoler la fautive. En cas de doute sur votre installation, testez d'abord avec une ontologie de référence du [dépôt officiel WIDOCO](https://github.com/dgarijo/Widoco/tree/master/test) (ex. `bne.ttl`) : si elle passe, le problème vient de votre ontologie, pas de Docker.

**Vérifier ce que Docker lit vraiment** (indispensable quand une modification du compose « ne prend pas » — éditeur non sauvegardé, OneDrive non synchronisé…) :

```powershell
docker compose config
```

affiche la configuration résolue, notamment la liste exacte des options de `command:`.

| Symptôme | Cause probable | Solution |
|---|---|---|
| `path not found` / montage invalide | Antislashs `\` ou accents dans les chemins locaux | Ce projet utilise des chemins relatifs (`./Ontologies`) : restez dans le dossier du projet |
| `out/` reste vide | `command` surchargée sans `-outFolder out` | Vérifiez la commande passée |
| `File not found` sur `-ontFile` | Nom de fichier erroné dans `.env` | Le nom doit correspondre exactement (`ONTO_FILE=pizza.owl`, fichier présent dans `Ontologies/`) |
| `Error while reading configuration properties … /usr/local/widoco/config/config.properties` (WARN) | WIDOCO teste son fichier de config par défaut : **sans gravité** tant que vous êtes en mode extraction (sans `-confFile`) | Ignorable en mode extraction ; disparaît en mode config avec un fichier correctement nommé |
| `NullPointerException: value` + `- ontology IRI: null` dans la trace | Aucun mode métadonnées actif (ex. `-confFile` + `-getOntologyMetadata` combinés alors qu'ils sont **incompatibles**, ou fichier config introuvable) ou ontologie sans en-tête `owl:Ontology` identifiable (fichier tronqué/encodage cassé) | 1) vérifiez `docker compose config` : un seul mode métadonnées (`-getOntologyMetadata` **ou** `-confFile`, jamais les deux) ; 2) vérifiez la présence de `Load properties from the ontology in lang xx` dans la trace (elle DOIT être là en mode extraction) ; 3) vérifiez l'en-tête `<IRI> rdf:type owl:Ontology` de l'ontologie ; 4) testez avec une ontologie de référence (`bne.ttl`) |
| Ligne `Load properties from the ontology` absente de la trace | L'extraction des métadonnées n'est pas active : votre commande n'est pas celle que vous croyez (édition non sauvegardée, OneDrive, ancien fichier) | `docker compose config` pour voir la commande réelle, corrigez, relancez |
| `Failed to download vocabulary … HTTP 4xx … Could not generate changelog` (ERROR) | `owl:priorVersion` (ou version précédente du config) pointe vers une URL **fictive ou non publiée** : WIDOCO essaie de télécharger l'ancienne version en ligne pour générer le changelog | Sans impact sur le reste de la documentation (elle est générée quand même). Pour un exercice local : retirez `owl:priorVersion` de l'ontologie (WIDOCO affichera juste `No previous version provided`). En vrai projet : publiez réellement l'ancienne version à cette URL |
| `docker: 'en' is not recognized`… / `en: not found` dans la console | Le shell du conteneur a exécuté `en` comme une commande après un `;` | Langues multiples avec des tirets (`-lang fr-en`), aucun `;` `|` `>` dans les options |
| Ontologie chargée mais IRI `null` malgré un fichier complet | Encodage du fichier cassé par copier-coller (UTF-16, BOM, guillemets « intelligents ») | Récupérez le projet via `git clone`, jamais par copier-coller ; recréez le fichier en UTF-8 depuis la source ; diagnostic : `docker compose run --rm --entrypoint sh widoco -c "od -c ontologies/exemple.ttl \| head -2"` (des `\0` entre les lettres = UTF-16) ; testez aussi dans Protégé |
| Le compose ignore vos modifications | Éditeur non sauvegardé, ou latence de synchro OneDrive | Sauvez, patientez, contrôlez avec `docker compose config` |
| Métadonnées absentes de la doc | Ontologie non annotée (mode extraction) ou fichier config non chargé (mode config) | Section 7 |
| Erreur `-oops` | Pas d'accès Internet, ou service OOPS indisponible | Relancez plus tard ; l'option est facultative |
| Permissions refusées (Linux/WSL) | Dossiers montés non accessibles à l'utilisateur `widoco` du conteneur | `chmod -R a+rwX out config Ontologies` |
| Le jar serait « masqué » | Montage d'un volume **sur** `/usr/local/widoco` directement | Ne montez que des sous-dossiers (`/usr/local/widoco/out`, etc.), comme le fait ce projet |

### Commande utile : voir ce que « voit » le conteneur

```powershell
docker compose run --rm --entrypoint sh widoco -c "ls -la ontologies config"
```

---

## 11. Aller plus loin

- Site officiel et tutoriel GUI : https://dgarijo.github.io/Widoco/
- Dépôt GitHub (dont dossier `test/` avec ontologies de référence) : https://github.com/dgarijo/Widoco
- Guide complet des métadonnées : https://github.com/dgarijo/Widoco/blob/master/doc/metadataGuide/guide.md
- Registry d'images : https://github.com/dgarijo/Widoco/pkgs/container/widoco

> ℹ️ Note sur le `Dockerfile` fourni : ce projet utilise directement l'image officielle `ghcr.io/dgarijo/widoco:v1.4.26` ; le `Dockerfile` n'est utile que si vous souhaitez construire WIDOCO depuis les sources ou fixer des options globales (mémoire JVM, par exemple). Dans ce cas, décommentez `build: .` dans le `docker-compose.yml` et lancez `docker compose build`.

---

*Tutoriel préparé pour un cours d'ontologies — licence CC BY 4.0.*
