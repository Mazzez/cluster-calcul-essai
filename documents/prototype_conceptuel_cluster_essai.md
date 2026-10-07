# Cluster de calcul distribué à l'ESSAI — Prototype conceptuel

> **Projet de recherche** mené sous la supervision de Dr Ines Abdeljaoued-Tej
> **Équipe** : Mazzez Mohamed Amine, Bacem Ben Hamad, Sarra Ayadi
> Version révisée le 7 octobre 2026, après la première séance au labo 5

---

## En bref

- **Le principe** : relier des postes par un réseau dédié, pour qu'ils exécutent ensemble des calculs statistiques et d'apprentissage automatique.
- **Le fonctionnement** : un poste « maître » reçoit les calculs et les répartit entre les autres postes, les « nœuds de calcul », puis il rassemble les résultats.
- **La taille** : 5 postes installés au labo 5, de deux modèles : 2 Dell OptiPlex 3020 et 3 HP 280 G1 MT. Un HP sert de maître ; les quatre autres postes, les deux Dell et deux HP, sont les nœuds de calcul.
- **L'isolement** : le cluster a son propre réseau, sans lien permanent avec celui de l'école ni avec Internet.
- **Les logiciels** : tous libres et gratuits.
- **La recherche** : mesurer la stabilité des postes, les performances du réseau, le gain de temps de calcul et la facilité d'utilisation, comparer les deux modèles de postes, puis en tirer le cahier des charges d'un cluster de calcul distribué plus puissant.

---

## 1. Question de recherche

> *Des postes de TP existants, reliés par un réseau dédié, peuvent-ils former un cluster de calcul stable et utile pour les calculs pratiqués à l'ESSAI ?*

Le prototype a pour but de répondre à cette question par des mesures faites sur place, au labo 5, selon les objectifs chiffrés du cahier des charges du prototype. Ses résultats serviront ensuite à établir le cahier des charges d'un cluster de calcul distribué plus puissant : le nombre de nœuds, la mémoire de chaque nœud, le réseau et les logiciels y seront fixés à partir de ces mesures, et non d'estimations. Le prototype réunit deux modèles de postes : leur comparaison sur les mêmes calculs mesure directement l'effet du nombre de cœurs et de la mémoire.

---

## 2. Les calculs visés

Le prototype vise les calculs **faits de tâches indépendantes** : chaque nœud traite sa part sans échanger avec les autres pendant le calcul. C'est le cas de nombreux calculs pratiqués à l'école :

- les simulations de Monte Carlo et les études de simulation ;
- le bootstrap et les autres méthodes de rééchantillonnage ;
- la validation croisée et la recherche d'hyperparamètres en apprentissage automatique.

Ces calculs sollicitent peu le réseau, ce qui permet un bon rendement sur des postes modestes. Ils se découpent aussi en un grand nombre de petites tâches, que l'on peut répartir entre des nœuds de puissances différentes (§ 4).

**Hors du périmètre du prototype** : l'apprentissage profond, faute de carte graphique adaptée ; les calculs qui échangent sans cesse des données entre machines ; les données trop volumineuses pour la mémoire d'un seul nœud.

---

## 3. Architecture

%% Figure : Architecture du prototype %%

```mermaid
flowchart TB
    ECOLE["Réseau de l'école<br/>aucun lien permanent avec le cluster"]
    subgraph CLUSTER[" "]
        M["Poste maître<br/>HP 280 G1 MT<br/>répartition des calculs<br/>espace partagé<br/>dépôt de logiciels<br/>supervision"]
        SW["Switch Gigabit 16 ports<br/>réseau dédié du cluster"]
        N1["Nœud 1<br/>Dell OptiPlex 3020"]
        N2["Nœud 2<br/>HP 280 G1 MT"]
        N3["Nœud 3<br/>HP 280 G1 MT"]
        N4["Nœud 4<br/>Dell OptiPlex 3020"]
        M --- SW
        SW --- N1
        SW --- N2
        SW --- N3
        SW --- N4
    end
    ECOLE ~~~ CLUSTER
    classDef externe stroke-dasharray: 6 4
    class ECOLE externe
```

