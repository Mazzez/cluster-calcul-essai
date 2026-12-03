# Cluster de calcul distribué à l'ESSAI — Journal de bord

> **Projet de recherche** mené sous la supervision de Dr Ines Abdeljaoued-Tej
> **Équipe** : Mazzez Mohamed Amine, Bacem Ben Hamad, Sarra Ayadi
> Rédigé après chaque séance, à partir de la feuille remplie sur place ; mis à jour le 3 décembre 2026

---

## Les séances

Ce journal rassemble, séance par séance, le travail fait au labo 5 : l'état des postes, les mesures, les incidents et leurs solutions, et les décisions prises. Chaque entrée reprend les rubriques de la feuille de séance. Depuis la séance 7, le journal est versionné dans le dépôt Git du projet, sur le maître (`/srv/git`), avec les résultats des séances (prototype conceptuel, § 9).

%% Tableau : Séances au labo 5 | 8 17 75 %%

| N° | Date | Résumé |
|---|---|---|
| 1 | 7 oct. | Remise des cinq postes ; Debian 13.7 installé en mode UEFI sur les quatre nœuds ; disques effacés sans image, sur décision de la superviseure |
| — | 14 oct. | Séance annulée : cours de rattrapage ce matin-là |
| — | 21 et 28 oct. | Pas de séance : semaines de devoirs surveillés |
| 2 | 3 nov. | Debian 13.7 installé en mode UEFI sur le maître : `/` de 100 Go, `/home` de 400 Go, bureau Xfce et serveur SSH ; contrôles après installation à faire |
| — | 4 nov. | Pas de séance : le mercredi matin est occupé par des cours en période 2 ; séances désormais le lundi et le mardi, pendant la pause déjeuner |
| 3 | 9 nov. | Contrôles des cinq postes sur le switch du cluster ; premier test de stabilité : 15 min de charge sans plantage ni ralentissement thermique, 68 °C au plus ; liaison à 100 Mbit/s sur les cinq postes, le switch prêté étant un modèle 10/100 ; heure et fuseau corrigés sur le maître, à corriger sur les nœuds |
| 4 | 10 nov. | Fuseau horaire corrigé et contrôles complétés sur les quatre nœuds ; adresses fixes 172.20.0.1 et 172.20.0.11 à 172.20.0.14 ; 0 % de pertes au ping du maître vers chaque nœud |
| 5 | 17 nov. | Maître relié aux quatre nœuds par clé SSH ; `/etc/hosts` commun aux cinq postes ; cinq disques en bon état (SMART) ; 0 % de pertes, latence moyenne de 0,28 à 0,29 ms ; débit apparent par SSH de 94 Mbit/s par nœud, 94 Mbit/s au total pour les quatre nœuds ensemble |
| 6 | 23 nov. | Dépôt local et logiciels installés sur les cinq postes (R, Python, JAGS, Dask, Octave, Slurm, MUNGE, Jupyter…) ; coupure de courant sur `noeud02` et `noeud03` pendant l'installation, reprise et terminée ; nœuds à l'heure du maître (chrony) ; iperf3 : 94,1 Mbit/s entre le maître et chaque nœud, 94,2 Mbit/s au total pour les quatre nœuds ensemble |
| 7 | 24 nov. | Fichiers de `noeud02` et `noeud03` vérifiés après la coupure : aucun fichier abîmé ; un seul compte, `achour` (numéro 1000), sur les cinq postes, seul administrateur ; dépôt Git du projet sur le maître (`/srv/git`), copié du dépôt GitHub ; iperf3 de `noeud04` vers le maître : 94,1 Mbit/s, sans retransmission |
| — | 30 nov. et 1er déc. | Pas de séance ; séance de rattrapage accordée par Dr Ines Abdeljaoued-Tej le jeudi 3 décembre, de 14 h à 18 h |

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

- Aucune nouvelle décision : l'installation suit le cahier des charges (v5, § 7 et 8).

**Photos et questions** : 22 photos, de la salle au bureau Xfce, envoyées à Claude au fil de l'installation avec les questions de Sarra ; checklist d'installation du maître (PDF de 5 pages) préparée avec Claude en début de séance. Discussion et photos exportées le 8 novembre (`fichier.md`, `photos_discussion.zip`).

**Fin de séance** : à 16 h. Pas de sauvegarde : le maître ne porte encore aucune donnée du projet.

**À faire à la séance suivante**

- [x] Brancher le maître sur le switch du cluster, allumé et sans lien avec le réseau de l'école, puis faire les contrôles prévus après l'installation et en noter les résultats (fait le 9 novembre, séance 3 : démarrage en UEFI confirmé, fuseau et heure corrigés ; liaison à 100 Mbit/s, due au switch, et adresse restent à régler) :
  - `hostname` : `maitre` ;
  - `whoami`, puis `sudo whoami` : le nom du compte, à noter, puis `root` (administration par `sudo`, root sans mot de passe) ;
  - `ip -br addr` : `172.20.0.1/24` sur la carte réseau ;
  - `cat /sys/class/net/en*/speed` : `1000` ; si `100`, changer de câble ou de port avant d'aller plus loin ;
  - `timedatectl` : fuseau `Africa/Tunis` et heure exacte, car le maître donnera l'heure à tout le cluster ;
  - `lsblk` : `sda1` de `487M` sur `/boot/efi`, `sda2` de `93.1G` sur `/`, `sda3` d'environ `372G` sur `/home` ; lsblk compte en Gio, ce sont donc bien les 510,7 Mo, 100 Go et 399,6 Go de l'installateur ;
  - `free -h` : ligne `Swap` à `0B` ;
  - `systemctl is-active ssh` : `active` ;
  - `sudo ls /boot/efi/EFI` : `debian` et `BOOT` ; si `BOOT` manque, lancer `sudo dpkg-reconfigure grub-efi-amd64` et répondre *Yes* à « Force extra installation to the EFI removable media path? ».
- [x] Débrancher les nœuds du réseau de l'école et les relier au switch du cluster ; adresses fixes 172.20.0.11 à 172.20.0.14. Nœuds reliés au switch le 9 novembre (séance 3), adresses fixes le 10 novembre (séance 4).
- [x] Faire sur `noeud02`, `noeud03` et `noeud04` les vérifications faites sur `noeud01` : nom, adresse, mode de démarrage, liaison, serveur SSH. Fait les 9 et 10 novembre (séances 3 et 4).
- [x] Relever sur chaque poste la vitesse de liaison sur le switch du cluster, l'état du disque (SMART) et son modèle (`lsblk -d -o NAME,MODEL`), ainsi que la mémoire utilisable des Dell. Fait les 9 et 10 novembre (séances 3 et 4), et SMART le 17 novembre (séance 5).
- [ ] Harmoniser les comptes : le maître ajoute un cinquième compte d'installation, différent de ceux des nœuds.
- [ ] Préparer le dépôt local de logiciels, nécessaire pour configurer les postes : R, Slurm, MUNGE, Ansible, chrony, serveur NFS, GNU Parallel, iperf3, stress-ng.
- [ ] Créer sur le maître le dépôt Git du projet (`/srv/git`) et y verser ce journal, comme prévu (voir « Les séances »).

---

## Séance 3 — lundi 9 novembre 2026

**Horaire** : de 13 h 20 à 14 h 30, puis de 16 h à 18 h. Heures du maître, justes à deux minutes près (vérifié à 17 h 28) : contrôles à 14 h 19, première chauffe de 16 h 14 à 16 h 29, nouveaux contrôles à 17 h 26, heure corrigée à 17 h 34, seconde chauffe de 17 h 38 à 17 h 53. Les nœuds affichaient de 15 h 23 à 15 h 53 (GMT) pendant leurs chauffes, soit de 16 h 23 à 16 h 53 à Tunis, dans le second créneau : leurs horloges sont donc justes en temps universel.

**Présents** : Mazzez Mohamed Amine et Sarra Ayadi.

**Objectif** : contrôler les cinq postes branchés sur le switch du cluster, puis les faire tourner 15 minutes à pleine charge en relevant la température du processeur chaque minute : premier test de stabilité (FC2), en version courte.

**État des postes en fin de séance**

%% Tableau : État des postes le 9 novembre | 15 13 15 14 43 %%

