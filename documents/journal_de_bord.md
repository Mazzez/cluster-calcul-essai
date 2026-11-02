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
| — | 4 nov. | Pas de séance : le mercredi matin est occupé par des cours en période 2 ; séances désormais le lundi et le mardi, pendant la pause déjeuner |
| 2 | *à compléter* | Prévue : installation du maître |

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

- [ ] Installer Debian 13.7 sur le maître, en mode UEFI : partition EFI de 512 Mo, `/` de 100 Go, `/home` sur le reste ; bureau Xfce, serveur SSH et utilitaires usuels ; nom `maitre`, adresse 172.20.0.1.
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