%% Tableau : Rôle des éléments du cluster | 22 11 67 %%

| Élément | Nombre | Rôle |
|---|---|---|
| Poste maître | 1 | Un HP 280 G1 MT. Point d'entrée des utilisateurs : il répartit les calculs et rassemble les résultats. Il héberge l'espace de travail partagé, le dépôt local de logiciels, l'heure de référence et la supervision. Il ne calcule pas. |
| Nœuds de calcul | 4 | Les deux Dell OptiPlex 3020 et deux HP 280 G1 MT. Ils exécutent les calculs, sans interface graphique, pour réserver toute leur mémoire au calcul. |
| Switch Gigabit 16 ports | 1 | Il relie les postes du cluster entre eux, à l'écart du réseau de l'école. |

### Les postes

%% Tableau : Caractéristiques des deux modèles de postes, relevées sur un poste de chaque modèle | 16 23 23 38 %%

| Composant | Dell OptiPlex 3020 | HP 280 G1 MT | Conséquence pour le prototype |
|---|---|---|---|
| Nombre et rôle | 2 : nœuds de calcul (`noeud01`, `noeud04`) | 3 : le maître et deux nœuds de calcul (`noeud02`, `noeud03`) | Le maître ne calcule pas : ce rôle revient au modèle le moins puissant (§ 7) |
| Processeur | Intel Core i5-4570 : 4 cœurs, 4 threads, 3,2 GHz (3,6 GHz en turbo) | Intel Core i3-4160 : 2 cœurs, 4 threads, 3,6 GHz | 12 cœurs de calcul au total (4 + 4 + 2 + 2) et 16 threads |
| Mémoire vive | 4 Go | 2 Go, dont 1,77 Gio utilisables | Avec un système allégé, environ 3,3 Gio libres par Dell et 1,3 Gio par HP. La mémoire ne s'additionne pas d'un poste à l'autre : chaque tâche doit tenir dans celle d'un seul nœud |
| Disque | Même disque que les HP : Seagate ST500DM002 (relevé sur `noeud01`) | Disque dur Seagate ST500DM002 de 500 Go à 7 200 tr/min, âgé d'une dizaine d'années | Aucun poste ne doit utiliser de swap sur un disque dur. État des disques contrôlé (SMART) au début et à la fin du projet |
| Système d'origine | Windows 7, démarrage en mode Legacy | Ubuntu 22.04, démarrage en mode UEFI | Disques effacés à l'installation, sans image, sur décision de la superviseure (§ 9) ; les Dell sont passés en mode UEFI, comme les HP (§ 7) |
| Réseau | Carte Gigabit | Carte Gigabit Realtek | Liaison à 100 Mbit/s relevée sur un HP, puis sur `noeud01` le 7 octobre : câbles et switch à contrôler |
| Carte graphique | Intel HD 4600 intégrée | Intel HD 4400 intégrée | Non utilisée pour le calcul |

> **À relever le 14 octobre** : la vitesse de liaison de chaque poste sur le switch du cluster, l'état des disques (SMART) et la mémoire utilisable des Dell.

---

## 4. Le trajet d'un calcul

%% Figure : Trajet d'un calcul %%

```mermaid
sequenceDiagram
    participant U as Utilisateur
    participant M as Poste maître
    participant N as Nœuds de calcul
    U->>M: dépose son script et choisit le nombre de nœuds
    M->>N: envoie une tâche à chaque processus libre (SSH, puis Slurm)
    Note over N: calculent, chacun<br/>dans sa limite de mémoire
    N-->>M: écrivent leurs résultats dans l'espace partagé (NFS)
    M-->>U: rassemble les résultats dans son espace de travail
```

L'utilisateur part d'un modèle de script fourni, en R ou en Python, qu'il place avec ses données dans son répertoire de l'espace partagé. Chaque nœud y lit ses données et y écrit ses résultats, sans échanger avec les autres nœuds. Chaque tâche s'exécute dans une limite de mémoire : une tâche trop gourmande est arrêtée au lieu de bloquer le nœud.