| Poste | Démarre | Liaison | Disque (SMART) | Remarques |
|---|---|---|---|---|
| `maitre` (HP) | Oui, en UEFI | 100 Mbit/s | Non relevé | Debian 13.7 ; i3-4160 ; disque Western Digital WD5000AAKX ; partitions conformes (487 Mio sur `/boot/efi`, 93,1 Gio sur `/`, 372,2 Gio sur `/home`), pas de swap ; `BOOT` et `debian` dans la partition EFI ; 1,0 à 1,1 Gio disponibles au repos, avec le bureau Xfce ; compte `achour` (UID 1000, groupe `sudo`) ; SSH actif ; aucune adresse IPv4 ; fuseau Africa/Tunis et heure réglés à 17 h 34 |
| `noeud01` (Dell) | Oui | 100 Mbit/s | Non relevé | Disque Seagate ST500DM002 ; partition EFI de 487 Mio et `/` de 465,3 Gio ; `BOOT` et `debian` dans la partition EFI ; autres contrôles à compléter |
| `noeud02` (HP) | Oui | 100 Mbit/s | Non relevé | Fuseau Europe/London ; autres contrôles à compléter |
| `noeud03` (HP) | Oui | 100 Mbit/s | Non relevé | Contrôles à compléter |
| `noeud04` (Dell) | Oui | 100 Mbit/s | Non relevé | Disque Seagate ST500DM002 ; partition EFI de 487 Mio et `/` de 465,3 Gio, pas de swap ; `BOOT` et `debian` dans la partition EFI ; 3,8 Gio au total, 3,4 Gio disponibles au repos ; SSH actif ; adresse de lien local 169.254.104.70/16, faute de serveur DHCP ; fuseau Europe/London ; mode de démarrage et processeur à compléter |

**Travail réalisé**

- Les cinq postes reliés au switch du cluster, sans lien avec le réseau de l'école ; faute de serveur DHCP sur ce réseau, le maître n'a obtenu aucune adresse et `noeud04` une adresse de lien local.
- Contrôles après installation sur les cinq postes, avec la commande préparée pour la séance : nom, version, mode de démarrage, compte, processeur, mémoire, disque et partitions, partition EFI, liaison, adresse, SSH, heure. Une partie des résultats manque sur les photos (tableau ci-dessus).
- Premier test de stabilité sur les cinq postes : 15 minutes de charge sur les quatre processeurs logiques (`timeout 15m sha256sum /dev/zero`, lancé quatre fois) ; température la plus haute du processeur relevée chaque minute dans `/sys/devices/platform/coretemp.0/hwmon` et enregistrée dans `~/chauffe.log` ; puis maximum, compteurs de ralentissement thermique et erreurs du noyau.
- Sur le maître, relevé des paquets qu'apt peut installer (`apt-cache policy`), pour préparer le dépôt local.
- En fin de séance, sur le maître : contrôles refaits (démarrage en UEFI confirmé), fonction de relevé corrigée, fuseau Africa/Tunis et heure réglés, puis chauffe de 15 minutes refaite.

**Mesures**

- Température maximale du processeur pendant la charge (critère FC2 : < 80 °C) : 64 °C sur le maître, 65 °C sur `noeud01`, 62 °C sur `noeud02`, 68 °C sur `noeud03`, 63 °C sur `noeud04`. Relevés dans `~/chauffe.log` sur chaque poste, `~/chauffre.log` sur `noeud03` ; sur le maître, la seconde chauffe a remplacé la première, sans température.
- Palier sous charge, atteint dès les premières minutes : 60 à 64 °C sur le maître, 60 à 65 °C sur `noeud01`, 59 à 62 °C sur `noeud02`, 65 à 68 °C sur `noeud03`, 60 à 63 °C sur `noeud04`. La surveillance a démarré moins d'une minute à quatre minutes après la charge : 12 à 15 relevés sous charge selon le poste. Retour vers 35 °C deux à trois minutes après la fin de la charge ; au repos, 31 °C sur le maître et 32 °C sur `noeud04`.
- Ralentissements thermiques (`/sys/devices/system/cpu/cpu*/thermal_throttle/*_count`) : 0 sur les cinq postes.
- Plantages : aucun ; les cinq postes ont tenu les 15 minutes de charge.
- Mémoire disponible au repos (`free -h`, colonne *available* ; critère FC2 : ≥ 3 Gio par Dell, ≥ 1,3 Gio par HP) : 3,4 Gio sur `noeud04` ; 1,1 Gio sur le maître, avec le bureau Xfce ; à compléter pour les trois autres nœuds.
- Vitesse de liaison sur le switch du cluster (`cat /sys/class/net/en*/speed`) : 100 Mbit/s sur les cinq postes, au lieu de 1000.
- Erreurs du noyau (`sudo dmesg --level=emerg,alert,crit,err`) : aucune sur les deux Dell ; sur les trois HP, la même série d'erreurs ACPI du BIOS, marquées « (bug) » (méthodes `\_SB.WMID.WQBD`, `\_SB.WMID.WQBE`, `\_SB.WMID.WMAA` et `\HWMC`), 8 à 14 secondes après le démarrage, et aucune pendant la charge.
- Paquets connus d'apt sur le maître : lm-sensors seul, déjà installé (version 1:3.6.2-2) ; chrony et nfs-kernel-server sans version disponible ; stress-ng, smartmontools, iperf3, parallel, ansible, munge, slurm-wlm et r-base inconnus d'apt.
- Au regard de FC2, sur ce test court : 5 postes sur 5 en service, aucun plantage, aucun ralentissement thermique, 68 °C au plus. Reste à mesurer la mémoire disponible de `noeud01`, `noeud02` et `noeud03` ; la charge prolongée (une nuit, avec stress-ng) reste à faire.

**Incidents et solutions**

