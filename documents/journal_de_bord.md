# Cluster de calcul distribué à l'ESSAI — Journal de bord

> **Projet de recherche** mené sous la supervision de Dr Ines Abdeljaoued-Tej
> **Équipe** : Mazzez Mohamed Amine, Bacem Ben Hamad, Sarra Ayadi
> Rédigé après chaque séance, à partir de la feuille remplie sur place

---

## Les séances

Ce journal rassemble, séance par séance, le travail fait au labo 5 : l'état des postes, les mesures, les incidents et leurs solutions, et les décisions prises. Chaque entrée reprend les rubriques de la feuille de séance. Une fois le maître installé, le journal est versionné dans son dépôt Git, avec les configurations (prototype conceptuel, § 9).

%% Tableau : Séances au labo 5 | 8 17 75 %%

| N° | Date | Résumé |
|---|---|---|
| 1 | 7 oct. | Remise des cinq postes ; Debian 13.7 installé en mode UEFI sur les quatre nœuds ; disques effacés sans image, sur décision de la superviseure |
| — | 14 oct. | Séance annulée : cours de rattrapage ce matin-là |
| — | 21 et 28 oct. | Pas de séance : semaines de devoirs surveillés |
| 2 | 3 nov. | Debian 13.7 installé en mode UEFI sur le maître : `/` de 100 Go, `/home` de 400 Go, bureau Xfce et serveur SSH ; contrôles après installation à faire |
| — | 4 nov. | Pas de séance : le mercredi matin est occupé par des cours en période 2 ; séances désormais le lundi et le mardi, pendant la pause déjeuner |

---

## Séance 1 — mercredi 7 octobre 2026

**Horaire** : à partir de 8 h 30, avec une réunion de travail avec la superviseure ; fin *à compléter*.

**Présents** : Dr Ines Abdeljaoued-Tej ; Mazzez Mohamed Amine, Sarra Ayadi et Bacem Ben Hamad.

**Objectif** : inventaire des postes et installation de Debian sur les nœuds de calcul.

**État des postes en fin de séance**

%% Tableau : État des postes le 7 octobre | 15 13 15 14 43 %%

| Poste | Démarre | Liaison | Disque (SMART) | Remarques |
|---|---|---|---|---|
| `maitre` (HP) | — | — | — | Pas encore installé |
| `noeud01` (Dell) | Oui, en UEFI | 100 Mbit/s | Non relevé | Relié au réseau de l'école : adresse 192.168.0.12/22 obtenue par DHCP ; serveur SSH actif ; dossiers `BOOT` et `debian` dans la partition EFI |
| `noeud02` (HP) | Non vérifié | Non relevée | Non relevé | Debian 13.7 installé |
| `noeud03` (HP) | Non vérifié | Non relevée | Non relevé | Debian 13.7 installé |
| `noeud04` (Dell) | Non vérifié | Non relevée | Non relevé | Debian 13.7 installé, après passage du BIOS en mode UEFI |

**Travail réalisé**

- Remise de cinq postes, installés au labo 5 : 2 Dell OptiPlex 3020 et 3 HP 280 G1 MT.
- Clé d'installation : image DVD de Debian 13.7 (DVD-1) écrite sur une clé USB, puis comparée octet par octet avec l'image : conforme.
- Installation de Debian 13.7 en mode UEFI sur les quatre nœuds : `noeud01` et `noeud04` (Dell), `noeud02` et `noeud03` (HP). Partitions : EFI de 512 Mo et `/` sur le reste du disque, sans swap.
- Vérifications sur `noeud01` (tableau ci-dessus) ; celles des trois autres nœuds restent à faire.
- Le soir : version 4 du prototype conceptuel et du cahier des charges (cinq postes, maître HP, disques effacés sans image).

**Mesures** : aucune, séance d'installation.

**Incidents et solutions**

- **`noeud01` d'abord installé en mode Legacy** : le menu de démarrage (F12) a lancé la clé en mode Legacy ; après l'installation, le poste affichait « No bootable devices found ». Solution : dans le BIOS, *Change Boot Mode Settings* → « UEFI Boot Mode, Secure Boot OFF », puis réinstallation, en vérifiant que l'installateur affiche « UEFI Installer menu ».
- **« File System Not Found! »** en ajoutant une entrée de démarrage dans le BIOS : le disque n'avait pas de partition EFI. Solution : réinstallation avec une partition EFI de 512 Mo.
- **Partitionnement** : une partition `/home` occupant tout le disque avait été créée par erreur. Solution : suppression, puis partition EFI de 512 Mo et `/` sur le reste.
- **`noeud04`** : la mention « pri/log » dans le partitionneur signalait une installation en mode Legacy (table MBR). Solution : BIOS passé en mode UEFI avant l'installation.
- **Nom de `noeud01`** saisi « noued01 » à l'installation. Solution : nom corrigé avec `hostnamectl`, puis dans `/etc/hosts` ; l'avertissement de `sudo` « unable to resolve host », affiché pendant la correction, est sans conséquence.
- **`noeud01` relié au réseau de l'école** : adresse attribuée par DHCP, liaison à 100 Mbit/s. À corriger : câble sur le switch du cluster et adresse fixe.
- **Comptes** : les comptes créés à l'installation diffèrent d'un nœud à l'autre (`amara`, `touati`, `maalla`, `bhouri`) et ont tous les droits d'administration. Prévu : les mêmes comptes, avec les mêmes UID, sur tous les postes, et l'administration réservée à l'équipe (prototype conceptuel, § 7 et § 8).