Le calcul est découpé en beaucoup plus de tâches que de processus : dès qu'un processus termine une tâche, il en reçoit une autre. Les Dell, plus rapides, traitent ainsi davantage de tâches que les HP, et tous les nœuds restent occupés presque jusqu'à la fin du calcul. Le nombre de processus et la limite de mémoire par tâche sont fixés pour chaque modèle de poste.

Deux modes de distribution sont introduits l'un après l'autre (tableau ci-dessous).

%% Tableau : Les deux modes de distribution | 16 42 22 20 %%

| Mode | Principe | Usage | Quand |
|---|---|---|---|
| Distribution directe | GNU Parallel envoie les tâches aux nœuds par SSH, avec un nombre de processus fixé pour chaque nœud | Un utilisateur à la fois ; mesures de performance | Dès l'installation |
| File d'attente | Un ordonnanceur, Slurm, reçoit les calculs de plusieurs utilisateurs et leur attribue les nœuds à tour de rôle, selon les cœurs et la mémoire déclarés pour chacun | Plusieurs utilisateurs ; l'outil standard des centres de calcul | À partir de mi-novembre, si le calendrier le permet |

---

## 5. Rôle de chaque poste

Le maître organise et conserve, les nœuds calculent. Le poste maître est un troisième HP 280 G1 MT, identique aux deux HP des nœuds. Sa liaison doit atteindre 1 Gbit/s et son disque doit être sain, car tout le trafic de l'espace partagé passe par lui et son disque porte `/home` et `/srv`. Le tableau ci-dessous précise ce que fait chaque poste.

%% Tableau : Rôle de chaque poste | 20 40 40 %%

| | Poste maître | Nœuds de calcul |
|---|---|---|
| Modèle | Un HP 280 G1 MT | Les deux Dell OptiPlex 3020 (`noeud01`, `noeud04`) et deux HP 280 G1 MT (`noeud02`, `noeud03`) |
| Nom et adresse | `maitre` : 172.20.0.1 | `noeud01` à `noeud04` : 172.20.0.11 à 172.20.0.14 |
| Système | Debian 13, avec un bureau léger (XFCE) lancé à la demande | Debian 13, sans interface graphique |
| Services lancés au démarrage | Serveur NFS (espace partagé, dépôt de logiciels, relevés) ; serveur de temps (chrony) ; authentification MUNGE et contrôleur Slurm (`slurmctld`) ; serveur SSH | Client NFS (montages) ; heure prise sur le maître (chrony) ; authentification MUNGE et démon Slurm (`slurmd`) ; serveur SSH ; relevés automatiques |
| Logiciels | Ansible, Git, GNU Parallel ; R et Python, pour préparer les scripts et assembler les résultats | R et Python, avec leurs bibliothèques de calcul ; outils de relevé (lm-sensors, smartmontools) |
| Pendant un calcul | Reçoit le script et le nombre de nœuds ; répartit les tâches et suit leur avancement ; ne calcule pas | Exécute ses tâches, avec le nombre de processus et la limite de mémoire de son modèle ; lit ses données et écrit ses résultats dans l'espace partagé |
| Données conservées | Espace de travail partagé (`/home`) ; dépôt de logiciels, relevés et mesures, dépôt Git (`/srv`) | Aucune donnée propre : le système, les fichiers temporaires des tâches et les journaux |
| Administration | Point de contrôle : Ansible configure tous les postes par SSH ; seul poste où entrent et sortent les fichiers (clé USB) | Configurés depuis le maître, jamais à la main ; Ansible distingue les deux modèles (nombre de processus, limite de mémoire) |
| En cas de panne | Le cluster s'arrête ; restauration depuis l'image du maître et la dernière sauvegarde (§ 9) | Le cluster continue avec un nœud de moins ; réinstallation en moins de 45 minutes |

**Ordre de démarrage** : le maître est allumé en premier, car les nœuds dépendent de lui pour l'heure, l'espace partagé et Slurm ; les nœuds sont allumés ensuite. À l'arrêt, l'ordre est inverse : les nœuds d'abord, puis le maître, après la sauvegarde de fin de séance.

---

## 6. Arborescence des fichiers

