# Cluster de calcul distribué à l'ESSAI — Cahier des charges du prototype

> **Projet de recherche** mené sous la supervision de Mme Ines Abdeljaoued-Tej
> **Équipe** : Mazzez Mohamed Amine, Bacem Ben Hamad, Sarra Ayadi
> Document de travail · réunion du 30 septembre 2026

---

## En bref

- **L'objet** : construire et étudier, du 7 octobre au 9 décembre 2026, un prototype de cluster de calcul distribué sur 11 postes de TP existants.
- **La demande** : 11 postes réservés au projet dans une même salle (4 dès le 7 octobre, 7 de plus dès le 14 octobre), l'autorisation d'y installer Linux, et le prêt d'un switch, de câbles réseau et, si nécessaire, d'un disque externe.
- **Le coût pour l'école** : aucun. Le switch, les câbles et le disque externe sont prêtés sur le stock de l'école et lui sont rendus en fin de projet.
- **Les garanties** : réseau isolé, postes restaurables à tout moment, aucune modification matérielle, travail supervisé et documenté.
- **Le résultat** : un rapport de recherche le 9 décembre, puis la restitution des postes dans leur état d'origine, sauf décision contraire de l'école.

---

## 1. Contexte et objet

L'ESSAI est une école spécialisée en statistique et en analyse de l'information. La simulation et l'apprentissage automatique occupent une place croissante dans les TP, les projets de fin d'études et les activités des clubs. Ces calculs se font aujourd'hui sur des ordinateurs portables personnels ou sur des services en ligne gratuits.

Le projet étudie une question : **des postes de TP existants, reliés par un réseau dédié, peuvent-ils former un cluster de calcul stable et utile pour ces calculs ?** Il est mené comme un projet de recherche par une équipe de trois étudiants, sous la supervision de Mme Ines Abdeljaoued-Tej.

Ce cahier des charges fixe les objectifs, les exigences, les moyens demandés à l'école, l'organisation et le calendrier du prototype. La solution technique est décrite dans le document « Prototype conceptuel », remis avec celui-ci.

---

## 2. Objectifs mesurables

Chaque axe de la recherche a un objectif chiffré. Ces seuils servent de référence : un seuil non atteint est aussi un résultat, mesuré et expliqué dans le rapport.

%% Tableau : Objectifs mesurables | 7 15 34 25 19 %%

| Réf. | Axe | Indicateur | Cible | Échéance |
|---|---|---|---|---|
| O1 | Réseau | Débit entre deux postes (iperf3) ; paquets perdus (ping) ; débit de tous les nœuds vers le maître en même temps | ≥ 900 Mbit/s ; 0 % ; valeur mesurée | 14 oct. (4 postes) ; 4 nov. (11 postes) |
| O2 | Stabilité | Postes en service ; plantages ; température du processeur sous charge ; mémoire libre des nœuds au repos | ≥ 10 sur 11 ; aucun ; < 80 °C ; ≥ 1,3 Gio | Du 14 oct. au 25 nov. |
| O3 | Déploiement | Postes installés par séance ; durée de réinstallation d'un nœud par un volontaire | 4 le 7 oct., 7 le 14 oct. ; ≤ 45 min | 7 et 14 oct. ; 11 nov. |
| O4 | Performance | Efficacité parallèle d'une simulation de Monte Carlo en R, de 1 à 10 nœuds | ≥ 80 % | 4 et 11 nov. |
| O5 | Usage | Utilisateurs extérieurs à l'équipe ayant lancé un vrai calcul | ≥ 3 | 18 et 25 nov. |

L'efficacité parallèle rapporte le gain de vitesse au nombre de nœuds : une efficacité de 80 % sur 10 nœuds signifie que le calcul s'exécute au moins 8 fois plus vite que sur un seul nœud.

---

## 3. Périmètre

**Inclus**

- la construction d'un cluster de 11 postes existants (1 maître et 10 nœuds de calcul), reliés par un réseau dédié ;
- l'installation et la configuration des logiciels, tous libres et gratuits ;
- les mesures prévues au § 2, dont l'accueil de quelques utilisateurs pilotes ;
- la documentation, le rapport de recherche et la restauration des postes.

**Exclus**

- toute modification matérielle des postes ;
- tout raccordement permanent au réseau de l'école ou à Internet ;
- tout accès à distance ;
- le traitement de données personnelles ;
- l'apprentissage profond et, plus généralement, le calcul sur carte graphique.

---

## 4. Exigences

Toutes les exigences sont obligatoires, sauf mention « souhaitable ». Le prototype conceptuel décrit la solution retenue pour chacune.

### Exigences fonctionnelles

%% Tableau : Exigences fonctionnelles | 10 90 %%