- **Liaison à 100 Mbit/s sur les cinq postes** : le switch prêté pour le cluster est un D-Link DES-1008A (version matérielle E1, n° d'inventaire 2938 inscrit à la main), un switch Fast Ethernet de 8 ports à 10/100 Mbit/s, et non le switch Gigabit prévu par l'accord du 30 septembre (étiquette photographiée après la séance). Il limite toutes les liaisons à 100 Mbit/s, alors que les cartes des postes sont Gigabit : avec lui, le débit visé par FC1 (≥ 900 Mbit/s) est hors d'atteinte. Aucun autre matériel ne pouvant être demandé (indication de Dr Ines Abdeljaoued-Tej), les mesures de débit se feront avec ce switch, et la limite sera expliquée dans le rapport, comme le prévoit le cahier des charges pour un niveau non atteint (§ 2).
- **Heure et fuseau horaire** : fuseau Europe/London (GMT) au lieu d'Africa/Tunis sur le maître, `noeud02` et `noeud04` ; horloges non synchronisées (« System clock synchronized: no »), ce qui est attendu tant qu'il n'y a pas de serveur de temps. Sur le maître, l'heure affichée était pourtant juste (vérifiée à 17 h 28) : l'horloge avait une heure d'avance sur le temps universel, car le BIOS gardait l'heure locale, comme sous Windows, et le fuseau UTC+0 masquait ce décalage. Solution, appliquée sur le maître à 17 h 34 : `sudo timedatectl set-timezone Africa/Tunis`, `sudo timedatectl set-ntp false`, puis `sudo timedatectl set-time` à l'heure d'un téléphone ; `timedatectl` affiche ensuite 17:34 CET pour 16:34 UTC, et le BIOS garde l'heure universelle. Sur les nœuds, dont les horloges sont justes en temps universel (voir l'horaire), seul le fuseau est à corriger.
- **Fonction de relevé mal saisie sur le maître** : `coretemp.0/howmon*` au lieu de `coretemp.0/hwmon/hwmon*`. Le contrôle affichait déjà « No such file or directory », mais la première chauffe a été lancée : ses relevés sont vides. À 17 h 26, nouvelle saisie encore incomplète (`coretemp.0/hwmon*`). Solution : fonction retapée et vérifiée (`t` affiche 31000), puis chauffe refaite de 17 h 38 à 17 h 53.
- **Mode de démarrage du maître d'abord non contrôlé** : `ls-d`, puis `/sys/frimware/efi`, au lieu de `ls -d /sys/firmware/efi`. Contrôle refait à 17 h 26 : `/sys/firmware/efi` présent, démarrage en UEFI confirmé.
- **Clavier du maître** : disposition corrigée par `setxkbmap fr` pendant les contrôles ; ce réglage est perdu à la fermeture de la session. À rendre permanent.
- **Autres fautes de frappe, sans perte de mesure** : sur `noeud02`, `date +T%` au lieu de `date +%T` (relevés sans heure, températures valables) et bilan lancé avant la chauffe ; sur `noeud03`, `tee -/chauffre.log` (« invalid option »), puis fichier nommé `~/chauffre.log`, d'où l'échec du bilan sur `~/chauffe.log` (températures lues à l'écran) ; ailleurs `esq`, `rail`, `sudols`, `sort -K2` et `$ (seq 16)`, refusés puis retapés.
- **`sudo` sur `noeud01`** : mot de passe refusé cinq fois (« 3 incorrect password attempts » à la première commande), puis accepté.
- **Erreurs ACPI du BIOS des HP** (voir les mesures) : identiques sur les trois HP, limitées au démarrage et absentes des Dell, elles signalent un défaut des tables ACPI du BIOS, sans lien avec la stabilité. Aucune action.

**Décisions**

- *À compléter.*

**Photos et questions** : 7 photos des écrans (trois du maître, une par nœud), envoyées à Claude après les chauffes, puis une photo de l'étiquette du switch et quatre photos des corrections faites sur le maître en fin de séance. Le déroulé et les commandes de la séance avaient été préparés avec Claude le matin même.

**Fin de séance** : vers 18 h, après la chauffe du maître ; arrêt des nœuds, puis du maître, avec `sudo poweroff`. Aucune sauvegarde : les relevés restent dans le répertoire personnel de chaque poste, en attendant le dépôt Git du maître.

**À faire à la séance suivante**

- [x] Sur chaque nœud : `sudo timedatectl set-timezone Africa/Tunis`, puis vérifier avec `timedatectl` que l'heure locale est celle d'un téléphone et le temps universel une heure derrière. Les horloges des nœuds étant justes en temps universel, l'heure ne devrait pas avoir à être réglée ; sinon, comme sur le maître : `sudo timedatectl set-ntp false`, puis `sudo timedatectl set-time 'AAAA-MM-JJ HH:MM:SS'`. Fait le 10 novembre (séance 4), sans réglage de l'heure.
- [x] Sur le maître : rendre la disposition française du clavier permanente (`sudo dpkg-reconfigure keyboard-configuration`). Fait le 17 novembre (séance 5), pour la session ; l'écran de connexion garde sa disposition.
- [x] Compléter les contrôles absents des photos : mode de démarrage, processeur, mémoire disponible, liaison, adresse et SSH de `noeud01`, `noeud02` et `noeud03`, modèle du disque des deux HP ; mode de démarrage et processeur de `noeud04`. Fait le 10 novembre (séance 4).
- [x] Vérifier si la clé Debian contient les paquets du dépôt local : la brancher sur le maître et l'ouvrir dans le gestionnaire de fichiers, qui la monte sous `/media`, puis `ls /media/*/*/pool/main/*/ | grep -xE 'smartmontools|stress-ng|iperf3|chrony|nfs-utils|parallel|ansible|munge|slurm-wlm|r-base'` ; chaque nom affiché est sur la clé, les autres sont à télécharger hors séance. Vérifié hors séance le 17 novembre, sur la liste officielle des paquets de l'image DVD-1 : parmi les logiciels prévus, seuls smartmontools et Git y sont.
- [x] Adresses fixes : 172.20.0.1 pour le maître, 172.20.0.11 à 172.20.0.14 pour les nœuds ; `/etc/hosts` identique sur tous les postes. Adresses fixes faites le 10 novembre (séance 4), `/etc/hosts` le 17 novembre (séance 5).
- [ ] Harmoniser les comptes ; créer le dépôt Git du projet sur le maître (`/srv/git`) et y verser ce journal et les relevés de chauffe.

---

## Séance 4 — mardi 10 novembre 2026

**Horaire** : de 13 h 20 à 14 h 10. Heures des postes, désormais justes : contrôles des nœuds de 13 h 32 à 13 h 46, puis adresses fixes et test de ping.

**Présents** : Mazzez Mohamed Amine, Sarra Ayadi et Bacem Ben Hamad.

**Objectif** : corriger le fuseau horaire des nœuds et compléter leurs contrôles, puis configurer les adresses fixes du réseau du cluster.

**État des postes en fin de séance**

%% Tableau : État des postes le 10 novembre | 15 13 15 14 43 %%

| Poste | Démarre | Liaison | Disque (SMART) | Remarques |
|---|---|---|---|---|
| `maitre` (HP) | Oui, en UEFI | 100 Mbit/s | Non relevé | Adresse 172.20.0.1/24 sur `enp3s0`, par la connexion NetworkManager `cluster` ; joint les quatre nœuds sans perte |
| `noeud01` (Dell) | Oui, en UEFI (7 octobre) | 100 Mbit/s | Non relevé | i5-4570 ; disque Seagate ST500DM002 (9 novembre) ; 3,8 Gio au total, 3,5 Gio disponibles au repos ; pas de swap ; SSH actif ; fuseau Africa/Tunis ; adresse 172.20.0.11/24 sur `enp2s0` |
| `noeud02` (HP) | Oui, en UEFI | Non relevée | Non relevé | i3-4160 ; disque Western Digital WD5000AAKX ; 1,8 Gio au total, 1,5 Gio disponibles au repos ; pas de swap ; SSH actif ; fuseau Africa/Tunis ; interface `enp3s0` éteinte au contrôle, adresse 172.20.0.12/24 après configuration |
| `noeud03` (HP) | Oui, en UEFI | 100 Mbit/s | Non relevé | i3-4160 ; disque Western Digital WD5000AAKX ; 1,8 Gio au total, 1,5 Gio disponibles au repos ; pas de swap ; SSH actif ; fuseau Africa/Tunis ; adresse 172.20.0.13/24 sur `enp3s0` |
| `noeud04` (Dell) | Oui, en UEFI | 100 Mbit/s | Non relevé | i5-4570 ; disque Seagate ST500DM002 ; 3,8 Gio au total, 3,4 Gio disponibles au repos ; pas de swap ; SSH actif ; fuseau Africa/Tunis ; adresse 172.20.0.14/24 sur `enp2s0` |

**Travail réalisé**

- Fuseau Africa/Tunis réglé sur les quatre nœuds (`sudo timedatectl set-timezone Africa/Tunis`) ; l'heure locale était ensuite juste sans autre réglage, ce qui confirme que leurs horloges étaient justes en temps universel.
- Contrôles complétés sur les quatre nœuds : nom, mode de démarrage, processeur, mémoire, disque, liaison, SSH et heure.
- Adresses fixes : sur le maître, connexion NetworkManager `cluster` (`sudo nmcli con add type ethernet ifname enp3s0 con-name cluster ipv4.method manual ipv4.addresses 172.20.0.1/24`, puis `sudo nmcli con up cluster`) ; sur les nœuds, `inet static` et `address 172.20.0.1X/24` dans `/etc/network/interfaces`, puis redémarrage.
- Test depuis le maître : trois `ping` vers chaque nœud.

**Mesures**

- Mémoire disponible au repos (`free -h`, colonne *available* ; critère FC2 : ≥ 3 Gio par Dell, ≥ 1,3 Gio par HP) : 3,5 Gio sur `noeud01`, 1,5 Gio sur `noeud02` et `noeud03`, 3,4 Gio sur `noeud04` : conforme sur les quatre nœuds. Avec la séance 3, chaque critère de FC2 a désormais une première valeur, mesurée sur le test court.
- Pertes de paquets du maître vers chaque nœud (`ping -c 3`, critère FC1 : 0 %) : 0 % vers les quatre nœuds.
- Disques : Seagate ST500DM002 sur les deux Dell, Western Digital WD5000AAKX sur les trois HP, maître compris, alors que le tableau 2 du cahier des charges (v5) indique un Seagate pour les HP.

**Incidents et solutions**

- **`nmcli` lancé sur les nœuds** : « sudo: nmcli: command not found » sur les quatre nœuds ; NetworkManager n'est installé que sur le maître, avec le bureau. Solution : adresses des nœuds dans `/etc/network/interfaces`.
- **Interface de `noeud02` éteinte au contrôle** : `cat /sys/class/net/enp3s0/speed` répond « Invalid argument ». L'interface est active, avec son adresse, après la configuration et le redémarrage.
- **Fautes de frappe, sans perte de mesure** : sur `noeud01`, `ls -d/sys/frimware/efi` et `lsblk -d -o NAME, MODEL` (mode de démarrage et disque non contrôlés, mais déjà connus) ; ailleurs `grep -m`, `cat cat`, `6h,`, et plusieurs noms d'utilisateur ou mots de passe mal saisis.

**Décisions**

- Pas de nouvelle demande de matériel : les mesures de débit se feront sur le switch 10/100 actuel, et la limite sera expliquée dans le rapport (indication de Dr Ines Abdeljaoued-Tej, rapportée le 10 novembre).

**Photos et questions** : 9 photos des écrans (contrôles des quatre nœuds, adresses des nœuds et test depuis le maître), envoyées à Claude pendant la séance et juste après ; déroulé et commandes préparés avec Claude juste avant le créneau.

**Fin de séance** : à 14 h 10. Aucune sauvegarde : pas de nouvelle donnée, en attendant le dépôt Git du maître.

**À faire à la séance suivante**

- [x] `/etc/hosts` identique sur les cinq postes, avec les noms `maitre` et `noeud01` à `noeud04`, puis `ping -c 3 noeud01` depuis le maître. Fait le 17 novembre (séance 5).
- [x] Sur le maître : rendre la disposition française du clavier permanente (`sudo localectl set-x11-keymap fr`), si ce n'est pas déjà fait. Fait le 17 novembre (séance 5), par un réglage de session plutôt que `localectl`, pour ne pas changer l'écran de connexion.
- [x] Vérifier si la clé Debian contient les paquets du dépôt local (commande de la séance 3) ; préparer le dépôt local hors séance. Vérifié le 17 novembre : seuls smartmontools et Git y sont ; le dépôt local reste à préparer (séance 5).
- [ ] Harmoniser les comptes ; créer le dépôt Git du projet sur le maître (`/srv/git`) et y verser ce journal et les relevés de chauffe.

---

## Séance 5 — mardi 17 novembre 2026

**Horaire** : de 13 h 30 à 14 h 20. Heures du maître, d'après le journal du script (`journal_seance5.txt`) : script lancé à 13 h 52 ; clavier à 13 h 52, noms des postes à 13 h 54, clé SSH de 13 h 55 à 13 h 56, nœuds de 13 h 56 à 13 h 57, relevés de 13 h 58 à 14 h, disque du maître à 14 h, bilan et copie à 14 h 01, arrêt des nœuds de 14 h 01 à 14 h 03.

**Présents** : Mazzez Mohamed Amine et Bacem Ben Hamad.

**Objectif** : piloter les quatre nœuds depuis le maître : noms des postes communs, connexion SSH par clé, état des disques ; premiers relevés du réseau. Toutes les commandes sont réunies dans un script, `seance5.sh`, lancé sur le maître depuis une clé USB.

**État des postes en fin de séance**

%% Tableau : État des postes le 17 novembre | 15 13 15 14 43 %%

| Poste | Démarre | Liaison | Disque (SMART) | Remarques |
|---|---|---|---|---|
| `maitre` (HP) | Oui | 100 Mbit/s | PASSED ; 522 h ; 32 °C | `/etc/hosts` commun ; clé SSH vers les quatre nœuds ; clavier français à l'ouverture de session ; smartmontools installé ; 1 431 paquets |
| `noeud01` (Dell) | Oui | 100 Mbit/s | PASSED ; 4 258 h ; 29 °C | `/etc/hosts` commun ; accès par clé depuis le maître (compte `amara`) ; smartmontools installé ; 316 paquets ; arrêté depuis le maître |
| `noeud02` (HP) | Oui | 100 Mbit/s | PASSED ; 13 579 h ; 31 °C | `/etc/hosts` commun ; accès par clé (compte `touati`) ; smartmontools installé ; 316 paquets ; arrêté depuis le maître |
| `noeud03` (HP) | Oui | 100 Mbit/s | PASSED ; 9 893 h ; 31 °C | `/etc/hosts` commun ; accès par clé (compte `maalla`) ; smartmontools installé ; 316 paquets ; arrêté depuis le maître |
| `noeud04` (Dell) | Oui | 100 Mbit/s | PASSED ; 1 118 h ; 30 °C | `/etc/hosts` commun ; accès par clé (compte `bhouri`) ; smartmontools installé ; 317 paquets ; arrêté depuis le maître |

**Travail réalisé**

- Préparation, avant la séance : script `seance5.sh` (un menu de huit étapes, chacune vérifiant son résultat), fiche de séance et paquet smartmontools 7.4-3 de Debian 13.7, dont l'empreinte a été vérifiée avec l'index signé de Debian. Le script a d'abord été essayé sur cinq postes Debian 13.7 simulés, avec des pannes volontaires. Les fichiers ont été copiés sur une clé USB (« sarra »), puis le script a été lancé sur le maître depuis un terminal ouvert dans la clé.
- Étape 1 : clavier français à chaque ouverture de session sur le maître (`~/.config/autostart/clavier-fr.desktop`) ; l'écran de connexion garde sa disposition.
- Étape 2 : `/etc/hosts` commun aux cinq postes, installé sur le maître (ancien fichier gardé sous `/etc/hosts.avant-seance5`) ; ping des quatre nœuds par leur nom.
- Étape 3 : clé SSH créée sur le maître (`~/.ssh/id_ed25519`) et installée sur les quatre nœuds ; comptes des nœuds déclarés dans `~/.ssh/config`, de sorte que `ssh noeud01` suffit. Chaque mot de passe a été accepté au premier essai.
- Étape 4 : depuis le maître, sur chaque nœud, avec un seul mot de passe par nœud pour `sudo` : même `/etc/hosts` (ancien fichier gardé), smartmontools installé, état du disque `/dev/sda` relevé ; chaque nœud joint le maître par son nom.
- Étape 5 : relevés de chauffe du 9 novembre copiés sur le maître (un par poste) ; inventaire et liste des paquets installés sur chaque poste ; latence (100 pings vers chaque nœud, en même temps) ; débit apparent par SSH, en attendant iperf3.
- Étape 6 : smartmontools installé sur le maître et état de son disque relevé.
- Étape 7 : bilan, puis 61 fichiers copiés sur la clé, dans le dossier `resultats_seance5`.
- Étape 8 : arrêt des quatre nœuds depuis le maître (`sudo poweroff` par SSH), vérifié par ping.

**Mesures**

- Pertes et latence du maître vers chaque nœud (`ping -c 100 -i 0.2`, vers les quatre nœuds en même temps ; critère FC1 : 0 % de pertes) : 0 % de pertes. Latence moyenne de 0,286 ms (`noeud01`), 0,290 ms (`noeud02`), 0,282 ms (`noeud03`) et 0,278 ms (`noeud04`) ; minimum 0,170 ms (`noeud04`), maximum 0,483 ms (`noeud03`).
- Débit apparent par SSH, de chaque nœud seul vers le maître (100 Mo ; critère FC1 : ≥ 90 Mbit/s, à confirmer avec iperf3) : 94,2 Mbit/s (`noeud01`), 94,1 Mbit/s (`noeud02`), 94,3 Mbit/s (`noeud03`) et 93,9 Mbit/s (`noeud04`).
- Débit des quatre nœuds vers le maître en même temps (50 Mo chacun) : 23,5 à 23,6 Mbit/s par nœud, 94,2 Mbit/s au total. La liaison du maître, à 100 Mbit/s, est partagée à parts égales entre les quatre nœuds.
- État des disques (`smartctl -i -H -A`) : « PASSED » sur les cinq postes ; aucun secteur réalloué, en attente ou illisible, aucune erreur CRC. Durée de marche : 522 h sur le maître, 4 258 h sur `noeud01`, 13 579 h sur `noeud02`, 9 893 h sur `noeud03`, 1 118 h sur `noeud04`. Température au repos : 29 à 32 °C.
- Détail des disques (`smartctl -x`) : Western Digital WD5000AAKX (micrologiciel 18.01H18) sur les trois HP, Seagate ST500DM002 (KC47) sur les deux Dell ; aucune erreur dans le journal d'erreurs des cinq disques ; 365 à 826 mises sous tension ; température la plus haute depuis la fabrication : 40 à 44 °C. Les compteurs bruts de lecture et de positionnement des deux Seagate sont élevés, comme d'habitude sur cette marque, mais leurs valeurs normalisées restent loin des seuils. Ces disques ont peu servi : le plus usé, celui de `noeud02`, totalise environ un an et demi de marche.
- Paquets installés : 1 431 sur le maître, avec le bureau Xfce ; 316 sur `noeud01`, `noeud02` et `noeud03`, aux mêmes versions ; 317 sur `noeud04`, qui a en plus dosfstools.
- Configuration relevée sur les cinq postes : Debian 13.7, noyau 6.12.107 ; liaison à 100 Mbit/s ; aucune source de paquets déclarée pour apt ; clavier du système en anglais britannique (`gb`) sur le maître, en français (`fr`, variante `latin9`) sur les nœuds.
- Horloges, comparées à celle du maître pendant les inventaires (13 h 58, à 1 s près) : `noeud01` avance d'environ 21 s, `noeud02` retarde d'environ 12 s, `noeud03` est à l'heure, `noeud04` avance d'environ 30 s ; plus de 40 s séparent donc `noeud02` et `noeud04`. Les heures notées à l'étape 4 donnent les mêmes écarts. Aucun poste n'est synchronisé (« System clock synchronized: no ») : il manque un serveur de temps.

**Incidents et solutions**

- Aucun : les huit étapes ont réussi au premier essai, sans faute de frappe ni mot de passe refusé.

**Décisions**

- Aucune nouvelle décision.

**Photos et questions** : 14 photos de l'écran du maître, de 13 h 52 à 14 h 04, envoyées à Claude juste après la séance. Script, fiche de séance et paquet smartmontools préparés avec Claude le matin. Le 18 novembre, dossier `resultats_seance5` envoyé à Claude : journal horodaté du script, inventaires, listes de paquets, relevés SMART complets et relevés de chauffe du 9 novembre, conformes aux valeurs de l'annexe du 15 novembre.

**Fin de séance** : à 14 h 20. Nœuds arrêtés depuis le maître à 14 h 03, puis menu fermé. Sauvegarde : résultats copiés sur la clé USB (dossier `resultats_seance5`, 61 fichiers).

**À faire à la séance suivante**

- [x] Préparer hors séance le dépôt local de logiciels (R et bibliothèques Python, Slurm, MUNGE, Ansible, chrony, serveur NFS, GNU Parallel, iperf3, stress-ng), à partir des listes de paquets relevées le 17 novembre ; aucune source de paquets n'étant déclarée sur les postes, le dépôt local sera leur seule source. Kit de téléchargement préparé et testé le 18 novembre : 176 paquets, 212 Mo ; installation hors ligne vérifiée sur un nœud simulé et, par simulation, sur le maître. Paquets téléchargés le 19 novembre, directement sur la clé « sarra » (dossier `kit_depot/depot`) : 176 sur 176, tous vérifiés, aucun échec. Kit mis à jour le 22 novembre : passage à Debian 13.8, sortie le 21 novembre, et ajout de JAGS, Dask, Jupyter Notebook et GNU Octave, proposés à Dr Ines Abdeljaoued-Tej le 19 novembre et retenus pour l'instant, sans réponse de sa part ; 426 paquets, 305 Mo. Le 22 novembre, sur la même clé, 260 paquets téléchargés et vérifiés, aucun échec ; les 10 anciennes versions remplacées par celles de Debian 13.8 sont rangées dans `kit_depot/anciens`.
- [x] Une fois le dépôt prêt : heure commune donnée par le maître (chrony), puis mesure du débit avec iperf3, pour confirmer les 94 Mbit/s. Fait le 23 novembre (séance 6) : écart restant inférieur à 0,01 ms ; 94,1 Mbit/s entre le maître et chaque nœud, 94,2 Mbit/s au total pour les quatre nœuds ensemble.
- [ ] Harmoniser les comptes ; créer le dépôt Git du projet sur le maître (`/srv/git`) et y verser ce journal et le dossier `resultats_seance5`.

---

## Séance 6 — lundi 23 novembre 2026

**Horaire** : de 13 h 42 (première photo) à 14 h 22 (menu fermé). Heures du maître, d'après le journal du script (`journal_seance6.txt`) : script lancé à 13 h 45 ; heure, dépôt et chrony du maître de 13 h 45 à 13 h 47 ; copie du dépôt vers les nœuds de 13 h 47 à 13 h 49 ; installation des nœuds lancée à 13 h 49 ; installation du maître de 13 h 50 à 13 h 55 ; coupure de courant sur `noeud02` et `noeud03` vers 13 h 50 ; reprise de 14 h 09 à 14 h 15 ; contrôle des logiciels à 14 h 15 ; heure commune à 14 h 17 ; iperf3 de 14 h 17 à 14 h 19 ; bilan et copie à 14 h 20 ; arrêt des nœuds à 14 h 21.

**Présents** : Mazzez Mohamed Amine et Sarra Ayadi.

**Objectif** : installer les logiciels du dépôt local sur les cinq postes, donner la même heure à tout le cluster (chrony), puis mesurer le débit du réseau avec iperf3 (FC1). Toutes les commandes sont réunies dans un script, `seance6.sh`, lancé sur le maître depuis la clé « sarra ».

**État des postes en fin de séance**

%% Tableau : État des postes le 23 novembre | 15 13 15 14 43 %%

| Poste | Démarre | Liaison | Disque (SMART) | Remarques |
|---|---|---|---|---|
| `maitre` (HP) | Oui | 100 Mbit/s | Non relevé | Dépôt local dans `/srv/depot`, seule source d'apt ; 1 697 paquets ; serveur de temps chrony (strate 10) ; heure corrigée de −5 s ; MUNGE actif ; Jupyter Notebook, Ansible, Git, GNU Parallel et serveur NFS installés |
| `noeud01` (Dell) | Oui | 100 Mbit/s | Non relevé | Copie du dépôt dans `/srv/depot` ; 601 paquets ; heure prise sur le maître (chrony) ; MUNGE actif ; arrêté depuis le maître |
| `noeud02` (HP) | Oui | 100 Mbit/s | Non relevé | Coupure de courant vers 13 h 50, pendant l'installation ; installation reprise, terminée à 14 h 15 ; 601 paquets, aux mêmes versions que `noeud01` ; heure prise sur le maître ; MUNGE actif ; arrêté depuis le maître |
| `noeud03` (HP) | Oui | 100 Mbit/s | Non relevé | Coupure de courant vers 13 h 50, pendant l'installation ; installation reprise, terminée à 14 h 15 ; 601 paquets, aux mêmes versions que `noeud01` ; heure prise sur le maître ; MUNGE actif ; arrêté depuis le maître |
| `noeud04` (Dell) | Oui | 100 Mbit/s | Non relevé | Copie du dépôt dans `/srv/depot` ; 602 paquets (dosfstools en plus) ; heure prise sur le maître ; MUNGE actif ; arrêté depuis le maître |

**Travail réalisé**

- Préparation, avant la séance : script `seance6.sh` (un menu de huit étapes, chacune vérifiant son résultat) et fiche de séance, préparés avec Claude le 22 novembre. Le script a d'abord été essayé sur cinq postes Debian 13 simulés, reliés par un réseau limité à 100 Mbit/s, avec des pannes volontaires : paquet abîmé sur la clé, nœud éteint, mot de passe refusé trois fois, installation coupée net à 30 %. Il a été copié sur la clé « sarra », à côté du dossier `kit_depot`.
- Étape 1 : heure du maître comparée à celle d'un téléphone et corrigée de −5 s ; dépôt copié de la clé dans `/srv/depot` (426 paquets), empreintes vérifiées, puis déclaré à apt (`/etc/apt/sources.list.d/depot.sources`) ; chrony installé sur le maître, à la place de `systemd-timesyncd`, et réglé en serveur de temps pour le réseau 172.20.0.0/24, sans source extérieure (`/etc/chrony/conf.d/cluster.conf`).
- Étape 2 : dépôt copié vers les quatre nœuds en même temps, puis vérifié sur chacun ; installation lancée sur chaque nœud, avec un mot de passe par nœud. Elle continue seule, en arrière-plan, et règle chrony à la fin pour prendre l'heure du maître (`/etc/chrony/sources.d/cluster.sources`).
- Étape 3 : installation sur le maître, pendant que les nœuds installaient ; une ligne d'avancement des cinq postes toutes les 20 s.
- Reprise après la coupure de `noeud02` et `noeud03` (voir les incidents) : étape 2 relancée à 14 h 09. `noeud01` et `noeud04` étaient déjà installés ; sur `noeud02` et `noeud03`, le dépôt de `/srv/depot` était intact, et l'installation a repris là où elle s'était arrêtée.
- Étape 4 : attente de la fin de `noeud02` et `noeud03`, puis contrôle des logiciels des cinq postes en même temps : paquets prévus ; R avec foreach, doParallel, future.apply et rjags, par un calcul sur deux processus ; Python avec numpy, scipy, pandas, scikit-learn, joblib et Dask, par un petit calcul Dask ; JAGS, Octave, Slurm, MUNGE, chrony, iperf3, stress-ng, lm-sensors, smartmontools et rsync ; sur le maître, en plus, `slurmctld`, le serveur NFS, Ansible, Git, GNU Parallel, Jupyter Notebook et ses noyaux Python et R ; sur les nœuds, `slurmd` et le client NFS.
- Étape 5 : écart de l'horloge de chaque nœud avec celle du maître, avant chrony (mesuré à l'étape 2) et après.
- Étape 6 : débit mesuré avec iperf3, 10 s par mesure : chaque nœud seul, du nœud vers le maître, puis du maître vers le nœud ; puis les quatre nœuds ensemble, dans les deux sens.
- Étape 7 : bilan, puis résultats copiés sur la clé, dans le dossier `resultats_seance6` (118 fichiers).
- Étape 8 : arrêt des quatre nœuds depuis le maître (`sudo poweroff` par SSH), vérifié.

**Mesures**

- Durée des installations (FC3) : maître de 13 h 50 min 26 s à 13 h 54 min 59 s, soit 4 min 33 s, avec 265 paquets installés et 2 mis à jour ; `noeud01` et `noeud04`, lancés à 13 h 49, environ 7 et 8 min, avec 286 paquets installés, 1 mis à jour et `systemd-timesyncd` retiré ; `noeud02` et `noeud03`, reprise lancée à 14 h 09, environ 6 min (fin entre 14 h 15 min 17 s et 14 h 15 min 37 s). Les heures de fin des nœuds viennent de leur propre horloge, réglée par chrony à la fin de l'installation : leurs durées sont connues à 40 s près. La fiche de séance prévoyait 5 à 15 min par poste.
- Paquets : 1 697 sur le maître ; 601 sur `noeud01`, `noeud02` et `noeud03`, aux mêmes versions ; 602 sur `noeud04`, qui a en plus dosfstools. Empreintes du dépôt vérifiées sur les cinq postes : aucun fichier abîmé, y compris sur `noeud02` et `noeud03` après la coupure.
- Logiciels : 21 contrôles sur 21 réussis sur le maître, 16 sur 16 sur chaque nœud. Versions : R 4.5.0 ; Python 3.13.5, scikit-learn 1.4.2 et Dask 2024.12.1 ; JAGS 4.3.2 ; Octave 9.4.0 ; Slurm 24.11.5 ; MUNGE 0.5.16 ; chrony 4.6.1 ; iperf3 3.18 ; stress-ng 0.19.02 ; lm-sensors 3.6.2 ; smartmontools 7.4 ; rsync 3.5.0 ; sur le maître, Ansible (ansible-core 2.19.11), Git 2.47.3, GNU Parallel 20240222, Jupyter Notebook 6.4.13 et serveur NFS 2.8.3. Services chrony et MUNGE actifs sur les cinq postes.
- Heure : le maître avait 5 s d'avance sur le téléphone (heure réglée le 9 novembre). Avant chrony, écart de chaque nœud avec le maître (mesuré par SSH, à 0,04 s près) : +30,27 s (`noeud01`), −8,35 s (`noeud02`), +6,07 s (`noeud03`), +40,74 s (`noeud04`), soit 49 s entre `noeud02` et `noeud04`. Après chrony, les quatre nœuds sont synchronisés sur le maître, qui sert sa propre horloge (strate 10) ; écart restant estimé par chrony : 0,000 à 0,006 ms ; contrôle par SSH : +0,01 à +0,03 s, dans la précision de cette mesure. Depuis le 17 novembre, l'écart de chaque nœud avec le maître, avant sa correction, a changé de 1 à 6 s : les horloges dérivent d'une seconde par jour au plus, d'où l'utilité de chrony.
- Débit iperf3 (10 s par mesure ; critère FC1 : ≥ 90 Mbit/s entre deux postes) : 94,1 Mbit/s entre le maître et chaque nœud, dans les deux sens, soit 8 mesures sur 8 : FC1 atteint. Quatre nœuds ensemble vers le maître : 94,2 Mbit/s au total, 23,5 à 23,6 Mbit/s par nœud ; maître vers les quatre nœuds ensemble : 94,2 Mbit/s au total, 23,5 à 23,7 Mbit/s par nœud. La liaison du maître, à 100 Mbit/s, est partagée à parts égales, comme l'avait montré le débit apparent par SSH le 17 novembre.
- Retransmissions TCP relevées par iperf3 (paquets perdus puis renvoyés) : aucune pour sept des huit mesures seules, mais 745 de `noeud04` vers le maître, sans baisse du débit ; nœuds ensemble vers le maître : 0 à 28 par nœud ; maître vers les nœuds ensemble : 425 à 450 par nœud, ce qui est attendu quand la liaison du maître est saturée.

**Incidents et solutions**

- **Coupure de courant sur `noeud02` et `noeud03`, vers 13 h 50**, pendant leur installation : à 13 h 50 min 27 s, ils en étaient à 11 % et 10 % ; à 13 h 50 min 58 s, ils ne répondaient plus ; à 13 h 51 min 21 s, ils répondaient de nouveau, installation arrêtée. Cause probable : les multiprises (non confirmé). Solution : étape 2 relancée à 14 h 09. Le dépôt des deux nœuds était intact ; dpkg a d'abord terminé l'installation des paquets copiés avant la coupure (66 sur `noeud02`, 58 sur `noeud03`), puis apt a installé les autres (219 et 227). Les deux nœuds ont fini à 14 h 15, ont réussi tous les contrôles et ont les mêmes paquets que `noeud01`. Pour aller plus vite sur ces disques, l'installation n'attendait pas l'écriture de chaque fichier sur le disque (option `--force-unsafe-io` de dpkg) : un fichier écrit dans les secondes avant la coupure a pu rester vide. À vérifier à la prochaine séance avec `sudo dpkg --verify`.
- **Retransmissions de `noeud04` vers le maître** (voir les mesures) : 745 en 10 s, sans baisse du débit ; aucune pour les autres nœuds. À mesurer de nouveau ; si elles reviennent, changer de câble ou de port du switch.

**Décisions**

- Aucune nouvelle décision. JAGS, Dask, Jupyter Notebook et GNU Octave ont été installés comme prévu le 22 novembre, toujours sans réponse de Dr Ines Abdeljaoued-Tej.

**Photos et questions** : une vingtaine de photos de l'écran du maître, de 13 h 42 à 14 h 22, envoyées à Claude pendant la séance ; après la coupure, conduite à tenir convenue avec Claude vers 14 h 05 : relancer l'étape 2, qui ne reprend que `noeud02` et `noeud03`. Script et fiche de séance préparés avec Claude le 22 novembre. Le soir même, dossier `resultats_seance6` envoyé à Claude : journal horodaté du script, bilan, états et journaux d'installation des cinq postes, listes de paquets, contrôles des logiciels, relevés d'heure et mesures iperf3.

**Fin de séance** : nœuds arrêtés depuis le maître à 14 h 21, puis menu fermé à 14 h 22 et maître arrêté avec `sudo poweroff`. Sauvegarde : résultats copiés sur la clé USB (dossier `resultats_seance6`, 118 fichiers).

**À faire à la séance suivante**

- [x] Sur `noeud02` et `noeud03` : vérifier les fichiers installés (`sudo dpkg --verify`), à cause de la coupure ; réinstaller depuis le dépôt local les paquets signalés (`sudo apt-get install --reinstall …`). Fait le 24 novembre (séance 7) : aucun fichier abîmé, rien à réinstaller.
- [ ] Vérifier les multiprises qui alimentent `noeud02` et `noeud03`, ou les brancher sur une autre prise.
- [x] Refaire la mesure iperf3 de `noeud04` vers le maître (745 retransmissions TCP). Fait le 24 novembre (séance 7) : trois mesures à 94,1 Mbit/s, sans retransmission.
- [x] Harmoniser les comptes : mêmes comptes et mêmes UID sur les cinq postes, administration réservée à l'équipe. Fait le 24 novembre (séance 7) : un seul compte, `achour` (1000:1000), sur les cinq postes, seul administrateur.
- [x] Créer le dépôt Git du projet sur le maître (`/srv/git`) et y verser ce journal et les dossiers `resultats_seance5` et `resultats_seance6`. Fait le 24 novembre (séance 7) : `/srv/git/cluster-calcul-essai.git`, 23 commits.
- [ ] Clé MUNGE commune aux cinq postes, puis configuration de Slurm ; partage NFS de `/home`, et de `/srv/depot` en lecture seule.

---

## Séance 7 — mardi 24 novembre 2026

**Horaire** : de 13 h 20 à 14 h. Sessions ouvertes sur les écrans des quatre nœuds à 13 h 20, comme à chaque séance. Heures du maître, d'après le journal du script (`journal_seance7.txt`) : script lancé à 13 h 31 ; vérification de `noeud03` de 13 h 33 à 13 h 34 ; premier essai des comptes de 13 h 35 à 13 h 38, sans effet ; dépôt Git à 13 h 39 ; script quitté à 13 h 40, puis relancé à 13 h 47 ; vérification de `noeud02` de 13 h 47 à 13 h 49 ; compte `achour` sur les quatre nœuds et contrôle des comptes à 13 h 50 ; iperf3 à 13 h 51 ; administration réservée à `achour` à 13 h 52 ; bilan et copie à 13 h 53 ; arrêt des nœuds à 13 h 57 ; menu fermé à 13 h 58.

**Présents** : Mazzez Mohamed Amine, Bacem Ben Hamad et Sarra Ayadi.

**Objectif** : vérifier les fichiers installés sur `noeud02` et `noeud03` après la coupure du 23 novembre, et réinstaller depuis le dépôt local ce qui serait abîmé ; le même compte, avec le même numéro (UID), sur les cinq postes, et l'administration réservée à l'équipe ; le dépôt Git du projet sur le maître ; une nouvelle mesure iperf3 de `noeud04` vers le maître. Toutes les commandes sont réunies dans un script, `seance7.sh`, lancé sur le maître depuis la clé « sarra ».

**État des postes en fin de séance**

%% Tableau : État des postes le 24 novembre | 15 13 15 14 43 %%

| Poste | Démarre | Liaison | Disque (SMART) | Remarques |
|---|---|---|---|---|
| `maitre` (HP) | Oui | 100 Mbit/s | Non relevé | Compte `achour` (1000:1000), seul administrateur ; root verrouillé ; dépôt Git du projet, `/srv/git/cluster-calcul-essai.git` (23 commits) ; `ssh noeud01` à `ssh noeud04` entrent avec `achour` (`~/.ssh/config`) |
| `noeud01` (Dell) | Oui | 100 Mbit/s | Non relevé | `achour` (1000:1000), seul administrateur, entre par la clé du maître ; `amara` passé à 1001:1001, sans `sudo`, garde sa clé et son mot de passe ; root verrouillé ; arrêté depuis le maître |
| `noeud02` (HP) | Oui | Non relevée | Non relevé | `dpkg --verify` : aucun fichier abîmé ; `achour` (1000:1000), seul administrateur ; `touati` passé à 1001:1001, sans `sudo` ; root verrouillé ; arrêté depuis le maître |
| `noeud03` (HP) | Oui | Non relevée | Non relevé | `dpkg --verify` : aucun fichier abîmé ; sans réponse à 13 h 35 et 13 h 39 (câble) ; `achour` (1000:1000), seul administrateur ; `maalla` passé à 1001:1001, sans `sudo` ; root verrouillé ; arrêté depuis le maître |
| `noeud04` (Dell) | Oui | 100 Mbit/s | Non relevé | iperf3 vers le maître : 94,1 Mbit/s sans retransmission, trois fois ; carte sans erreur ; `achour` (1000:1000), seul administrateur ; `bhouri` passé à 1001:1001, sans `sudo` ; root verrouillé ; arrêté depuis le maître |

**Travail réalisé**

- Préparation, avant la séance : script `seance7.sh` (un menu de sept étapes, plus l'arrêt des nœuds ; chaque étape vérifie son résultat et peut être relancée) et fiche de séance, préparés avec Claude les 23 et 24 novembre. Le script a d'abord été essayé sur les cinq postes simulés, dans l'état laissé par la séance 6, avec des pannes volontaires : fichiers abîmés par une coupure, nœud éteint, mot de passe refusé, étape relancée deux fois. Le labo n'ayant pas Internet, le dépôt GitHub du projet a été copié sur la clé « sarra » sous la forme d'un seul fichier (`cluster-calcul-essai.bundle`, créé sur le Mac avec `git bundle`), à côté du script et de ce journal.
- Étape 1 : `sudo dpkg --verify` sur `noeud02` et `noeud03`, lancé depuis le maître : chaque nœud relit tous ses fichiers installés et les compare aux empreintes gardées par dpkg. Le script était prêt à réinstaller depuis le dépôt local les paquets signalés, sans l'option `--force-unsafe-io` : il n'y a rien eu à réinstaller.
- Étape 2 : compte `achour` créé sur les quatre nœuds, avec le numéro 1000 et le groupe 1000 comme sur le maître, le même mot de passe et la clé SSH du maître ; une fois les sessions fermées, 3 à 4 s par nœud. Le compte d'installation de chaque nœud (`amara`, `touati`, `maalla`, `bhouri`) passe au numéro 1001 (groupe 1001) et garde sa clé et son mot de passe : l'accès du maître aux nœuds n'a jamais été coupé. Dans `~/.ssh/config` du maître, `ssh noeud01` entre désormais avec `achour` (ancien fichier gardé sous `~/.ssh/config.avant-seance7`).
- Étape 3 : contrôle des comptes sur les cinq postes : numéro, groupe, `sudo`, mot de passe et entrée par clé.
- Étape 4 : dépôt Git du projet créé sur le maître, `/srv/git/cluster-calcul-essai.git`, à partir de la copie du dépôt GitHub (22 commits). Ce journal et les dossiers `resultats_seance5` (61 fichiers) et `resultats_seance6` (118 fichiers) y ont été ajoutés en un commit, dans `documents/` et `resultats/` : `fe2d4e3`, « Séance 7 : journal de bord et résultats des séances 5 et 6 », auteur « Équipe cluster ESSAI ». Dépôt vérifié (`git fsck`) : aucune erreur. Un fichier de retour, `cluster-calcul-essai_maitre.bundle`, a été copié sur la clé, pour reporter ce commit sur GitHub depuis le Mac.
- Étape 5 : débit de `noeud04` vers le maître (iperf3, 10 s par mesure) : une mesure de `noeud01` pour comparer, puis trois de `noeud04` ; vitesse, duplex et compteurs d'erreurs des cartes du maître et de `noeud04`, avant et après. Aucun câble ni port n'avait été changé depuis le 23 novembre.
- Étape 6 : administration réservée à `achour` : sur chaque nœud, `achour` a d'abord utilisé `sudo` avec son mot de passe ; ensuite seulement, le compte d'installation a été retiré du groupe `sudo`, sans perdre sa clé ni son mot de passe.
- Étape 7 : bilan, puis 91 fichiers copiés sur la clé, dans le dossier `resultats_seance7`.
- Arrêt des quatre nœuds depuis le maître (`sudo poweroff` par SSH, avec `achour`), vérifié.
- Relance du script à 13 h 47 (voir les incidents) : les étapes déjà réussies n'ont rien refait (vérification de `noeud03` gardée, dépôt Git inchangé) ; étapes 1 à 7 terminées à 13 h 53.

**Mesures**

- Fichiers installés (`sudo dpkg --verify`, après la coupure du 23 novembre) : vérifiés en 1 min 06 s sur `noeud02` et 1 min 02 s sur `noeud03`, plus vite que les 2 à 6 min prévues ; aucun fichier abîmé, vide ou absent, aucun paquet resté à moitié installé : la coupure n'a laissé aucune trace dans les fichiers installés.
- Comptes (contrôle de l'étape 3, sur les cinq postes) : `achour` a le numéro 1000 et le groupe 1000 partout, et il est le seul à porter ce numéro ; mot de passe utilisable et clé du maître sur chaque nœud ; groupe `sudo` réduit à `achour` (au début de la séance : le compte d'installation seul, sur chaque nœud) ; comptes d'installation à 1001:1001 ; root verrouillé sur les cinq postes (aucun mot de passe utilisable).
- Débit iperf3 vers le maître (10 s par mesure ; critère FC1 : ≥ 90 Mbit/s) : `noeud04`, 94,1 Mbit/s et aucune retransmission, trois fois (745 retransmissions le 23 novembre) ; `noeud01`, mesuré juste avant pour comparer, 94,1 Mbit/s et 84 retransmissions, toutes dans la dernière seconde, sans baisse du débit. Fenêtre d'envoi de TCP (données envoyées sans attendre de réponse) : jusqu'à 122 Kio pour `noeud01`, 52 Kio au plus pour `noeud04`.
- Cartes réseau (`/sys/class/net`, avant et après les mesures) : maître (`enp3s0`) et `noeud04` (`enp2s0`) à 100 Mbit/s en full duplex (envoi et réception en même temps) ; aucune erreur pendant les mesures : en réception sur le maître, 0 erreur, dont 0 erreur CRC (trame abîmée en route), et 0 paquet perdu ; en envoi sur `noeud04`, 0 erreur et 0 collision.
- Les retransmissions changent donc de nœud d'une mesure à l'autre, sans erreur sur les cartes ni baisse du débit : ce n'est pas un défaut du câble ou du port de `noeud04`. Cause probable : TCP envoie de plus en plus vite jusqu'à remplir la file d'attente de la liaison, puis perd quelques paquets et les renvoie, ce qui est normal sur une liaison pleine (non confirmé).

**Incidents et solutions**

- **Mot de passe de `touati` refusé sur `noeud02`** (étape 1, 13 h 32) : « noeud02 : vérification non lancée ». Faute de frappe. Solution : étape 1 relancée à 13 h 47, mot de passe accepté ; la vérification de `noeud03`, déjà faite, n'a pas été refaite.
- **`noeud03` sans réponse** à 13 h 35 (étape 2 : « noeud03 ne répond pas ») et à 13 h 39 (étape 3 : « pas de réponse par SSH »), alors qu'il avait répondu à l'étape 1, de 13 h 33 à 13 h 34. Cause : un problème de câble. Solution : câble réglé avant la relance de 13 h 47 ; `noeud03` a ensuite répondu à toutes les étapes.
- **Comptes inchangés sur `noeud01`, `noeud02` et `noeud04`** (étape 2, premier essai, 13 h 38) : « rien n'a changé : une session reste ouverte avec amara (systemd(887) (sd-pam)(889) bash(896)) », de même avec `touati` et `bhouri`. Cause : les sessions ouvertes à 13 h 20 sur les écrans des nœuds ; le numéro d'un compte ne peut changer que si aucun programme de ce compte ne tourne, et le script, après deux minutes d'attente, abandonne sans rien modifier : l'accès du maître est resté intact. L'étape 3, lancée ensuite, montrait bien `achour` absent des nœuds (elle affiche « absent:, », un défaut d'affichage sans conséquence). Solution : script quitté à 13 h 40, `exit` sur l'écran de chaque nœud, puis script relancé à 13 h 47 ; étape 2 réussie sur les quatre nœuds à 13 h 50.
- **Mots de passe ressaisis, sans conséquence** : celui d'`achour` sur le maître (deux fois au premier essai de l'étape 2, une fois au second) et sur `noeud03`, à l'arrêt des nœuds.

**Décisions**

Prises par Mazzez Mohamed Amine en préparant la séance :

- Un seul compte pour l'équipe, `achour` (le compte du maître, numéro 1000), sur les cinq postes, au lieu de comptes nominatifs, un par membre.
- Les comptes d'installation (`amara`, `touati`, `maalla`, `bhouri`) restent à côté, sans droits d'administration, avec leur clé et leur mot de passe ; ils passent au numéro 1001.
- Le dépôt Git du maître part d'une copie du dépôt GitHub (fichier `git bundle` sur la clé), pour garder le même historique ; les commits faits sur le maître reviennent sur GitHub par le même chemin, depuis le Mac.
- Plus d'option `--force-unsafe-io` dans les installations : elles sont plus lentes, mais une coupure ne peut plus laisser de fichier vide.

**Photos et questions** : 26 photos envoyées à Claude pendant la séance et juste après : écran du maître pendant le premier essai et après la relance, écrans des quatre nœuds après la fermeture des sessions, puis arrêt des nœuds et menu fermé à 13 h 58. Entre les deux essais, conduite à tenir convenue avec Claude : fermer les sessions des nœuds (`exit`), puis relancer le script. Avant la séance : fichier `git bundle` créé sur le Mac et vérifié (`git bundle verify`), empreinte du script contrôlée sur la clé (`shasum`). Après la séance, dossier `resultats_seance7` envoyé à Claude : journal horodaté du script, bilan, états des nœuds, contrôles des comptes, mesures iperf3, compteurs des cartes réseau et contenu du dépôt Git.

**Fin de séance** : étapes 1 à 7 réussies à 13 h 53 ; nœuds arrêtés depuis le maître à 13 h 57 (arrêt vérifié), menu fermé à 13 h 58 ; fin de la séance à 14 h. Sauvegarde : résultats copiés sur la clé USB (dossier `resultats_seance7`, 91 fichiers), dont le fichier `git/cluster-calcul-essai_maitre.bundle`, à reporter sur GitHub.

**À faire à la séance suivante**

- [x] Sur le Mac : reporter sur GitHub le commit du maître (`fe2d4e3`) : `git pull` depuis `resultats_seance7/git/cluster-calcul-essai_maitre.bundle`, puis `git push` (commandes de la fiche de séance) ; puis verser dans le dépôt ce journal mis à jour et le dossier `resultats_seance7`. Fait le 25 novembre : commit du maître récupéré sans fusion, puis commits de la séance 6 (`0897bb9` : script et fiche) et de la séance 7 (`d1b2e17` : ce journal, script, fiche, simulateur de postes et 90 fichiers de résultats), tous envoyés sur GitHub.
- [ ] Clé MUNGE commune aux cinq postes, puis configuration de Slurm.
- [ ] Partage NFS de `/home`, et de `/srv/depot` en lecture seule. Avant de partager `/home`, vérifier que `~/.ssh/authorized_keys` du compte `achour` du maître contient la clé du maître : les nœuds liront ensuite ce fichier-là.
- [ ] Comptes d'installation : leurs dossiers, avec leurs clés, seront cachés par le partage de `/home`. Les déplacer hors de `/home`, ou supprimer ces comptes, une fois l'accès d'`achour` vérifié.
- [ ] Ne plus ouvrir de session sur les écrans des nœuds en début de séance : tout se fait depuis le maître. Sinon, taper `exit` sur chaque écran avant de lancer le script.
- [ ] Vérifier les multiprises qui alimentent `noeud02` et `noeud03` (reporté de la séance 6), et le câble de `noeud03`.
- [ ] Retransmissions TCP : les relever de nouveau pour les quatre nœuds à la prochaine mesure de débit ; changer de câble ou de port seulement si un même nœud en a souvent, ou si sa carte compte des erreurs.
- [ ] Mettre à jour le cahier des charges (v6, § 7 et § 9) et le prototype conceptuel (§ 8) : un seul compte, `achour`, créé par un script et non par Ansible, au lieu de comptes nominatifs.

---

## Lundi 30 novembre et mardi 1er décembre 2026 — pas de séance

Pas de séance le lundi 30 novembre ni le mardi 1er décembre. Dr Ines Abdeljaoued-Tej a accordé une séance de rattrapage, le jeudi 3 décembre, de 14 h à 18 h (séance 8). Le travail prévu à la fin de la séance 7 (liste « À faire » ci-dessus) passe à cette séance.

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
