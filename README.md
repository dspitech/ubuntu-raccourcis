# raccourci

**Transformez une machine virtuelle Ubuntu Server en environnement pilotable par raccourcis de 2 à 5 lettres.**

`raccourci` (dépôt `ubuntu-raccourcis`) remplace les longues commandes d'administration par des raccourcis courts et
intuitifs : `up` pour tout mettre à jour, `in nginx` pour installer, `ports` pour voir ce qui écoute, `dps` pour les
conteneurs, `gs` pour git status. Il ajoute un CLI intelligent, une recherche interactive, une bannière de connexion
dynamique, la complétion TAB et une désinstallation propre.

[![CI](https://github.com/dspitech/ubuntu-raccourcis/actions/workflows/ci.yml/badge.svg)](https://github.com/dspitech/ubuntu-raccourcis/actions)
[![Licence MIT](https://img.shields.io/badge/licence-MIT-blue.svg)](LICENSE)

---

## Sommaire

1. [Aperçu](#aperçu)
2. [Fonctionnalités](#fonctionnalités)
3. [Prérequis et compatibilité](#prérequis-et-compatibilité)
4. [Référence des raccourcis](#référence-des-raccourcis)
5. [Installation](#installation)
6. [Premiers pas](#premiers-pas)
7. [Le CLI raccourci](#le-cli-raccourci)
8. [Recherche interactive](#recherche-interactive)
9. [Raccourcis personnalisés](#raccourcis-personnalisés)
10. [Mise à jour](#mise-à-jour)
11. [Désinstallation](#désinstallation)
12. [Conflits avec des commandes existantes](#conflits-avec-des-commandes-existantes)

## Aperçu

À chaque connexion SSH, la bannière affiche l'état de la machine et rappelle les raccourcis essentiels :

```
==============================================================================
  raccourci  vm-prod  Ubuntu 24.04.5 LTS
==============================================================================
  Noyau       6.8.0-45-generic           Uptime    3 days, 2 hours
  CPU         [###.................]  17%   Charge    0.21 0.18 0.10
  RAM         [######..............]  31%   1.2G / 3.8G
  Disque /    [########............]  40%   6.6G / 16G
  IP          192.168.1.20
  Services    [OK] ssh  [OK] ufw  [OK] nginx  [KO] docker
  Sessions ouvertes : 1
------------------------------------------------------------------------------
  Raccourcis essentiels
    up       Mise à jour complète (update, full-upgrade, autoremove, autoclean)
    sys      Tableau de bord complet (OS, noyau, uptime, CPU, RAM, disque, température)
    ports    Ports ouverts et processus associés (ss -tulpn)
    dps      Conteneurs en cours d'exécution
    err      Erreurs système récentes du démarrage courant (journalctl -p 3 -xb)

  Tapez raccourci pour tout voir, r pour la recherche interactive.
==============================================================================
```

Ensuite, au quotidien :

```bash
up                      # update + full-upgrade + autoremove + autoclean
in nginx certbot        # installe des paquets
allow 443               # ouvre le port 443 dans UFW
ngxtest                 # teste la configuration Nginx puis recharge
logs nginx              # journal du service en direct
dsh monconteneur        # shell dans un conteneur
gc "correction du bug"  # git commit
bkp /var/www            # sauvegarde horodatée et vérifiée
```

## Fonctionnalités

- **Plus de 160 raccourcis** en 12 modules : apt, système et services, fichiers et archives, réseau et SSH, Docker, Git, Nginx et certificats, utilisateurs, disques, sauvegardes, journaux, outils.
- **Zéro duplication** : chaque raccourci est annoté (`@desc`, `@cat`, `@usage`) et `raccourci list`, `search`, `ui`, la bannière et cette documentation lisent directement les annotations.
- **CLI maître** `raccourci` coloré : liste, recherche, sélecteur interactif, ajout et suppression de raccourcis, diagnostic, mise à jour, désinstallation.
- **Recherche interactive** `r` avec fzf, ou menu Bash natif en repli.
- **Bannière dynamique** à la connexion SSH (CPU, RAM, disque, IP, services, raccourcis essentiels).
- **Multi-shell et multi-utilisateurs** : bash et zsh, root, utilisateurs existants et futurs.
- **Complétion TAB** pour bash et zsh, y compris les services systemd, conteneurs Docker et utilisateurs.
- **Sûr par conception** : confirmations avant les actions destructrices, refus de modifier `/`, pare-feu activé sans verrouiller SSH, sommes SHA-256 vérifiées à la mise à jour.
- **Paquet Debian propre** : `apt install`, `apt remove`, `apt purge`, fichiers de configuration suivis par dpkg.
- **Dépôt APT** hébergeable gratuitement sur GitHub Pages, CI/CD fournie.
- **Désinstallation intégrée** : `raccourci uninstall`, avec options de purge.

## Prérequis et compatibilité

| Élément | Détail |
|---|---|
| Système | Ubuntu 20.04, 22.04, 24.04 et supérieur. Debian 11 et supérieur fonctionne aussi (sans bannière, car Debian n'a pas `update-motd.d`). |
| Shells | bash 4.4 ou supérieur, zsh 5 ou supérieur |
| Architecture | `all` (scripts uniquement) : amd64, arm64, armhf, etc. |
| Dépendances | bash, coreutils, awk (mawk ou gawk), grep, sed, findutils, procps, iproute2, curl, sudo |
| Recommandés | fzf, ufw, htop, tree, unzip, bash-completion, git, rsync |
| Optionnels | docker, nginx, certbot, fail2ban, p7zip-full, smartmontools |

`raccourci doctor` vérifie tout cela et `raccourci doctor --fix` installe les manques d'un coup.

## Référence des raccourcis

Cette section est générée automatiquement depuis les annotations des modules (`make docs`).
Les arguments entre `<>` sont obligatoires, ceux entre `[]` sont facultatifs.

<!-- BEGIN REFERENCE -->
#### Paquets (APT) (`apt`)

| Raccourci | Description |
|---|---|
| `up` | Mise à jour complète (update, full-upgrade, autoremove, autoclean) |
| `in <paquet> [paquet...]` | Installe un ou plusieurs paquets |
| `un <paquet> [paquet...]` | Supprime un paquet avec sa configuration puis nettoie les orphelins |
| `s <mot>` | Recherche un paquet dans les dépôts |
| `info <paquet>` | Affiche les détails d'un paquet (sinon ouvre le manuel info GNU) |
| `clean` | Nettoyage complet : cache apt, orphelins, configs résiduelles, anciens noyaux |
| `outd` | Liste les paquets pouvant être mis à jour |
| `pin <paquet>` | Bloque la mise à jour d'un paquet (apt-mark hold) |
| `unpin <paquet>` | Débloque la mise à jour d'un paquet |
| `pkgof <fichier\|commande>` | Indique quel paquet fournit un fichier ou une commande |
| `pkgls <paquet>` | Liste les fichiers installés par un paquet |
| `inst` | Liste les paquets installés manuellement |
| `aptfx` | Répare un système APT cassé (dpkg --configure, install -f) |

#### Système, services et matériel (`system`)

| Raccourci | Description |
|---|---|
| `sys` | Tableau de bord complet (OS, noyau, uptime, CPU, RAM, disque, température) |
| `off [-y]` | Éteint la machine (confirmation, -y pour l'ignorer) |
| `reb [-y]` | Redémarre la machine (confirmation, -y pour l'ignorer) |
| `st <service>` | Statut d'un service (systemctl status) |
| `sta <service>` | Démarre un service |
| `sto <service>` | Arrête un service |
| `res <service>` | Redémarre un service |
| `ena <service>` | Active un service au démarrage et le lance (enable --now) |
| `dis <service>` | Désactive un service au démarrage et l'arrête (disable --now) |
| `logs <service>` | Journal d'un service en direct (50 dernières lignes puis suivi) |
| `err` | Erreurs système récentes du démarrage courant (journalctl -p 3 -xb) |
| `svc` | Liste les services en cours d'exécution |
| `fail` | Liste les services en échec |
| `tmr` | Liste les tâches planifiées (timers systemd) |
| `topcpu` | Top 10 des processus les plus gourmands en CPU |
| `topmem` | Top 10 des processus les plus gourmands en RAM |
| `killp <nom>` | Arrête proprement un processus par son nom (SIGTERM puis SIGKILL sur demande) |
| `mem` | Mémoire et swap en clair |
| `cpu` | Informations détaillées sur le processeur |
| `tz [fuseau]` | Affiche ou change le fuseau horaire |

#### Fichiers, droits et archives (`files`)

| Raccourci | Description |
|---|---|
| `..` | Remonte d'un dossier |
| `...` | Remonte de deux dossiers |
| `....` | Remonte de trois dossiers |
| `-` | Retourne au dossier précédent |
| `ll [chemin]` | Liste détaillée avec tailles lisibles |
| `la [chemin]` | Liste tous les fichiers, y compris cachés |
| `lt [chemin]` | Liste triée par date, du plus récent au plus ancien |
| `tree [dossier]` | Arborescence sur 2 niveaux |
| `mkcd <dossier>` | Crée un dossier (parents inclus) et s'y place |
| `bak <fichier\|dossier>` | Sauvegarde horodatée (fichier.bak_AAAAMMJJ-HHMMSS) |
| `ex <archive> [dossier]` | Extraction universelle (tar, gz, bz2, xz, zst, zip, 7z, rar, deb) |
| `own <utilisateur> <chemin>` | Change le propriétaire et le groupe, récursivement (chown -R user:user) |
| `mine <chemin>` | Prend la propriété d'un chemin pour l'utilisateur courant |
| `perm <octal> <chemin>` | Change les droits en octal, récursivement (chmod -R) |
| `cx <fichier>` | Rend un fichier exécutable |
| `ff <nom> [dossier]` | Recherche rapide de fichiers par nom (insensible à la casse) |
| `big` | Les 15 plus gros éléments du dossier courant |
| `bigf` | Les 15 plus gros fichiers de l'arborescence courante |

#### Réseau, sécurité et SSH (`network`)

| Raccourci | Description |
|---|---|
| `ippub` | Affiche l'adresse IP publique |
| `iploc` | Affiche les adresses IP locales par interface |
| `ports` | Ports ouverts et processus associés (ss -tulpn) |
| `fw` | Statut du pare-feu UFW avec numéros de règles |
| `allow <port\|port/proto\|service>` | Ouvre un port ou un service dans UFW |
| `deny <port\|port/proto\|service>` | Bloque un port ou un service dans UFW |
| `fwdel <numero>` | Supprime une règle UFW par son numéro (voir fw) |
| `fwon` | Active UFW en autorisant d'abord SSH pour éviter tout verrouillage |
| `fwoff` | Désactive UFW (confirmation) |
| `banlist` | IP bannies par Fail2Ban, jail par jail |
| `unban <ip>` | Débannit une IP dans Fail2Ban |
| `genpass [longueur]` | Génère un mot de passe fort aléatoire (24 caractères par défaut) |
| `sshkey` | Affiche la clé publique SSH (propose d'en générer une si absente) |
| `sshcopy <utilisateur@hote>` | Copie votre clé publique sur un serveur (ssh-copy-id) |
| `sshcheck` | Vérifie la configuration sshd et affiche les réglages sensibles |
| `nettest` | Teste la connectivité (passerelle, Internet, DNS, HTTPS) |
| `dnsq <domaine>` | Résout un nom de domaine (dig, sinon getent) |
| `speed` | Mesure rapide du débit descendant |

#### Docker et conteneurs (`docker`)

| Raccourci | Description |
|---|---|
| `d <args>` | Raccourci vers docker |
| `dc <args>` | Raccourci vers docker compose |
| `dps` | Conteneurs en cours d'exécution |
| `dpsa` | Tous les conteneurs, y compris arrêtés |
| `dlog <conteneur>` | Logs d'un conteneur en temps réel |
| `dsh <conteneur>` | Ouvre un shell interactif (bash ou sh) dans un conteneur |
| `dup` | docker compose up -d (démarre la pile du dossier courant) |
| `ddown` | docker compose down (arrête et supprime la pile) |
| `dres` | docker compose restart |
| `dcl [service]` | Logs de la pile compose en direct |
| `dimg` | Liste les images Docker |
| `dstat` | Consommation CPU et RAM des conteneurs (instantané) |
| `dstop <conteneur\|all>` | Arrête un conteneur, ou tous avec "all" |
| `dclean [--volumes]` | Purge conteneurs arrêtés, réseaux et images inutilisées (--volumes en plus) |

#### Git (`git`)

| Raccourci | Description |
|---|---|
| `gs` | Statut git concis avec la branche |
| `ga [fichiers]` | Ajoute des fichiers (tout si aucun argument) |
| `gc "message"` | Commit avec message (les guillemets sont optionnels) |
| `gac "message"` | Ajoute tout puis commit avec message |
| `gp` | Pousse la branche courante |
| `gpl` | Récupère et fusionne les changements distants (pull) |
| `gl [nombre]` | Historique graphique (25 derniers commits par défaut) |
| `gb` | Liste les branches avec leur dernier commit |
| `gco <branche\|fichier>` | Change de branche ou restaure un fichier (checkout) |
| `gnew <branche>` | Crée une branche et s'y place |
| `gd [fichier]` | Différences non commitées |
| `gundo` | Annule le dernier commit en gardant les modifications |
| `gst` | Met les modifications de côté (stash) |
| `gsp` | Récupère les modifications mises de côté (stash pop) |
| `gcl <url> [dossier]` | Clone un dépôt |

#### Web, Nginx et certificats (`web`)

| Raccourci | Description |
|---|---|
| `ngxtest` | Teste la configuration Nginx puis recharge si elle est valide |
| `ngxlog` | Journal d'erreurs Nginx en direct |
| `ngxacc` | Journal d'accès Nginx en direct |
| `ngxls` | Liste les sites Nginx disponibles et activés |
| `ngxon <site>` | Active un site Nginx puis teste et recharge |
| `ngxoff <site>` | Désactive un site Nginx puis teste et recharge |
| `sslrenew` | Renouvelle les certificats Let's Encrypt (certbot renew) |
| `sslls` | Liste les certificats gérés par certbot et leur expiration |
| `sslnew <domaine>` | Obtient un certificat Nginx pour un domaine (certbot --nginx) |
| `sslchk <domaine>` | Affiche l'émetteur et les dates du certificat HTTPS d'un domaine |
| `hdr <url>` | En-têtes HTTP d'une URL (curl -I, redirections suivies) |

#### Utilisateurs et sessions (`users`)

| Raccourci | Description |
|---|---|
| `uls` | Liste les comptes utilisateurs humains (UID 1000 et plus) et root |
| `uadd <utilisateur>` | Crée un utilisateur (assistant adduser) |
| `udel <utilisateur>` | Supprime un utilisateur (propose de supprimer aussi son dossier personnel) |
| `usudo <utilisateur>` | Donne les droits sudo à un utilisateur |
| `unsudo <utilisateur>` | Retire les droits sudo à un utilisateur |
| `uadmin` | Liste les membres du groupe sudo |
| `upass [utilisateur]` | Change le mot de passe d'un utilisateur (le vôtre par défaut) |
| `ulock <utilisateur>` | Verrouille un compte (connexion par mot de passe impossible) |
| `uunlock <utilisateur>` | Déverrouille un compte |
| `ugrp [utilisateur]` | Groupes et identifiants d'un utilisateur |
| `ulast` | Dernières connexions |
| `uwho` | Qui est connecté et que fait-il |
| `ukick <utilisateur>` | Déconnecte tous les processus et sessions d'un utilisateur |

#### Disques et stockage (`disk`)

| Raccourci | Description |
|---|---|
| `dfh` | Espace disque des systèmes de fichiers réels |
| `blk` | Arborescence des disques et partitions |
| `mnt [peripherique dossier]` | Liste les montages, ou monte un périphérique |
| `umnt <peripherique\|dossier>` | Démonte un périphérique ou un dossier |
| `inod` | Utilisation des inodes |
| `dsk [chemin]` | Les 15 plus gros dossiers d'un chemin (sans changer de système de fichiers) |
| `smart <peripherique>` | Santé SMART d'un disque |
| `swap` | Affiche l'usage du swap |
| `trim` | Lance fstrim sur tous les systèmes de fichiers compatibles |
| `uuid` | UUID et types des partitions (blkid) |
| `fstab` | Affiche /etc/fstab sans commentaires |

#### Sauvegardes (`backup`)

| Raccourci | Description |
|---|---|
| `bkp <chemin>` | Sauvegarde un dossier ou fichier en archive tar.gz horodatée |
| `bketc` | Sauvegarde la configuration système /etc |
| `bkpls` | Liste les sauvegardes disponibles |
| `bkpr <archive> <destination>` | Restaure une archive dans un dossier de destination |
| `bkprot [nombre]` | Ne garde que les N sauvegardes les plus récentes (7 par défaut) |
| `rs <source> <destination>` | Synchronise deux dossiers avec rsync (archive, progression) |

#### Journaux et diagnostic (`logs`)

| Raccourci | Description |
|---|---|
| `jl` | Journal système complet en direct |
| `jt` | Journal du jour |
| `jsz` | Taille occupée par le journal systemd |
| `jvac [taille]` | Réduit le journal systemd à une taille donnée (200M par défaut) |
| `auth` | Dernières connexions SSH réussies et échouées |
| `sshf` | Top 10 des IP ayant échoué à se connecter en SSH |
| `syslg` | Fichier syslog en direct |
| `dmg` | Erreurs et avertissements du noyau (dmesg) |
| `tl <fichier>` | Suit un fichier de log en direct (sudo si nécessaire) |
| `logsz` | Les 15 fichiers ou dossiers les plus lourds de /var/log |

#### Outils divers (`tools`)

| Raccourci | Description |
|---|---|
| `r [mot-clé]` | Recherche interactive des raccourcis (fzf ou menu natif) et exécution |
| `rl` | Recharge le shell (reprend la configuration et les raccourcis) |
| `h <mot>` | Recherche dans l'historique des commandes |
| `paths` | Affiche le PATH, une entrée par ligne |
| `now` | Date et heure en plusieurs formats |
| `calc <expression>` | Calculatrice (+ - * / % ^ et parenthèses) |
| `serve [port]` | Serveur web local du dossier courant (8000 par défaut) |
| `wx [ville]` | Météo d'une ville (service wttr.in) |
| `sha <fichier>` | Empreinte SHA-256 d'un fichier |
| `note <texte>` | Ajoute une note horodatée dans ~/.notes |
| `notes` | Affiche les notes enregistrées |
| `cls` | Efface l'écran |
| `tip` | Affiche un raccourci au hasard pour apprendre |

Total : **162 raccourcis**.
<!-- END REFERENCE -->

Notes importantes :

- `in` est défini comme alias, car le mot `in` est réservé en bash.
- `off` et `reb` demandent une confirmation (sauf avec `-y`) et signalent les sessions ouvertes.
- `clean` liste les anciens noyaux avant de les supprimer et conserve toujours le noyau actif et le plus récent.
- `fwon` autorise d'abord le port SSH détecté dans `sshd`, puis active UFW, pour éviter de vous verrouiller dehors.
- `dclean` ne touche pas aux volumes, sauf avec `dclean --volumes` et une seconde confirmation.
- `own`, `perm` et `mine` refusent d'agir sur `/`.
- Les raccourcis qui nécessitent root utilisent `sudo` automatiquement (rien si vous êtes déjà root).

## Installation

Quatre méthodes, toutes aboutissent au même paquet Debian.

### 1. Depuis le dépôt APT (recommandé)

```bash
sudo mkdir -p /etc/apt/keyrings
curl -fsSL https://dspitech.github.io/ubuntu-raccourcis/raccourci.gpg | sudo tee /etc/apt/keyrings/raccourci.gpg >/dev/null
echo "deb [signed-by=/etc/apt/keyrings/raccourci.gpg] https://dspitech.github.io/ubuntu-raccourcis stable main" | sudo tee /etc/apt/sources.list.d/raccourci.list
sudo apt update
sudo apt install raccourci
exec bash
```

Les mises à jour arrivent ensuite avec `sudo apt upgrade` ou `raccourci update`.

### 2. Depuis le fichier .deb d'une release

```bash
wget https://github.com/dspitech/ubuntu-raccourcis/releases/latest/download/raccourci_latest_all.deb
sudo apt install ./raccourci_latest_all.deb
exec bash
```

### 3. Script `curl | sudo bash`

```bash
curl -fsSL https://raw.githubusercontent.com/dspitech/ubuntu-raccourcis/main/install.sh | sudo bash
exec bash
```

Le script télécharge le dernier paquet, **vérifie sa somme SHA-256**, puis l'installe avec apt.
Options (après `bash -s --`) : `--version 1.0.0`, `--repo compte/depot`, `--no-recommends`.

```bash
curl -fsSL https://raw.githubusercontent.com/dspitech/ubuntu-raccourcis/main/install.sh | sudo bash -s -- --version 1.0.0
exec bash
```

Par prudence, vous pouvez lire le script avant de l'exécuter : `curl -fsSL <url> -o install.sh && less install.sh && sudo bash install.sh`.

### 4. Depuis les sources

```bash
git clone https://github.com/dspitech/ubuntu-raccourcis.git
cd ubuntu-raccourcis
sudo ./install.sh --local      # construit le paquet puis l'installe
# ou, étape par étape :
sudo ./build-deb.sh
sudo apt install ./dist/raccourci_1.0.0_all.deb
exec bash
```

Après l'installation, **ouvrez un nouveau terminal** (ou lancez `exec $SHELL`) pour charger les raccourcis.

## Premiers pas

```bash
raccourci              # liste de tous les raccourcis
raccourci list docker  # une seule catégorie
raccourci search ssh   # recherche par mot-clé
r                      # recherche interactive, Entrée pour exécuter
raccourci doctor       # diagnostic de la machine
```

Quatre habitudes à prendre : `r` quand vous ne vous souvenez plus du nom, `raccourci search` pour trouver par mot-clé,
`raccourci which <nom>` pour voir exactement ce que fait un raccourci, `<TAB>` pour compléter.

## Le CLI raccourci

| Commande | Rôle |
|---|---|
| `raccourci` ou `raccourci list [-v] [catégorie]` | Liste les raccourcis, groupés par catégorie. `-v` montre aussi la commande exécutée. |
| `raccourci <catégorie>` | Raccourci pour `list <catégorie>` (ex : `raccourci docker`). |
| `raccourci search <mot-clé>` | Cherche dans les noms, descriptions et commandes. Plusieurs mots : tous doivent correspondre. |
| `raccourci ui [mot-clé]` (alias `r`) | Sélecteur interactif. |
| `raccourci which <nom>` | Affiche le code source d'un raccourci. |
| `raccourci run <nom> [args]` | Exécute un raccourci depuis un script ou une tâche cron. |
| `raccourci add [--global] [--force] <nom> "<commande>" ["<description>"]` | Ajoute un raccourci personnalisé. |
| `raccourci remove [--global] <nom>` | Supprime un raccourci personnalisé. |
| `raccourci edit [--global]` | Ouvre le fichier des raccourcis personnalisés dans votre éditeur et vérifie la syntaxe. |
| `raccourci export [fichier]` / `import <fichier>` | Partage vos raccourcis entre machines. |
| `raccourci doctor [--fix] [--apps] [-y]` | Diagnostic complet. `--fix` installe les dépendances manquantes, `--apps` ajoute Docker, Nginx, certbot et Fail2Ban. |
| `raccourci conflicts` | Liste les raccourcis qui masquent une commande système. |
| `raccourci stats` | Nombre de raccourcis par catégorie. |
| `raccourci tip` (ou `tip`) | Un raccourci au hasard, pour apprendre. |
| `raccourci config list\|get\|set\|edit\|path` | Lit et modifie la configuration. |
| `raccourci motd` | Affiche la bannière maintenant. |
| `raccourci update [--check] [--force] [-y]` | Met à jour la suite. |
| `raccourci uninstall [--purge] [--user-data] [--all-users] [-y]` | Désinstalle la suite. |
| `raccourci repair` | Réapplique l'intégration shell et la bannière (root). |
| `raccourci version` / `help` | Informations. |

Exemples :

```bash
raccourci list -v git            # catégorie git avec les commandes réelles
raccourci search "pare-feu"      # recherche par description
raccourci which clean            # voir le code de "clean"
raccourci run genpass 32         # depuis un script
raccourci doctor --fix -y        # installer toutes les dépendances sans question
```

## Recherche interactive

`r` (ou `raccourci ui`) ouvre un sélecteur :

- avec **fzf** installé : filtrage en temps réel, aperçu de la commande en bas, Entrée pour choisir ;
- sans fzf : **menu Bash natif** paginé. Tapez un mot-clé pour filtrer, un numéro pour choisir, `n` et `p` pour changer de page, `q` pour quitter.

Si le raccourci attend des arguments (`<...>` ou `[...]` dans son usage), ils vous sont demandés avant l'exécution.
`r` est une fonction du shell : la commande choisie s'exécute **dans votre session** (donc `..` ou `mkcd` changent bien votre dossier)
et elle est ajoutée à votre historique. `raccourci ui`, lui, exécute dans un sous-shell.

Un mot-clé initial est possible : `r docker` ouvre le sélecteur déjà filtré.

## Raccourcis personnalisés

```bash
raccourci add logsnginx "sudo tail -f /var/log/nginx/error.log" "Erreurs Nginx en direct"
raccourci add hello 'echo bonjour $1' "Dit bonjour"
raccourci add --global deploy "cd /srv/app && git pull && docker compose up -d" "Déploiement"
raccourci remove logsnginx
```

- Stockage : `~/.raccourci_custom` (par utilisateur) ou `/etc/raccourci/custom.sh` avec `--global` (tous les utilisateurs).
- Les arguments tapés après le raccourci sont ajoutés à la commande (`"$@"`), sauf si elle contient déjà `$1`, `$@` ou `$*`.
- La syntaxe est vérifiée avant l'écriture, un nom déjà pris est refusé (sauf `--force`), les mots réservés du shell sont refusés.
- Vos raccourcis apparaissent dans `raccourci list custom`, `search`, `ui` et la complétion, comme les raccourcis natifs.
- `raccourci export mes-raccourcis.sh` puis `raccourci import mes-raccourcis.sh` sur une autre machine.

## Mise à jour

```bash
raccourci update --check    # y a-t-il une nouvelle version ?
raccourci update            # télécharge, vérifie le SHA-256, installe
sudo apt update && sudo apt upgrade   # si le dépôt APT est configuré
```

Si le dépôt APT est configuré, `raccourci update` passe par apt. Sinon la dernière release GitHub est téléchargée et sa somme SHA-256 est contrôlée avant installation.

## Désinstallation

La suite se désinstalle proprement, de quatre façons équivalentes.

**1. Depuis le CLI (recommandé)**

```bash
raccourci uninstall                 # retire le programme, conserve la configuration et vos raccourcis
raccourci uninstall --purge         # retire aussi /etc/raccourci et le dépôt APT ajouté
raccourci uninstall --user-data     # supprime aussi VOS raccourcis personnalisés
raccourci uninstall --purge --all-users -y   # tout, pour tous les comptes, sans question
```

**2. Avec apt**

```bash
sudo apt remove raccourci           # retire le programme, garde /etc/raccourci
sudo apt purge raccourci            # retire aussi la configuration
```

**3. Avec le script autonome** (utile si le CLI est endommagé)

```bash
curl -fsSL https://raw.githubusercontent.com/dspitech/ubuntu-raccourcis/main/uninstall.sh | sudo bash -s -- -y
curl -fsSL https://raw.githubusercontent.com/dspitech/ubuntu-raccourcis/main/uninstall.sh | sudo bash -s -- --purge --all-users -y
```

**4. Depuis un clone** : `sudo ./uninstall.sh --purge`.

Ce qui est retiré : le CLI, les modules, la bannière, les complétions, la page de manuel, et le bloc de chargement ajouté à
`/etc/bash.bashrc` et `/etc/zsh/zshrc` (repéré par les marqueurs `# >>> raccourci >>>` et `# <<< raccourci <<<`).
Une sauvegarde `/etc/bash.bashrc.pre-raccourci` de l'état d'origine est conservée jusqu'au `--purge`.
**Vos données personnelles ne sont jamais supprimées sans l'option `--user-data`.**
Les raccourcis restent actifs dans les terminaux déjà ouverts : ouvrez-en un nouveau ou lancez `exec $SHELL`.

## Conflits avec des commandes existantes

Quelques raccourcis demandés par le cahier des charges portent le nom d'une commande existante. Ils ne la remplacent que dans votre shell interactif :

| Raccourci | Masque | Remarque |
|---|---|---|
| `gs` | Ghostscript | Utilisez `command gs` ou `/usr/bin/gs` |
| `dc` | calculatrice `dc` | Idem |
| `ex` | éditeur `ex` (vim) | Idem |
| `info` | manuel GNU `info` | `info <paquet>` retombe sur le manuel GNU si le paquet est inconnu d'apt |
| `tree` | `tree` | Le raccourci appelle le vrai `tree -L 2` (repli sur `find` s'il est absent) |
| `ll`, `la` | alias de `~/.bashrc` | Un alias défini dans votre `~/.bashrc` prend le dessus sur la fonction |

`raccourci conflicts` donne la liste exacte pour votre machine. Les scripts et programmes ne sont pas affectés, car les raccourcis ne se chargent qu'en mode interactif.

## Licence

Projet distribué sous licence [MIT](LICENSE). Pour contribuer, voir [CONTRIBUTING.md](CONTRIBUTING.md). Pour construire ou publier le paquet, voir [PUBLIER.md](PUBLIER.md).