| Réf. | Exigence |
|---|---|
| EF-01 | Lancer, depuis le poste maître, un calcul R ou Python réparti sur un nombre de nœuds choisi, de 1 à 10 |
| EF-02 | Offrir un espace de travail partagé, accessible depuis tous les nœuds |
| EF-03 | Limiter la mémoire de chaque tâche : une tâche trop gourmande est arrêtée sans bloquer le nœud |
| EF-04 | Attribuer un compte nominatif à chaque utilisateur |
| EF-05 | Fournir des modèles de scripts R et Python et un guide d'utilisation court |
| EF-06 | Relever automatiquement la charge, la mémoire, la température et l'état des disques de chaque poste |
| EF-07 | Gérer une file d'attente entre plusieurs utilisateurs avec l'ordonnanceur Slurm (souhaitable) |

### Exigences techniques et de sécurité

%% Tableau : Exigences techniques et de sécurité | 10 90 %%

| Réf. | Exigence |
|---|---|
| ET-01 | Système Linux stable : Debian 13, ou Ubuntu Server LTS si le service informatique le préfère ; versions figées pendant les mesures |
| ET-02 | Nœuds de calcul sans interface graphique ; interface légère sur le maître, lancée à la demande |
| ET-03 | Réseau isolé : aucun lien permanent avec le réseau de l'école ni avec Internet |
| ET-04 | Adresses fixes, sans serveur DHCP, dans une plage distincte de celles du réseau de l'école |
| ET-05 | Connexions entre postes par SSH avec clé uniquement ; droits d'administration réservés à l'équipe |
| ET-06 | Aucun accès à distance ; aucun service accessible depuis l'extérieur du cluster |
| ET-07 | Installation automatisée ; réinstallation d'un nœud en moins de 45 minutes |
| ET-08 | Image de chaque disque enregistrée et vérifiée avant toute installation ; restauration possible à tout moment |

---

## 5. Moyens demandés et coût pour l'école

%% Tableau : Moyens demandés à l'école | 27 14 11 48 %%

| Moyen | Quantité | Dès le | Précisions |
|---|---|---|---|
| Postes de TP, de préférence tous du modèle HP 280 G1 MT, avec écran et clavier | 4 (1 maître et 3 nœuds) | 7 oct. | Réservés au projet, dans une même salle, de préférence peu utilisée pour les TP |
| Postes supplémentaires, du même modèle | 7 nœuds | 14 oct. | Dans la même salle que les 4 premiers |
| Autorisation d'effacer les disques et d'installer Linux | 11 postes | 7 oct. | Après sauvegarde d'une image de chaque disque |
| Switch Gigabit 16 ports | 1 | 7 oct. | Prêt sur le stock de l'école |
| Câbles réseau RJ45, catégorie 5e ou 6, de 2 à 3 m | 12 | 7 oct. | Prêt sur le stock de l'école |
| Disque dur externe USB | 1, si nécessaire | 7 oct. | Prêt sur le stock de l'école (500 Go au moins), pour les images de sauvegarde ; inutile si le service informatique dispose d'une image de référence des postes |
| Accès à la salle | Le mercredi | 7 oct. | Jusqu'au 9 déc., à des horaires fixés selon la disponibilité de la superviseure ; postes réservés aussi pendant les semaines de devoirs surveillés |
| Wattmètre à prise | 1 | 4 nov. | Facultatif, en prêt : sans wattmètre, la consommation électrique est estimée |

**Moyens apportés par l'équipe** : les clés USB (installation et dépôt local de logiciels), les ordinateurs portables utilisés pour la préparation, et tous les logiciels, libres et gratuits (Debian, R, Python, Slurm, Ansible, Clonezilla).

**Coût pour l'école** : aucun. Le switch, les câbles et le disque externe sont prêtés sur le stock de l'école et rendus en fin de projet. Les postes ne sont allumés que pendant les séances, sauf tests d'endurance convenus avec l'administration : leur consommation électrique reste comparable à celle d'un TP.

---

## 6. Organisation et responsabilités

%% Tableau : Rôles et responsabilités | 33 67 %%

| Acteur | Rôle |
|---|---|
| Mme Ines Abdeljaoued-Tej, superviseure | Encadrement scientifique ; supervision des séances ; validation de chaque étape |
| L'équipe : Mazzez Mohamed Amine (interlocuteur), Bacem Ben Hamad, Sarra Ayadi | Préparation, installation et administration du prototype ; mesures ; documentation ; restauration des postes |
| L'administration | Attribution des postes, de la salle et des moyens ; accord pour les tests d'endurance |
| Le service informatique | Validations techniques ponctuelles (§ 10) ; aucune intervention régulière n'est demandée |

Les séances ont lieu le mercredi, sous la supervision de Mme Abdeljaoued-Tej, à des horaires fixés selon sa disponibilité. Il n'y a pas de séance les 21 et 28 octobre, semaines de devoirs surveillés : le projet compte 8 séances.

---

## 7. Calendrier et livrables

%% Tableau : Calendrier et jalons | 17 57 26 %%