Tous les postes suivent l'arborescence standard de Linux (norme FHS, *Filesystem Hierarchy Standard*). Le tableau ci-dessous donne le contenu de chaque répertoire et son usage dans le cluster. Les répertoires marqués d'un astérisque sont virtuels : le noyau les crée en mémoire à chaque démarrage, ils n'occupent pas le disque.

%% Tableau : Arborescence des fichiers et usage dans le cluster | 14 32 54 %%

| Répertoire | Contenu | Usage dans le cluster |
|---|---|---|
| `/` | Racine : point de départ de toute l'arborescence | Partition principale du disque local de chaque poste (ext4) |
| `/bin` | Commandes de base (`ls`, `cp`, `bash`…) ; sur Debian 13, lien vers `/usr/bin` | Identique sur tous les postes |
| `/boot` | Noyau Linux et chargeur de démarrage (GRUB) | Local à chaque poste ; version du noyau figée pendant les mesures |
| `/dev`\* | Fichiers de périphériques : disque (`/dev/sda`), clé USB, carte réseau | Créés automatiquement (udev) ; la clé USB n'est branchée que sur le maître |
| `/etc` | Configuration du système et des services | Écrite par Ansible depuis le dépôt Git, jamais à la main : noms et adresses (`/etc/hosts`), partages (`/etc/exports` sur le maître, `/etc/fstab` sur les nœuds), Slurm (`/etc/slurm`), MUNGE (`/etc/munge`), heure (`/etc/chrony`), SSH (`/etc/ssh`) |
| `/home` | Répertoires personnels des utilisateurs | Maître : espace de travail partagé, sur sa propre partition, exporté par NFS. Nœuds : montage du `/home` du maître, rien en local |
| `/lib` | Bibliothèques partagées et modules du noyau ; lien vers `/usr/lib` | Identique sur tous les postes |
| `/opt` | Logiciels additionnels, hors paquets du système | Outils du cluster (`/opt/cluster`) : scripts de relevé et de mesure, modèles de scripts R et Python ; copie identique sur chaque poste, déployée par Ansible |
| `/proc`\* | État du noyau et des processus en cours | Source des relevés de charge (`/proc/loadavg`) et de mémoire (`/proc/meminfo`) |
| `/root` | Répertoire personnel de l'administrateur (`root`) | Inutilisé : l'équipe administre avec `sudo`, depuis des comptes nominatifs |
| `/run`\* | Données d'exécution des services : sockets, numéros de processus | Par exemple la socket de MUNGE ; vidé à chaque démarrage |
| `/sbin` | Commandes d'administration ; lien vers `/usr/sbin` | Identique sur tous les postes |
| `/srv` | Données servies par le poste à d'autres machines | Maître : dépôt local de logiciels (`/srv/depot`, exporté en lecture seule), relevés et résultats de mesure (`/srv/mesures`), dépôt Git (`/srv/git`). Nœuds : montages de `/srv/depot` et de `/srv/mesures` |
| `/sys`\* | Vue du matériel et des réglages du noyau | Températures (`/sys/class/hwmon`) ; limites de mémoire des tâches (cgroups, `/sys/fs/cgroup`) |
| `/tmp` | Fichiers temporaires | Debian 13 le place en mémoire (tmpfs), jusqu'à la moitié de la RAM : il est remis sur le disque local (`systemctl mask tmp.mount`), pour réserver la mémoire au calcul |
| `/usr` | Programmes et bibliothèques installés par les paquets | R, Python, Slurm et leurs dépendances, aux mêmes versions sur tous les postes |
| `/var` | Données variables | Journaux (`/var/log`), état des services dont Slurm (`/var/lib`), cache des paquets (`/var/cache/apt`) ; local à chaque poste |

### Partitions des disques

%% Tableau : Partitions du disque de 500 Go de chaque poste | 12 16 24 48 %%

| Poste | Partition | Taille | Contenu |
|---|---|---|---|
| Tous | `/boot/efi` | 512 Mo | Fichiers de démarrage : tous les postes démarrent en mode UEFI (§ 7) |
| Maître | `/` | 100 Go | Système, `/srv` (dépôt de logiciels, mesures, Git) et `/var` |
| | `/home` | Le reste, environ 400 Go | Espace de travail partagé |
| Nœuds | `/` | Le reste du disque | Système, `/tmp` et `/var` |

