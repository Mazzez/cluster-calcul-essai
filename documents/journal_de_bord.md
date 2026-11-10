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
| 3 | 9 nov. | Contrôles des cinq postes sur le switch du cluster ; premier test de stabilité : 15 min de charge sans plantage ni ralentissement thermique, 68 °C au plus ; liaison à 100 Mbit/s sur les cinq postes, le switch prêté étant un modèle 10/100 ; heure et fuseau corrigés sur le maître, à corriger sur les nœuds |
| 4 | 10 nov. | Fuseau horaire corrigé et contrôles complétés sur les quatre nœuds ; adresses fixes 172.20.0.1 et 172.20.0.11 à 172.20.0.14 ; 0 % de pertes au ping du maître vers chaque nœud |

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
- [ ] Relever sur chaque poste la vitesse de liaison sur le switch du cluster, l'état du disque (SMART) et son modèle (`lsblk -d -o NAME,MODEL`), ainsi que la mémoire utilisable des Dell. Fait les 9 et 10 novembre (séances 3 et 4), sauf SMART, en attente de smartmontools.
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
- [ ] Sur le maître : rendre la disposition française du clavier permanente (`sudo dpkg-reconfigure keyboard-configuration`).
- [x] Compléter les contrôles absents des photos : mode de démarrage, processeur, mémoire disponible, liaison, adresse et SSH de `noeud01`, `noeud02` et `noeud03`, modèle du disque des deux HP ; mode de démarrage et processeur de `noeud04`. Fait le 10 novembre (séance 4).
- [ ] Vérifier si la clé Debian contient les paquets du dépôt local : la brancher sur le maître et l'ouvrir dans le gestionnaire de fichiers, qui la monte sous `/media`, puis `ls /media/*/*/pool/main/*/ | grep -xE 'smartmontools|stress-ng|iperf3|chrony|nfs-utils|parallel|ansible|munge|slurm-wlm|r-base'` ; chaque nom affiché est sur la clé, les autres sont à télécharger hors séance.
- [ ] Adresses fixes : 172.20.0.1 pour le maître, 172.20.0.11 à 172.20.0.14 pour les nœuds ; `/etc/hosts` identique sur tous les postes. Adresses fixes faites le 10 novembre (séance 4) ; `/etc/hosts` reste à faire.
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

- [ ] `/etc/hosts` identique sur les cinq postes, avec les noms `maitre` et `noeud01` à `noeud04`, puis `ping -c 3 noeud01` depuis le maître.
- [ ] Sur le maître : rendre la disposition française du clavier permanente (`sudo localectl set-x11-keymap fr`), si ce n'est pas déjà fait.
- [ ] Vérifier si la clé Debian contient les paquets du dépôt local (commande de la séance 3) ; préparer le dépôt local hors séance.
- [ ] Harmoniser les comptes ; créer le dépôt Git du projet sur le maître (`/srv/git`) et y verser ce journal et les relevés de chauffe.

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