| Date | Étape | Jalon |
|---|---|---|
| 30 sept. | Présentation du projet ; décisions sur les moyens | Moyens attribués |
| Du 1er au 6 oct. | Préparation sur machines virtuelles : installation automatisée, dépôt local de logiciels, programmes de mesure | Installation testée |
| 7 oct. | Inventaire, sauvegarde et installation des 4 premiers postes ; réseau dédié | 4 postes en service |
| 14 oct. | Sauvegarde et installation des 7 postes suivants ; premières mesures réseau | 11 postes en service |
| 21 et 28 oct. | Semaines de devoirs surveillés : pas de séance ; les postes restent réservés | — |
| 4 et 11 nov. | Mesures : réseau à 11 postes, performances, endurance, réinstallation | Point d'étape |
| 18 et 25 nov. | Utilisateurs pilotes ; Slurm si le calendrier le permet | Fin du travail technique |
| 2 déc. | Analyse des mesures et rédaction ; séance de marge | — |
| 9 déc. | Remise du rapport de recherche à la superviseure | Rapport remis |
| Après le 9 déc. | Restauration des postes et retour du matériel prêté, à une date convenue avec l'administration, sauf décision contraire de l'école | Postes restitués |

**Livrables**

- le prototype en service jusqu'au 9 décembre ;
- la documentation : guide d'installation, guide d'utilisation et configurations versionnées ;
- le journal de bord de chaque séance ;
- un point d'étape d'une page après la séance du 11 novembre, adressé à la superviseure, à l'administration et au service informatique ;
- le rapport de recherche, remis à la superviseure le 9 décembre, dont une synthèse est communiquée à l'administration et au service informatique.

---

## 8. Engagements de l'équipe et règles d'usage

**Engagements de l'équipe**

- Un inventaire des postes est établi à leur remise et à leur restitution : numéro de série, état général, état des disques.
- Aucune modification matérielle : aucun boîtier n'est ouvert.
- Les postes réservés, le switch et les câbles sont étiquetés ; les câbles portent la mention « Réseau isolé — ne pas raccorder au réseau de l'école ».
- Toute panne est signalée au service informatique ; l'équipe n'entreprend aucune réparation.
- Les images de sauvegarde restent à l'école, sur le disque externe, remis au service informatique en fin de projet ; leur contenu n'est ni consulté ni copié.
- Les postes sont éteints en dehors des séances, sauf tests d'endurance convenus avec l'administration.
- La configuration est documentée et versionnée ; un journal de bord est tenu à chaque séance.

**Règles d'usage du prototype**

- Utilisation sur place, pendant les séances supervisées uniquement.
- Un compte nominatif par utilisateur ; les droits d'administration restent à l'équipe.
- Données simulées ou publiques uniquement ; aucune donnée personnelle.
- Aucun logiciel installé par les utilisateurs : les ajouts passent par l'équipe.
- Usage réservé aux calculs du projet.

---

## 9. Risques et mesures de prévention

%% Tableau : Risques et mesures de prévention | 34 66 %%

| Risque | Mesure de prévention |
|---|---|
| Retard dans l'attribution des postes | Préparation complète sur machines virtuelles ; calendrier décalé d'autant, sans changer les étapes |
| Postes de modèles ou de mémoire différents | Inventaire le 7 octobre ; mesures comparatives sur des postes identiques |
| Panne d'un poste ancien (disque, alimentation) | État des disques contrôlé à la remise ; le prototype fonctionne avec un nœud de moins ; panne signalée au service informatique |
| Branchement par erreur sur le réseau de l'école | Adresses fixes, sans serveur DHCP ; switch et câbles étiquetés |
| Utilisation des postes réservés par d'autres personnes | Postes étiquetés ; salle fermée en dehors des séances, si possible |
| Perte de données présentes sur les postes | Image de chaque disque enregistrée et vérifiée avant tout effacement |
| Retard sur le calendrier | Travail technique terminé le 25 novembre ; séance de marge le 2 décembre |

---

%% saut de page %%

## 10. Décisions attendues

Pour démarrer le 7 octobre, le projet a besoin des décisions suivantes. Celles prévues pour le 30 septembre peuvent être prises dès la réunion.

### Auprès de l'administration

%% Tableau : Décisions attendues de l'administration | 7 75 18 %%

| N° | Décision | Pour le |
|---|---|---|
| 1 | Attribution de 4 postes (1 maître et 3 nœuds), puis de 7 postes supplémentaires, dans une même salle | 7 oct. ; 14 oct. |
| 2 | Choix de la salle et accès le mercredi, du 7 octobre au 9 décembre | 7 oct. |
| 3 | Autorisation d'effacer les disques des postes attribués et d'y installer Linux après sauvegarde, avec l'avis du service informatique | 7 oct. |
| 4 | Prêt du switch, des câbles et, si nécessaire, du disque externe, sur le stock de l'école | 7 oct. |
| 5 | Accord pour laisser les postes allumés une nuit, lors d'un test d'endurance (facultatif) | 11 nov. |

### Auprès du service informatique

%% Tableau : Décisions attendues du service informatique | 7 75 18 %%

| N° | Décision | Pour le |
|---|---|---|
| 6 | Système : Debian 13 ou Ubuntu Server LTS | 30 sept. |
| 7 | Un contact au service informatique pour la durée du projet | 30 sept. |
| 8 | Image de référence des postes (copie du système servant à les réinstaller), si elle existe | 7 oct. |