Aucune partition d'échange (swap) n'est créée : sur ces disques lents, un poste qui swappe devient inutilisable. Sur le maître, `/home` a sa propre partition : une réinstallation du système ne touche pas aux données des utilisateurs, et un espace partagé plein ne bloque pas le système.

---

## 7. Choix techniques

%% Tableau : Principaux choix et leurs raisons | 38 62 %%

| Choix | Raison |
|---|---|
| Debian 13, versions figées pendant les mesures | Système stable et léger, adapté à 2 Go de mémoire ; mesures comparables d'une séance à l'autre |
| Installation depuis l'image DVD de Debian 13.7, et non depuis l'image minimale (netinst) | Le serveur SSH, le client NFS et le bureau Xfce s'installent sans réseau ; les autres logiciels viennent du dépôt local |
| Isolement complet, logiciels apportés sur disque | Aucun lien avec le réseau de l'école ; les mêmes versions sur tous les postes |
| Interface graphique sur le maître seulement, en version légère | Avec GNOME, 1,1 Gio sont déjà occupés au repos sur un HP, le modèle qui sert de maître |
| Calculs à tâches indépendantes | Peu d'échanges sur le réseau, donc un bon rendement sur ce matériel |
| Maître sur un HP | Le maître ne calcule pas : les deux Dell, plus puissants, sont réservés au calcul. Les nœuds disposent ainsi de 12 cœurs, contre 10 si un Dell servait de maître |
| Tâches nombreuses, distribuées au fil de l'eau | Des nœuds de puissances différentes restent tous occupés ; le nombre de processus et la limite de mémoire sont fixés pour chaque modèle |
| Tous les postes en mode UEFI, les Dell après changement de leur réglage | Une seule recette de partitionnement pour l'installation automatisée |
| Distribution directe d'abord, Slurm ensuite | Obtenir des mesures tôt, puis passer à l'outil standard |
| Configuration automatisée (Ansible) | Des postes configurés à l'identique et réinstallables à la demande |
| Espace de travail (`/home`) servi par le maître en NFS | Les mêmes fichiers et les mêmes clés SSH sur tous les postes ; les nœuds ne gardent aucune donnée et se réinstallent sans perte |
| Comptes créés par Ansible, avec les mêmes identifiants (UID) sur tous les postes | Sans cela, les droits sur l'espace partagé différeraient d'un poste à l'autre |
| Limite de mémoire par tâche, pas de swap sur le disque dur | Un poste qui swappe sur ce disque devient inutilisable |

Le choix du système revient à l'équipe. Debian 13 est préféré à Ubuntu Server LTS, qui en est dérivé : son installation minimale ne comporte que l'essentiel, tandis qu'Ubuntu Server ajoute par défaut des composants comme snapd et cloud-init, inutiles sur un réseau isolé et superflus sur des postes de 2 Go. Les deux systèmes fournissent R, Python et Slurm dans leurs dépôts.

---

## 8. Réseau, échanges et sécurité

- **Isolement complet** : le cluster n'a aucun lien permanent avec le réseau de l'école ni avec Internet. Son switch ne relie que les postes du cluster.
- **Logiciels** : ils sont réunis à l'avance, sur des machines virtuelles, dans un dépôt local copié sur un disque externe puis installé sur le maître. Tous les postes s'installent à partir de ce dépôt, avec les mêmes versions. Le dépôt comprend le micrologiciel des cartes réseau Realtek (paquet `firmware-realtek`), que leur pilote peut réclamer.
- **Exception** : si un logiciel manque, le maître seul peut être débranché du cluster et raccordé au réseau de l'école le temps de le télécharger, pendant un créneau convenu avec le service informatique.
- **Adressage** : adresses fixes dans le réseau 172.20.0.0/24 (§ 5), sans serveur DHCP ; cette plage sera confirmée comme distincte de celles de l'école. Les noms des postes sont déclarés dans `/etc/hosts`, identique sur tous les postes : le cluster n'a pas besoin de serveur DNS. Même branché par erreur sur une prise de l'école, le cluster ne distribuerait aucune adresse. Le switch et les câbles sont étiquetés pour éviter ce type d'erreur.
- **Accès** : utilisation sur place, depuis le poste maître ; aucun accès à distance.
- **Connexions entre les postes** : SSH par clé uniquement, sans mot de passe ni connexion directe de `root` ; comptes nominatifs ; droits d'administration réservés à l'équipe.
- **Données** : uniquement des données simulées ou publiques ; aucune donnée personnelle.