**Décisions**

- Le contenu d'origine des postes n'a pas à être conservé : disques effacés directement, sans image Clonezilla (Dr Ines Abdeljaoued-Tej).
- Les deux Dell et deux HP sont les nœuds `noeud01` à `noeud04` ; le troisième HP sera le maître.

**À faire à la séance suivante** (reporté à la séance 2 : la séance du 14 octobre a été annulée, puis l'horaire a changé en période 2)

- [x] Installer Debian 13.7 sur le maître, en mode UEFI : partition EFI de 512 Mo, `/` de 100 Go, `/home` sur le reste ; bureau Xfce, serveur SSH et utilitaires usuels ; nom `maitre`, adresse 172.20.0.1. Fait le 3 novembre (séance 2) ; nom et adresse restent à vérifier.
- [ ] Débrancher les nœuds du réseau de l'école et les relier au switch du cluster ; adresses fixes 172.20.0.11 à 172.20.0.14.
- [ ] Faire sur `noeud02`, `noeud03` et `noeud04` les vérifications faites sur `noeud01` : nom, adresse, mode de démarrage, liaison, serveur SSH.
- [ ] Relever sur chaque poste la vitesse de liaison sur le switch du cluster et l'état du disque (SMART), ainsi que la mémoire utilisable des Dell.
- [ ] Harmoniser les comptes (voir les incidents).
- [ ] Préparer le dépôt local de logiciels, nécessaire pour configurer les postes : R, Slurm, MUNGE, Ansible, chrony, serveur NFS, GNU Parallel, iperf3, stress-ng.

---

## Mercredi 14 octobre 2026 — séance annulée

Séance annulée : cours de rattrapage ce matin-là. Le travail prévu est reporté à la séance du 4 novembre. Les 21 et 28 octobre, semaines de devoirs surveillés, il n'y avait pas de séance.

---

## Lundi 2 novembre 2026 — nouvel horaire des séances

Les emplois du temps de la période 2, valables du 30 octobre au 31 décembre 2026, placent des cours le mercredi matin dans les trois groupes de l'équipe (2A, 2B et 2D). Dr Ines Abdeljaoued-Tej a donc fixé les séances au lundi et au mardi, pendant la pause déjeuner, entre 13 h 20 et 14 h 20 : au plus une heure par séance, deux heures par semaine. La séance prévue le mercredi 4 novembre n'a pas lieu ; son programme passe à la séance 2.

---

## Séance 2 — mardi 3 novembre 2026

**Horaire** : de 13 h 30 à 16 h. Premières photos de l'installateur à 13 h 46, sélection des logiciels à 14 h 18, bureau Xfce photographié à 15 h 56.

**Présents** : Mazzez Mohamed Amine et Sarra Ayadi.

**Objectif** : installer Debian 13.7 sur le poste maître.

**État des postes en fin de séance**

%% Tableau : État du maître le 3 novembre | 15 13 15 14 43 %%

| Poste | Démarre | Liaison | Disque (SMART) | Remarques |
|---|---|---|---|---|
| `maitre` (HP) | Oui, en UEFI | Non relevée | Non relevé | Debian 13.7 et bureau Xfce installés ; disque Western Digital WD5000AAKX ; nom, adresse et compte non vérifiés ; à 15 h 56, icône réseau du bureau barrée d'une croix rouge |

Aucun relevé sur les nœuds pendant cette séance : leur dernier état connu reste celui du 7 octobre.

**Travail réalisé**

- Installation de Debian 13.7 sur le HP étiqueté « Maître », depuis la clé USB de l'image DVD (Verbatim, 31 Go), en mode UEFI : l'installateur affichait « Debian GNU/Linux UEFI Installer menu », après un premier démarrage en mode Legacy (voir les incidents).
- Disque `sda` : Western Digital WD5000AAKX de 500,1 Go, et non le Seagate ST500DM002 relevé sur un HP et sur `noeud01`. Il portait d'anciennes partitions Windows (partition EFI, partition réservée Microsoft et deux partitions d'environ 290 et 210 Go), et non Ubuntu 22.04 comme le HP relevé ; elles ont été effacées sans sauvegarde, selon la décision du 7 octobre.
- Partitionnement manuel, table GPT : partition système EFI de 510,7 Mo, `/` en ext4 de 100,0 Go, `/home` en ext4 de 399,6 Go ; pas de swap.
- Logiciels : bureau Xfce, serveur SSH et utilitaires usuels (*standard system utilities*) ; GNOME et les autres bureaux décochés.
- Comptes : premier compte créé avec le nom complet « achour » ; le mot de passe de root devait rester vide, pour réserver l'administration à `sudo` (à vérifier).
- Premier démarrage du maître sur son disque : le bureau Xfce s'affiche, session « achour » ouverte (photo de 15 h 56). Les contrôles prévus après l'installation n'ont pas été faits.

