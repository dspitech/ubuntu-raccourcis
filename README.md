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

**Vous partez de zéro ?** Suivez le [guide complet : de la VM Ubuntu à la mise en ligne](#guide-complet-de-la-vm-ubuntu-à-la-mise-en-ligne).

1. [Aperçu](#aperçu)
2. [Fonctionnalités](#fonctionnalités)
3. [Prérequis et compatibilité](#prérequis-et-compatibilité)
4. [Installation](#installation)
5. [Premiers pas](#premiers-pas)
6. [Référence des raccourcis](#référence-des-raccourcis)
7. [Le CLI raccourci](#le-cli-raccourci)
8. [Recherche interactive](#recherche-interactive)
9. [Raccourcis personnalisés](#raccourcis-personnalisés)
10. [Bannière de connexion](#bannière-de-connexion)
11. [Configuration](#configuration)
12. [Mise à jour](#mise-à-jour)
13. [Désinstallation](#désinstallation)
14. [Sécurité et philosophie](#sécurité-et-philosophie)
15. [Conflits avec des commandes existantes](#conflits-avec-des-commandes-existantes)
16. [Architecture du projet](#architecture-du-projet)
17. [Ajouter un raccourci ou un module](#ajouter-un-raccourci-ou-un-module)
18. [Construire le paquet .deb](#construire-le-paquet-deb)
19. [Héberger son propre dépôt APT](#héberger-son-propre-dépôt-apt)
20. [CI/CD GitHub Actions](#cicd-github-actions)
21. [Dépannage et FAQ](#dépannage-et-faq)
22. [Contribuer et licence](#contribuer-et-licence)

---

## Guide complet de la VM Ubuntu à la mise en ligne

Ce guide part de zéro : une VM Ubuntu, aucun dépôt GitHub, et un terminal. Suivez les étapes **dans l'ordre**, dans **le même terminal**. À la fin, le projet est sur GitHub, la version 1.0.0 est publiée et le dépôt APT est en ligne.

### Étape 0 : ce qu'il vous faut

- Un compte GitHub avec une adresse e-mail vérifiée (création sur https://github.com/signup).
- Une VM Ubuntu avec accès à Internet et un utilisateur qui peut utiliser `sudo`.
- Un navigateur, sur la VM ou sur n'importe quel autre appareil, pour valider la connexion.
- L'archive `raccorucis.zip`.

Le dépôt sera **public** : GitHub Pages demande un abonnement payant pour un dépôt privé. N'y mettez aucun secret.

### Étape 1 : installer les outils sur la VM

```bash
sudo apt update
sudo apt install -y git make unzip wget curl gnupg gawk shellcheck zsh fzf dpkg-dev apt-utils
```

Installez ensuite GitHub CLI (`gh`) depuis le dépôt officiel de GitHub. Le paquet `gh` fourni par Ubuntu est trop ancien.

```bash
sudo mkdir -p -m 755 /etc/apt/keyrings /etc/apt/sources.list.d
wget -qO- https://cli.github.com/packages/githubcli-archive-keyring.gpg | sudo tee /etc/apt/keyrings/githubcli-archive-keyring.gpg >/dev/null
sudo chmod go+r /etc/apt/keyrings/githubcli-archive-keyring.gpg
echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/githubcli-archive-keyring.gpg] https://cli.github.com/packages stable main" | sudo tee /etc/apt/sources.list.d/github-cli.list >/dev/null
sudo apt update
sudo apt install -y gh
gh --version
```

### Étape 2 : copier le projet sur la VM

Choisissez **une** méthode.

- Téléchargez l'archive avec le navigateur de la VM, puis : `mv ~/Downloads/raccorucis.zip ~/` (le dossier peut s'appeler `~/Téléchargements`).
- Ou envoyez-la depuis votre ordinateur. Sur la VM : `sudo apt install -y openssh-server` puis `hostname -I` pour lire son adresse. Sur votre ordinateur : `scp raccorucis.zip utilisateur@ADRESSE_IP:~/`
- Ou utilisez un dossier partagé de votre logiciel de virtualisation et copiez l'archive dans `~/`.

Puis décompressez et entrez dans le dossier **intérieur**, qui sera la racine du dépôt :

```bash
cd ~
unzip raccorucis.zip
cd ~/raccorucis/ubuntu-raccourcis-1.0.0/ubuntu-raccourcis
ls -a
```

Vous devez voir `Makefile`, `README.md`, `src` et `.github`. Sans `.github` à la racine du dépôt, aucune publication automatique ne se lance.

### Étape 3 : se connecter à GitHub depuis le terminal

```bash
gh auth login --hostname github.com --git-protocol https --web --scopes workflow
```

1. Répondez `Y` si l'on vous propose d'authentifier Git avec vos identifiants GitHub.
2. Le terminal affiche un code à usage unique. Copiez-le.
3. Appuyez sur Entrée. Si aucun navigateur ne s'ouvre, allez sur https://github.com/login/device depuis n'importe quel appareil.
4. Saisissez le code, validez et autorisez GitHub CLI.

L'option `--scopes workflow` est indispensable : sans elle, GitHub refuse l'envoi des fichiers de `.github/workflows`. Vérifiez :

```bash
gh auth setup-git
gh auth status
```

### Étape 4 : définir votre identité et le nom du dépôt

```bash
COMPTE="$(gh api user --jq .login)"
NOM="ubuntu-raccourcis"
DEPOT="$COMPTE/$NOM"
EMAIL="$(gh api user --jq .id)+$COMPTE@users.noreply.github.com"
git config --global user.name "$COMPTE"
git config --global user.email "$EMAIL"
echo "Dépôt : $DEPOT   E-mail : $EMAIL"
```

L'adresse `noreply` évite de publier votre e-mail personnel. **Si vous fermez le terminal**, revenez dans le dossier du projet et relancez ce bloc avant de continuer.

### Étape 5 : adapter le projet à votre compte et le vérifier

```bash
make owner REPO="$DEPOT"
make lint
make test
make deb
```

`make test` doit finir par `0 échoués`. Ne continuez pas en cas d'erreur.

Facultatif, pour essayer le paquet sur la VM (il modifie `/etc/bash.bashrc`, et la désinstallation retire ce bloc) :

```bash
sudo apt install ./dist/raccourci_1.0.0_all.deb
raccourci doctor
raccourci uninstall --purge
```

### Étape 6 : créer le dépôt GitHub et envoyer le code

```bash
git init -b main
git add .
git commit -m "Version 1.0.0"
gh repo create "$DEPOT" --public --source=. --remote=origin --push
gh repo view "$DEPOT"
```

Appuyez sur `q` pour quitter l'affichage si nécessaire. L'envoi déclenche le workflow **CI** (contrôles, tests, construction).

### Étape 7 : créer la clé GPG qui signe le dépôt APT

Choisissez une **phrase de passe** solide quand elle est demandée, et notez-la dans un gestionnaire de mots de passe.

```bash
export GPG_TTY="$(tty)"
gpg --quick-generate-key "Raccourci APT <$EMAIL>" rsa4096 sign 2y
CLE="$(gpg --list-secret-keys --with-colons "$EMAIL" | awk -F: '/^fpr/ {print $10; exit}')"
echo "Empreinte : $CLE"
[ -n "$CLE" ] && (umask 077; gpg --armor --export-secret-keys "$CLE" > ~/private.asc)
head -n 1 ~/private.asc
```

La dernière commande doit afficher `-----BEGIN PGP PRIVATE KEY BLOCK-----`. Sinon, ne continuez pas : un secret vide produit un dépôt APT non signé, même si le workflow est vert.

Enregistrez la clé dans les secrets du dépôt :

```bash
gh secret set GPG_PRIVATE_KEY --repo "$DEPOT" < ~/private.asc
gh secret set GPG_PASSPHRASE --repo "$DEPOT"
gh secret list --repo "$DEPOT"
```

La deuxième commande vous demande de saisir la phrase de passe. La liste doit montrer les deux secrets.

Gardez une copie de `~/private.asc` dans un endroit sûr et hors ligne (clé USB, coffre de mots de passe), puis effacez le fichier :

```bash
shred -u ~/private.asc
```

Ne placez **jamais** ce fichier dans le dossier du projet. La clé expire au bout de 2 ans : prolongez-la avant avec `gpg --quick-set-expire "$CLE" 2y`, mettez à jour le secret, puis publiez une nouvelle version.

### Étape 8 : activer GitHub Pages et autoriser les tags

```bash
echo "DEPOT=[$DEPOT]"   # ne doit pas être vide, sinon refaites l'étape 4

gh api -X POST "repos/$DEPOT/pages" -f build_type=workflow

gh api -X PUT "repos/$DEPOT/environments/github-pages" \
  -F "deployment_branch_policy[protected_branches]=false" \
  -F "deployment_branch_policy[custom_branch_policies]=true"

gh api -X POST "repos/$DEPOT/environments/github-pages/deployment-branch-policies" \
  -f name='v*' -f type=tag
```

Si une commande répond que l'élément existe déjà, passez à la suivante. Équivalent dans le navigateur :

1. *Settings > Pages > Build and deployment > Source* : **GitHub Actions**.
2. *Settings > Environments > github-pages > Deployment branches and tags* : *Selected branches and tags*, puis ajoutez une règle de type **Tag** nommée `v*`.

### Étape 9 : publier la version 1.0.0

Vérifiez d'abord que le workflow CI est vert :

```bash
gh run list --repo "$DEPOT"
```

Puis créez le tag. Il doit correspondre au contenu de `src/usr/share/raccourci/VERSION` :

```bash
git tag v1.0.0
git push origin v1.0.0
```

Suivez la publication (choisissez l'exécution **Release** dans la liste) :

```bash
gh run watch --repo "$DEPOT"
```

### Étape 10 : vérifier que tout est en ligne

```bash
gh release view v1.0.0 --repo "$DEPOT"
curl -I "https://$COMPTE.github.io/$NOM/dists/stable/InRelease"
curl -I "https://$COMPTE.github.io/$NOM/raccourci.gpg"
```

Vérifiez aussi que le dépôt a bien été signé :

```bash
RUN_ID=$(gh run list --repo "$DEPOT" --workflow release.yml --limit 1 --json databaseId -q '.[0].databaseId')
gh run view "$RUN_ID" --repo "$DEPOT" --log | grep -E "GPG_PRIVATE_KEY:|signé"
```

Vous devez voir `GPG_PRIVATE_KEY: ***` et `Dépôt signé avec la clé ...`. Si `GPG_PRIVATE_KEY:` est suivi de rien, le secret est vide : refaites l'étape 7.

La release doit contenir `raccourci_1.0.0_all.deb`, `raccourci_latest_all.deb` et `SHA256SUMS`. Les deux commandes `curl` doivent répondre `200`. La première mise en ligne peut prendre quelques minutes. Si votre nom de compte contient des majuscules, l'adresse Pages fonctionne aussi en minuscules.

### Étape 11 : installer comme vos utilisateurs

Sur la VM ou sur un autre serveur Ubuntu (si vous publiez depuis un autre compte, remplacez `dspitech` par le vôtre) :

```bash
sudo mkdir -p /etc/apt/keyrings
curl -fsSL https://dspitech.github.io/ubuntu-raccourcis/raccourci.gpg | sudo tee /etc/apt/keyrings/raccourci.gpg >/dev/null
echo "deb [signed-by=/etc/apt/keyrings/raccourci.gpg] https://dspitech.github.io/ubuntu-raccourcis stable main" | sudo tee /etc/apt/sources.list.d/raccourci.list
sudo apt update
sudo apt install raccourci
```

Ouvrez un nouveau terminal, puis lancez `raccourci version` et `raccourci doctor`.

### Publier les versions suivantes

1. Modifiez le code, le numéro dans `src/usr/share/raccourci/VERSION` (par exemple `1.0.1`) et `CHANGELOG.md`.
2. Envoyez et publiez :

```bash
make lint && make test
git add .
git commit -m "Version 1.0.1"
git push
gh run watch
git tag v1.0.1
git push origin v1.0.1
```

### En cas de problème

Voir les erreurs d'un workflow :

```bash
gh run list --repo "$DEPOT"
gh run view --repo "$DEPOT" --log-failed
```

| Message ou symptôme | Solution |
|---|---|
| `refusing to allow an OAuth App to create or update workflow` | `gh auth refresh -h github.com -s workflow`, puis `git push -u origin main` |
| `Name already exists on this account` | Le dépôt existe déjà : `git remote add origin "https://github.com/$DEPOT.git"` puis `git push -u origin main` |
| `Tag ... is not allowed to deploy to github-pages` | Refaites l'étape 8, puis `gh run rerun <identifiant> --failed` |
| `Get Pages site failed` ou erreur 404 au déploiement | Pages n'est pas activé : étape 8, puis relancez le workflow |
| `Bad passphrase` pendant la signature | Refaites `gh secret set GPG_PASSPHRASE`, puis relancez le workflow |
| `NO_PUBKEY`, `n'est pas signé` ou erreur 404 sur `raccourci.gpg` | Remplissez de nouveau les secrets (étape 7), relancez avec `gh run rerun <identifiant>`, puis retéléchargez `raccourci.gpg` |
| `Permission denied` sur un script | Passez par `make` (`make deb`, `make test`) ou lancez `make perms` |
| Le tag ne correspond pas à `VERSION` | Corrigez `VERSION`, ou supprimez le tag comme ci-dessous |

Pour recommencer une publication ratée après avoir corrigé et envoyé le code :

```bash
gh release delete v1.0.0 --repo "$DEPOT" --yes
git push origin --delete v1.0.0
git tag -d v1.0.0
git tag v1.0.0
git push origin v1.0.0
```

Si la release n'a pas été créée, la première commande répond `release not found` : continuez.

---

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

## Installation

Quatre méthodes, toutes aboutissent au même paquet Debian.

### 1. Depuis le dépôt APT (recommandé)

```bash
sudo mkdir -p /etc/apt/keyrings
curl -fsSL https://dspitech.github.io/ubuntu-raccourcis/raccourci.gpg | sudo tee /etc/apt/keyrings/raccourci.gpg >/dev/null
echo "deb [signed-by=/etc/apt/keyrings/raccourci.gpg] https://dspitech.github.io/ubuntu-raccourcis stable main" | sudo tee /etc/apt/sources.list.d/raccourci.list
sudo apt update
sudo apt install raccourci
```

Les mises à jour arrivent ensuite avec `sudo apt upgrade` ou `raccourci update`.
Pour héberger vous-même ce dépôt, voir [Héberger son propre dépôt APT](#héberger-son-propre-dépôt-apt).

### 2. Depuis le fichier .deb d'une release

```bash
wget https://github.com/dspitech/ubuntu-raccourcis/releases/latest/download/raccourci_latest_all.deb
sudo apt install ./raccourci_latest_all.deb
```

### 3. Script `curl | sudo bash`

```bash
curl -fsSL https://raw.githubusercontent.com/dspitech/ubuntu-raccourcis/main/install.sh | sudo bash
```

Le script télécharge le dernier paquet, **vérifie sa somme SHA-256**, puis l'installe avec apt.
Options (après `bash -s --`) : `--version 1.0.0`, `--repo compte/depot`, `--no-recommends`.

```bash
curl -fsSL https://raw.githubusercontent.com/dspitech/ubuntu-raccourcis/main/install.sh | sudo bash -s -- --version 1.0.0
```

Par prudence, vous pouvez lire le script avant de l'exécuter : `curl -fsSL <url> -o install.sh && less install.sh && sudo bash install.sh`.

### 4. Depuis les sources

```bash
git clone https://github.com/dspitech/ubuntu-raccourcis.git
cd ubuntu-raccourcis
sudo ./install.sh --local      # construit le paquet puis l'installe
# ou, étape par étape :
./build-deb.sh
sudo apt install ./dist/raccourci_1.0.0_all.deb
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

## Bannière de connexion

Le script `/etc/update-motd.d/99-raccourci` est exécuté par `pam_motd` à chaque connexion. Il affiche CPU, RAM, disque,
IP, services critiques installés, sessions ouvertes, besoin de redémarrage et les raccourcis essentiels (leurs descriptions sont lues
dans les modules). Il se règle dans `/etc/raccourci/raccourci.conf` :

```bash
sudo raccourci config set RACCOURCI_MOTD 0                         # désactiver
sudo raccourci config set RACCOURCI_MOTD_SERVICES "ssh nginx mysql"   # services surveillés
sudo raccourci config set RACCOURCI_MOTD_SHORTCUTS "up sys fw logs err" # raccourcis rappelés
```

## Configuration

Deux niveaux, syntaxe shell : `/etc/raccourci/raccourci.conf` (global, conffile dpkg) et
`~/.config/raccourci/raccourci.conf` (par utilisateur, prioritaire sauf pour la bannière).

| Variable | Défaut | Rôle |
|---|---|---|
| `RACCOURCI_MOTD` | `1` | Bannière de connexion (1 ou 0) |
| `RACCOURCI_MOTD_SERVICES` | `ssh ufw fail2ban nginx docker cron` | Services affichés dans la bannière |
| `RACCOURCI_MOTD_SHORTCUTS` | `up sys ports dps err` | Raccourcis rappelés dans la bannière |
| `RACCOURCI_DISABLED_MODULES` | vide | Modules non chargés (`05-docker 07-web` ou `docker web`) |
| `RACCOURCI_COLOR` | `auto` | `auto`, `always` ou `never` pour le CLI |
| `RACCOURCI_BACKUP_DIR` | `~/backups` | Dossier des sauvegardes (`bkp`) |
| `RACCOURCI_BACKUP_KEEP` | `7` | Archives conservées par `bkprot` |
| `RACCOURCI_GITHUB_REPO` | `dspitech/ubuntu-raccourcis` | Dépôt interrogé par `raccourci update` |

Variables d'environnement : `RACCOURCI_DISABLE=1` désactive le chargement pour une session, `NO_COLOR` coupe les couleurs.
Pour désactiver les raccourcis d'un seul utilisateur : `touch ~/.raccourci_disable`.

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

## Sécurité et philosophie

- Les modules sont **sourcés dans votre shell** : ils n'activent jamais `set -e` ou `set -u`, et n'altèrent aucune option du shell.
- Les scripts exécutables (CLI, installation, scripts de paquet) utilisent `set -euo pipefail` et passent ShellCheck.
- Aucune donnée n'est envoyée nulle part. Seules `ippub`, `speed`, `wx` et `raccourci update` contactent Internet, à votre demande.
- `sudo` n'est utilisé que pour les actions qui l'exigent, jamais en arrière-plan.
- Actions destructrices (`off`, `reb`, `udel`, `ukick`, `dclean`, `clean` pour les noyaux, `bkpr`, `bkprot`, `fwoff`) : confirmation systématique.
- Les mises à jour automatiques via GitHub vérifient la somme SHA-256 publiée avec la release. Pour une chaîne de confiance complète, utilisez le dépôt APT signé GPG.
- Si vous ne faites pas confiance à un module (Docker, Git, etc.), désactivez-le avec `RACCOURCI_DISABLED_MODULES`.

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

## Architecture du projet

```
ubuntu-raccourcis/
|-- README.md  LICENSE  CHANGELOG.md  CONTRIBUTING.md  Makefile
|-- build-deb.sh               construit dist/raccourci_<version>_all.deb
|-- install.sh  uninstall.sh   installation et désinstallation autonomes
|-- packaging/DEBIAN/          control, postinst, prerm, postrm, triggers
|-- scripts/                   gen-reference.sh, publish-apt-repo.sh, set-owner.sh
|-- tests/run_tests.sh         suite de tests
|-- .github/workflows/         ci.yml, release.yml
`-- src/                       arborescence installée à l'identique
    |-- usr/bin/raccourci                      CLI maître
    |-- usr/share/raccourci/
    |   |-- VERSION  raccourci.sh              version et chargeur des shells
    |   |-- lib/                               common, parser, commands, ui, custom, doctor, config,
    |   |                                      update, uninstall, cleanup, integrate, helpers, catalog.awk
    |   `-- modules/                           01-apt ... 12-tools
    |-- etc/raccourci/raccourci.conf
    |-- etc/update-motd.d/99-raccourci
    |-- etc/bash_completion.d/raccourci
    |-- etc/profile.d/raccourci.sh             filet de sécurité pour les shells de connexion
    |-- usr/share/zsh/vendor-completions/_raccourci
    `-- usr/share/man/man1/raccourci.1
```

Fonctionnement :

1. `postinst` ajoute à `/etc/bash.bashrc` et `/etc/zsh/zshrc` un bloc qui source `/usr/share/raccourci/raccourci.sh`. Ce chargeur ne s'active qu'en shell interactif bash ou zsh, lit la configuration, puis source `helpers.sh` et chaque module.
2. `catalog.awk` parcourt les modules et les fichiers personnalisés et produit le catalogue (catégorie, nom, usage, description, commande). C'est l'unique source pour `list`, `search`, `ui`, la bannière et la référence de ce README.
3. Un **trigger dpkg** réapplique le bloc si une mise à jour de `bash` ou de `zsh` remplace les fichiers rc ; `/etc/profile.d/raccourci.sh` garde les connexions SSH fonctionnelles entre-temps.

## Ajouter un raccourci ou un module

Ajoutez une fonction annotée dans un module de `src/usr/share/raccourci/modules/` :

```bash
# @desc: Redémarre Nginx après test de la configuration
# @cat: web
# @usage: ngxres
ngxres() {
  ngxtest && _rc_sudo systemctl restart nginx
}
```

- `@desc` est obligatoire : sans lui la fonction est considérée comme interne (utilisez le préfixe `_rc_`).
- `@cat` choisit la catégorie, `@usage` documente les arguments (`<obligatoire>`, `[facultatif]`).
- Un nouveau fichier `NN-nom.sh` dans `modules/` est chargé automatiquement.
- Alias acceptés (`alias nom='commande'`), annotés de la même façon.
- Aides disponibles : `_rc_sudo`, `_rc_need`, `_rc_tool`, `_rc_confirm`, `_rc_has`, `_rc_err`, `_rc_user_exists`.

Relancez `make docs` pour régénérer la référence de ce README, puis `make lint test`. Voir [CONTRIBUTING.md](CONTRIBUTING.md).

## Construire le paquet .deb

```bash
sudo apt install dpkg-dev           # fournit dpkg-deb
./build-deb.sh                      # produit dist/raccourci_1.0.0_all.deb et dist/SHA256SUMS
dpkg-deb --info dist/raccourci_1.0.0_all.deb
dpkg-deb --contents dist/raccourci_1.0.0_all.deb
sudo apt install ./dist/raccourci_1.0.0_all.deb
```

Le script prépare l'arborescence, compresse la page de manuel et le changelog, fixe les droits, génère `control`, `conffiles`
(tout `/etc` est suivi par dpkg), `md5sums`, puis construit le paquet. La version vient de `src/usr/share/raccourci/VERSION`.

Autres cibles : `make lint` (ShellCheck), `make test` (tests), `make docs` (référence), `make install` (construit et installe), `make repo` (dépôt APT local dans `public/`).

## Héberger son propre dépôt APT

Objectif : que n'importe qui puisse faire `sudo apt update && sudo apt install raccourci`. Le dépôt est un ensemble de fichiers statiques, parfait pour GitHub Pages.

### Étape 0 : adapter le projet à votre compte

```bash
./scripts/set-owner.sh dspitech/ubuntu-raccourcis
```

Remplace l'ancien propriétaire du dépôt (et l'URL Pages) dans tout le projet. Poussez le résultat sur GitHub.

### Étape 1 : créer une clé de signature GPG

```bash
gpg --quick-generate-key "Raccourci APT <vous@exemple.org>" rsa4096 sign 2y
gpg --list-secret-keys --keyid-format long          # repérez l'empreinte
gpg --armor --export-secret-keys <EMPREINTE> > ~/private.asc
```

Dans GitHub : *Settings > Secrets and variables > Actions*, créez `GPG_PRIVATE_KEY` (contenu de `~/private.asc`) et, si la clé a une phrase de passe, `GPG_PASSPHRASE`. Supprimez ensuite `~/private.asc` avec `shred -u ~/private.asc`.

### Étape 2 : activer GitHub Pages

*Settings > Pages > Build and deployment > Source : GitHub Actions.*

### Étape 3 : publier une version

```bash
# 1. mettre à jour src/usr/share/raccourci/VERSION et CHANGELOG.md
git commit -am "Version 1.0.1" && git tag v1.0.1 && git push && git push --tags
```

Le workflow `release.yml` construit le `.deb`, publie la release GitHub (avec `SHA256SUMS`), rassemble toutes les versions publiées, génère le dépôt, le signe et le déploie sur Pages.

### Autre méthode : générer le dépôt à la main

```bash
sudo apt install dpkg-dev apt-utils gnupg
./build-deb.sh
GPG_KEY_ID=<EMPREINTE> ./scripts/publish-apt-repo.sh dist public
```

Le script exécute, pour chaque architecture (`amd64`, `arm64`, `armhf`, `all`) :

```bash
dpkg-scanpackages --multiversion pool/main /dev/null > dists/stable/main/binary-<arch>/Packages
gzip -9k  dists/stable/main/binary-<arch>/Packages
apt-ftparchive release dists/stable > dists/stable/Release
gpg --armor --detach-sign -o dists/stable/Release.gpg dists/stable/Release
gpg --clearsign -o dists/stable/InRelease dists/stable/Release
```

Résultat dans `public/` : `pool/main/*.deb`, `dists/stable/...`, `raccourci.gpg` (clé binaire), `raccourci.asc` (clé ASCII). Publiez ce dossier sur n'importe quel hébergement statique.

### Utilisation côté client

```bash
sudo mkdir -p /etc/apt/keyrings
curl -fsSL https://dspitech.github.io/ubuntu-raccourcis/raccourci.gpg | sudo tee /etc/apt/keyrings/raccourci.gpg >/dev/null
echo "deb [signed-by=/etc/apt/keyrings/raccourci.gpg] https://dspitech.github.io/ubuntu-raccourcis stable main" | sudo tee /etc/apt/sources.list.d/raccourci.list
sudo apt update && sudo apt install raccourci
```

Sans clé GPG (déconseillé) : le dépôt est généré non signé et il faut `deb [trusted=yes] ...`.

## CI/CD GitHub Actions

- `.github/workflows/ci.yml` : à chaque push et pull request, ShellCheck, tests et construction du paquet (archivé comme artefact).
- `.github/workflows/release.yml` : sur un tag `vX.Y.Z`, vérifie que le tag correspond à `VERSION`, relance lint et tests, construit le `.deb` (`raccourci_X.Y.Z_all.deb` et `raccourci_latest_all.deb`), calcule `SHA256SUMS`, crée la release GitHub, régénère et signe le dépôt APT puis le déploie sur GitHub Pages.

## Dépannage et FAQ

**Les raccourcis n'existent pas dans mon terminal.** Ouvrez un nouveau terminal. Sinon `raccourci doctor` indique si le bloc est présent dans `/etc/bash.bashrc` ; réparez avec `sudo raccourci repair`.

**Un raccourci me gêne.** `raccourci conflicts` liste les collisions. Désactivez un module (`raccourci config set RACCOURCI_DISABLED_MODULES "06-git"`), ou tous les raccourcis pour vous seul (`touch ~/.raccourci_disable`), ou pour une session (`RACCOURCI_DISABLE=1 bash`).

**apt me demande quoi faire de `/etc/bash.bashrc` lors d'une mise à jour de bash.** C'est normal : le fichier a été modifié par le bloc raccourci. Gardez votre version (réponse `N`, c'est le défaut en mode non interactif) : le trigger dpkg et `/etc/profile.d/raccourci.sh` assurent la continuité. Si vous avez pris la version du mainteneur, `sudo raccourci repair` réapplique le bloc.

**La bannière n'apparaît pas.** Elle nécessite `pam_motd` et `/etc/update-motd.d` (Ubuntu). Testez avec `raccourci motd`. Vérifiez `RACCOURCI_MOTD=1` et que `sudo raccourci repair` ne signale rien.

**`gs` ne lance plus Ghostscript.** Voir [Conflits](#conflits-avec-des-commandes-existantes) : utilisez `command gs`.

**Compatible avec Oh My Zsh, starship, etc. ?** Oui : raccourci ne modifie ni le prompt ni les options du shell. Si Oh My Zsh définit un alias portant le même nom qu'un raccourci, c'est le dernier chargé qui gagne.

**Puis-je l'utiliser dans un script ?** Les raccourcis ne se chargent pas en mode non interactif. Utilisez `raccourci run <nom> [args]`.

**Le CLI est-il lent ?** Le chargement des modules prend quelques millisecondes. La bannière ajoute environ 0,4 seconde (échantillon CPU de 0,3 s).

**Où sont mes raccourcis personnalisés ?** `~/.raccourci_custom` (utilisateur) et `/etc/raccourci/custom.sh` (global).

## Contribuer et licence

Les contributions sont bienvenues : voir [CONTRIBUTING.md](CONTRIBUTING.md).
Projet distribué sous licence [MIT](LICENSE).