### Protocoles d'échange

Le tableau ci-dessous recense tous les échanges du cluster : qui échange quoi, et par quel protocole.

%% Tableau : Protocoles d'échange | 18 16 36 30 %%

| Échange | Sens | Contenu | Protocole |
|---|---|---|---|
| Configuration | Maître → nœuds | Fichiers de configuration, installation des logiciels, commandes d'administration (Ansible) | SSH, port TCP 22, par clé |
| Distribution directe | Maître → nœuds | Lancement des tâches (GNU Parallel) | SSH, port TCP 22, par clé |
| File d'attente | Maître ↔ nœuds | Soumission des calculs, attribution des nœuds, état des tâches | Slurm, ports TCP 6817 et 6818 ; messages authentifiés par MUNGE |
| Espace partagé | Maître ↔ nœuds | Scripts, données et résultats (`/home`) | NFS v4, port TCP 2049 |
| Dépôt de logiciels | Maître → nœuds | Paquets Debian et bibliothèques R et Python (`/srv/depot`, lecture seule) | NFS v4, port TCP 2049 |
| Relevés | Nœuds → maître | Charge, mémoire, température, état des disques (`/srv/mesures`) | NFS v4, port TCP 2049 |
| Heure | Maître → nœuds | Heure de référence du cluster | NTP (chrony), port UDP 123 |
| Fichiers des utilisateurs | Utilisateur ↔ maître | Scripts, données et résultats | Clé USB, sur le maître seulement |

Pendant un calcul, les nœuds n'échangent aucune donnée entre eux : tout passe par le maître et par l'espace partagé. L'heure commune est indispensable : MUNGE rejette les messages dont l'horodatage est trop décalé, et les relevés des différents postes doivent pouvoir être comparés.

---

## 9. Installation, sauvegarde et restauration

### Installation

- **Aucune modification matérielle** : aucun boîtier n'est ouvert.
- **Première installation** : depuis une clé USB contenant l'image DVD de Debian 13.7, vérifiée, en mode UEFI et sans réseau. Les quatre nœuds ont été installés le 7 octobre ; le maître le sera le 14. Le chargeur de démarrage est aussi copié dans le chemin de secours de la partition EFI : un poste démarre même si son BIOS perd l'entrée « debian ».
- **Configuration** : le maître configure ensuite chaque poste avec Ansible, à partir de son dépôt local.
- **Réinstallation d'un nœud** : automatisée par un fichier de préconfiguration (*preseed*) qui fixe les partitions, le réseau et les comptes ; moins de 45 minutes, en suivant le guide.

### Sauvegarde

Sur décision de la superviseure, le contenu d'origine des disques n'a pas été conservé : les disques ont été effacés à l'installation, sans image préalable. La sauvegarde porte donc sur le travail du projet.

%% Tableau : Plan de sauvegarde | 20 25 33 22 %%

| Élément | Contenu | Méthode et destination | Fréquence |
|---|---|---|---|
| Poste maître | Système et services configurés | Image du disque (Clonezilla) sur le support externe | Une fois configuré, puis avant les mesures |
| Configurations | Playbooks Ansible, fichiers de `/etc`, outils de `/opt/cluster`, documentation, journal de bord | Dépôt Git (`/srv/git`), copié sur le support externe | À chaque modification ; copie en fin de séance |
| Espace partagé | `/home` : scripts, données et résultats des utilisateurs | Copie datée (rsync) sur le support externe | En fin de séance |
| Mesures | `/srv/mesures` : relevés et résultats des tests | Copie (rsync) sur le support externe, puis sur les ordinateurs de l'équipe | En fin de séance |
| Nœuds | Aucune donnée propre | Rien à sauvegarder : ils se réinstallent depuis le dépôt Git | — |