**Mesures** : aucune, séance d'installation.

**Incidents et solutions**

- **`maitre` d'abord démarré en mode Legacy** : au partitionnement, l'espace libre portait la mention « pri/log », puis l'installateur a demandé « Primary / Logical » pour la partition EFI : table msdos (MBR), créée d'office en mode Legacy. Solution : retour en arrière (*Go Back*), redémarrage, Échap puis F9 (*Boot Device Options*) et choix de l'entrée de la clé marquée « UEFI » ; l'installateur affiche alors « UEFI Installer menu » et crée une table GPT. Tous les écrans ont été refaits ; rien n'avait encore été écrit sur le disque. C'est le troisième cas, après `noeud01` et `noeud04` le 7 octobre : vérifier le titre du menu de l'installateur avant chaque installation.

**Décisions**

- Aucune nouvelle décision : l'installation suit le cahier des charges.

**Photos et questions** : 22 photos, de la salle au bureau Xfce, envoyées à Claude au fil de l'installation avec les questions de Sarra ; checklist d'installation du maître (PDF de 5 pages) préparée avec Claude en début de séance.

**Fin de séance** : à 16 h. Pas de sauvegarde : le maître ne porte encore aucune donnée du projet.

**À faire à la séance suivante**

- [ ] Brancher le maître sur le switch du cluster, allumé et sans lien avec le réseau de l'école, puis faire les contrôles prévus après l'installation et en noter les résultats :
  - `hostname` : `maitre` ;
  - `whoami`, puis `sudo whoami` : le nom du compte, à noter, puis `root` (administration par `sudo`, root sans mot de passe) ;
  - `ip -br addr` : `172.20.0.1/24` sur la carte réseau ;
  - `cat /sys/class/net/en*/speed` : `1000` ; si `100`, changer de câble ou de port avant d'aller plus loin ;
  - `timedatectl` : fuseau `Africa/Tunis` et heure exacte, car le maître donnera l'heure à tout le cluster ;
  - `lsblk` : `sda1` de `487M` sur `/boot/efi`, `sda2` de `93.1G` sur `/`, `sda3` d'environ `372G` sur `/home` ; lsblk compte en Gio, ce sont donc bien les 510,7 Mo, 100 Go et 399,6 Go de l'installateur ;
  - `free -h` : ligne `Swap` à `0B` ;
  - `systemctl is-active ssh` : `active` ;
  - `sudo ls /boot/efi/EFI` : `debian` et `BOOT` ; si `BOOT` manque, lancer `sudo dpkg-reconfigure grub-efi-amd64` et répondre *Yes* à « Force extra installation to the EFI removable media path? ».
- [ ] Débrancher les nœuds du réseau de l'école et les relier au switch du cluster ; adresses fixes 172.20.0.11 à 172.20.0.14.
- [ ] Faire sur `noeud02`, `noeud03` et `noeud04` les vérifications faites sur `noeud01` : nom, adresse, mode de démarrage, liaison, serveur SSH.
- [ ] Relever sur chaque poste la vitesse de liaison sur le switch du cluster, l'état du disque (SMART) et son modèle (`lsblk -d -o NAME,MODEL`), ainsi que la mémoire utilisable des Dell.
- [ ] Harmoniser les comptes : le maître ajoute un cinquième compte d'installation, différent de ceux des nœuds.
- [ ] Préparer le dépôt local de logiciels, nécessaire pour configurer les postes : R, Slurm, MUNGE, Ansible, chrony, serveur NFS, GNU Parallel, iperf3, stress-ng.
- [ ] Créer sur le maître le dépôt Git du projet (`/srv/git`) et y verser ce journal, comme prévu (voir « Les séances »).

---

## Modèle d'entrée

```
## Séance N — jour JJ mois 2026

**Horaire** : de … à …

**Présents** : …

**Objectif** : …

**État des postes en début de séance**

%% Tableau : État des postes le JJ mois | 15 13 15 14 43 %%

| Poste | Démarre | Liaison | Disque (SMART) | Remarques |
|---|---|---|---|---|
| `maitre` (HP) | | | | |
| `noeud01` (Dell) | | | | |
| `noeud02` (HP) | | | | |
| `noeud03` (HP) | | | | |
| `noeud04` (Dell) | | | | |

**Travail réalisé**

- …

**Mesures**

- … : valeur et unité, poste(s), commande ou fichier

**Incidents et solutions**

- **…** : poste et message exact. Solution : …

**Décisions**

- … (décidé par …)

**Photos et questions** : …

**Fin de séance** : sauvegarde …, arrêt des postes …, support externe …

**À faire à la séance suivante**

- [ ] …
```