Le support externe est le disque externe prêté par l'école ou, à défaut, une clé USB de l'équipe ; il est conservé hors de la salle entre les séances.

### Restauration

- **Panne d'un nœud** : réinstallation automatique (clé USB, puis Ansible), en moins de 45 minutes ; aucune donnée n'est perdue.
- **Panne du maître** : restauration de son image, puis de la dernière sauvegarde de `/home` et de `/srv` ; seul le travail de la séance en cours peut être perdu.
- **Fin de projet** : le contenu d'origine des disques n'ayant pas été conservé, l'état dans lequel les postes sont rendus est à convenir avec le service informatique.

### Exploitation

- **Supervision** : sur chaque poste, un script lancé chaque minute par un minuteur systemd relève la charge, la mémoire libre et la température, et les écrit dans `/srv/mesures` ; l'état des disques (SMART) est relevé à chaque séance ; un journal de bord est tenu à chaque séance.
- **Énergie** : les postes sont éteints entre deux séances, sauf pour les tests d'endurance programmés avec l'accord de l'école. La consommation électrique est mesurée.
- **Traçabilité** : scripts, configurations et documentation sont versionnés dans un dépôt Git.

---

## 10. Protocole de mesure

- **Réseau** : vitesse de liaison de chaque poste ; débit mesuré avec iperf3 entre deux postes, puis de tous les nœuds vers le maître en même temps ; pertes et latence.
- **Stabilité** : charge prolongée (stress-ng) ; relevés de température (lm-sensors), de mémoire libre et de l'état des disques (SMART) ; plantages consignés au journal.
- **Performance** : une même simulation de Monte Carlo, découpée en beaucoup plus de tâches que de processus et exécutée cinq fois pour chaque configuration. Le nombre de processus est d'abord testé sur chaque modèle : de 1 à 4 sur un Dell, qui n'a pas d'hyper-threading ; 2 ou 4 sur un HP. La simulation est ensuite exécutée sur chaque nœud seul, puis sur 2, 3 et 4 nœuds ajoutés dans un ordre fixe (Dell, Dell, HP, HP) : accélération et efficacité parallèle, rapportée à la capacité des nœuds utilisés (cahier des charges, § 2). La courbe d'accélération est aussi tracée en nombre de processus, de 1 jusqu'au total du cluster. Second cas : la validation croisée d'un modèle d'apprentissage automatique.
- **Comparaison des modèles** : la même simulation et la même validation croisée sur un Dell seul et sur un HP seul, pour chiffrer ce qu'apportent 4 cœurs et 4 Go face à 2 cœurs et 2 Go, en vue du cahier des charges d'un cluster plus puissant.
- **Déploiement** : durée d'installation par poste ; durée de réinstallation d'un nœud par un volontaire.
- **Usage** : auprès des utilisateurs pilotes, temps de prise en main, temps de calcul gagné et difficultés rencontrées.

---

## 11. Construction par étapes

Calendrier prévisionnel. Les séances ont lieu le mercredi matin au labo 5, sous la supervision de Dr Abdeljaoued-Tej.

%% Tableau : Calendrier prévisionnel | 18 14 68 %%

| Étape | Date | Contenu |
|---|---|---|
| Préparation | du 1er au 6 oct. | Maquette sur machines virtuelles : installation automatisée, configuration, dépôt local de logiciels, programmes de mesure |
| Socle | 7 et 14 oct. | 7 oct. : inventaire et installation de Debian sur les quatre nœuds. 14 oct. : installation du maître, réseau dédié, configuration des nœuds depuis le maître ; premières mesures du réseau |
| — | 21 et 28 oct. | Semaines de devoirs surveillés : pas de séance |
| Mesures | 4 et 11 nov. | Performances, comparaison des deux modèles, endurance, réinstallation |
| Utilisateurs pilotes | 18 et 25 nov. | Calculs lancés par des utilisateurs extérieurs à l'équipe ; Slurm si le calendrier le permet |
| Rapport | 2 et 9 déc. | Analyse et rédaction ; remise du rapport de recherche et du cahier des charges d'un cluster plus puissant à la superviseure le 9 décembre |
