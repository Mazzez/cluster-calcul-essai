# Cluster de calcul distribué à l'ESSAI — Cahier des charges du prototype

> **Projet de recherche** mené sous la supervision de Dr Ines Abdeljaoued-Tej
> **Équipe** : Mazzez Mohamed Amine, Bacem Ben Hamad, Sarra Ayadi
> Version révisée le 6 octobre 2026, après l'attribution de quatre postes de deux modèles

---

## En bref

- **L'objet** : construire et étudier un prototype de cluster de calcul distribué au labo 5.
- **L'accord** : obtenu de l'école le 30 septembre, il porte sur quatre postes de TP réservés au projet, l'installation de Linux et le prêt d'un switch, de câbles réseau et, si nécessaire, d'un disque externe.
- **Les garanties** : réseau isolé, postes restaurables à tout moment, aucune modification matérielle, travail supervisé et documenté.
- **Le résultat** : le 9 décembre, un rapport de recherche et le cahier des charges d'un cluster de calcul distribué plus puissant ; puis la restitution des postes dans leur état d'origine, sauf décision contraire de l'école.

---

## 1. Contexte et objet

L'ESSAI est une école spécialisée en statistique et en analyse de l'information. La simulation et l'apprentissage automatique occupent une place croissante dans les TP, les projets de fin d'études et les activités des clubs. Ces calculs se font aujourd'hui sur des ordinateurs portables personnels ou sur des services en ligne gratuits.

Le projet étudie une question : **Des postes existants, reliés par un réseau dédié, peuvent-ils former un cluster de calcul stable et utile pour ces calculs ?** Pour répondre à cette question, ce projet est mené par une équipe de trois étudiants, sous la supervision de Dr Ines Abdeljaoued-Tej. Ses résultats serviront à établir le cahier des charges d'un cluster de calcul distribué plus puissant.

Il s'agit de fixer les objectifs, les exigences, les moyens mis à disposition par l'école et l'organisation du prototype. La solution technique et le calendrier sont décrits dans le document « Prototype conceptuel », remis avec celui-ci.

---

## 2. Objectifs mesurables

Chaque axe de la recherche a un objectif chiffré. Ces seuils servent de référence : un seuil non atteint est aussi un résultat, mesuré et expliqué dans le rapport.

Le cluster compte quatre postes de deux modèles : un HP 280 G1 MT comme maître et trois nœuds de calcul, les deux Dell OptiPlex 3020 et l'autre HP (§ 5).

%% Tableau : Objectifs mesurables | 8 16 46 30 %%

| Réf. | Axe | Indicateur | Cible |
|---|---|---|---|
| O1 | Réseau | Débit entre deux postes (iperf3) ; paquets perdus (ping) ; débit de tous les nœuds vers le maître en même temps | ≥ 900 Mbit/s ; 0 % ; valeur mesurée |
| O2 | Stabilité | Postes en service ; plantages ; température du processeur sous charge ; mémoire libre des nœuds au repos | ≥ 3 sur 4 ; aucun ; < 80 °C ; ≥ 3 Gio par Dell et ≥ 1,3 Gio par HP |
| O3 | Déploiement | Postes installés ; durée de réinstallation d'un nœud par un volontaire | Tous, au plus tard le 14 oct. ; ≤ 45 min |
| O4 | Performance | Efficacité parallèle d'une simulation de Monte Carlo, de 1 à 3 nœuds ; durée de cette simulation sur chaque modèle de poste | ≥ 80 % ; valeur mesurée |

Les nœuds de calcul n'ont pas tous la même puissance. L'efficacité parallèle compare donc la vitesse du cluster à la somme des vitesses de ses nœuds, chacun mesuré seul sur la même simulation :

$$E = \frac{1/T_{\text{cluster}}}{\sum_i 1/T_i}$$

où $T_i$ est la durée de la simulation sur le nœud $i$ seul et $T_{\text{cluster}}$ sa durée sur les nœuds réunis, la somme portant sur les nœuds utilisés. Par exemple, si un Dell seul met 16 minutes et le HP seul 24 minutes, les trois nœuds réunis mettraient 6 minutes dans le cas idéal ; une efficacité de 80 % correspond à 7 min 30 s au plus. Avec des nœuds identiques, $E$ est simplement le gain de vitesse divisé par le nombre de nœuds.

---

## 3. Périmètre

**Inclus**

- la construction d'un cluster de 4 postes (1 maître et 3 nœuds de calcul), reliés par un réseau dédié ;
- l'installation et la configuration des logiciels, tous libres et gratuits ;
- les mesures prévues au § 2, dont la comparaison des deux modèles de postes et l'accueil de quelques utilisateurs pilotes ;
- la documentation, le rapport de recherche, la restauration des postes et le cahier des charges d'un cluster de calcul distribué plus puissant.

**Exclus**

- toute modification matérielle des postes ;
- le traitement de données personnelles ;
- l'apprentissage profond et, plus généralement, le calcul sur carte graphique.

---

## 4. Exigences

Toutes les exigences sont obligatoires, sauf mention « souhaitable ». Le prototype conceptuel décrit la solution retenue pour chacune.

### Exigences fonctionnelles

%% Tableau : Exigences fonctionnelles | 10 90 %%

| Réf. | Exigence |
|---|---|
| EF-01 | Lancer, depuis le poste maître, un calcul R ou Python réparti sur un nombre de nœuds choisi, de 1 à 3, en tenant compte de la puissance de chaque nœud |
| EF-02 | Offrir un espace de travail partagé, accessible depuis tous les nœuds |
| EF-03 | Limiter la mémoire de chaque tâche, selon le modèle du nœud : une tâche trop gourmande est arrêtée sans bloquer le nœud |
| EF-04 | Fournir des modèles de scripts R et Python et un guide d'utilisation court |
| EF-05 | Gérer une file d'attente entre plusieurs utilisateurs avec l'ordonnanceur Slurm (souhaitable) |

### Exigences techniques et de sécurité

%% Tableau : Exigences techniques et de sécurité | 10 90 %%

| Réf. | Exigence |
|---|---|
| ET-01 | Système Linux stable, choisi par l'équipe : Debian 13, pour les raisons données dans le prototype conceptuel ; versions figées pendant les mesures |
| ET-02 | Nœuds de calcul sans interface graphique ; interface légère sur le maître, lancée à la demande |
| ET-03 | Réseau isolé : aucun lien permanent avec le réseau de l'école ni avec Internet |
| ET-04 | Adresses fixes, sans serveur DHCP, dans une plage distincte de celles du réseau de l'école |
| ET-05 | Connexions entre postes par SSH avec clé uniquement ; droits d'administration réservés à l'équipe |
| ET-06 | Aucun accès à distance ; aucun service accessible depuis l'extérieur du cluster |
| ET-07 | Installation automatisée ; réinstallation d'un nœud en moins de 45 minutes |
| ET-08 | Image de chaque disque enregistrée et vérifiée avant toute installation, avec le mode de démarrage d'origine du poste ; restauration possible à tout moment |

---

## 5. Moyens mis à disposition

%% Tableau : Moyens mis à disposition par l'école | 27 14 11 48 %%

| Moyen | Quantité | Dès le | Précisions |
|---|---|---|---|
| Postes de TP, avec un écran et un clavier | 4 (1 maître et 3 nœuds) | 7 oct. | Réservés au projet et installés au labo 5 : 2 Dell OptiPlex 3020 (Core i5-4570, 4 Go) et 2 HP 280 G1 MT (Core i3-4160, 2 Go) |
| Switch Gigabit 16 ports | 1 | 7 oct. | Prêt sur le stock de l'école |
| Câbles réseau RJ45, catégorie 5e ou 6, de 2 à 3 m | 5 | 7 oct. | Prêt sur le stock de l'école ; un par poste, plus un de réserve |
| Disque dur externe USB | 1, si nécessaire | 7 oct. | Prêt sur le stock de l'école (500 Go au moins), pour les images de sauvegarde ; inutile si le service informatique dispose d'une image de référence des postes |

**Moyens apportés par l'équipe** : les clés USB (installation et dépôt local de logiciels), les ordinateurs portables utilisés pour la préparation, et tous les logiciels, libres et gratuits (Debian, R, Python, Slurm, Ansible, Clonezilla).

**Coût pour l'école** : le switch, les câbles et le disque externe sont prêtés sur le stock de l'école et rendus en fin de projet. Les postes ne sont allumés que pendant les séances, sauf tests d'endurance convenus avec l'administration : leur consommation électrique reste comparable à celle d'un TP.

---

## 6. Organisation et responsabilités

%% Tableau : Rôles et responsabilités | 33 67 %%

| Acteur | Rôle |
|---|---|
| Dr Ines Abdeljaoued-Tej, superviseure | Encadrement scientifique ; supervision des séances ; validation de chaque étape |
| L'équipe : Mazzez Mohamed Amine, Bacem Ben Hamad, Sarra Ayadi | Préparation, installation et administration du prototype ; mesures ; documentation ; restauration des postes |
| Mme Mariem Ghazouani | Attribution des postes, de la salle et des moyens ; accord pour les tests d'endurance |

Les séances ont lieu le mercredi matin au labo 5, sous la supervision de Dr Abdeljaoued-Tej.

---

## 7. Les livrables

**Les livrables sont les suivants :**

- le prototype en service ;
- la documentation : guide d'installation, guide d'utilisation et configurations versionnées ;
- le journal de bord de chaque séance ;
- un point d'étape d'une page, adressé à la superviseure, à l'administration et au service informatique ;
- le rapport de recherche, remis à la superviseure le 9 décembre ;
- le cahier des charges d'un cluster de calcul distribué plus puissant, communiqué avec une synthèse du rapport au conseil scientifique de l'ESSAI.

---

## 8. Risques et mesures de prévention

%% Tableau : Risques et mesures de prévention | 34 66 %%

| Risque | Mesure de prévention |
|---|---|
| Retard dans l'attribution des postes | Préparation complète sur machines virtuelles ; calendrier décalé d'autant, sans changer les étapes |
| Postes de deux modèles, de puissance et de mémoire différentes | Tâches réparties selon la puissance de chaque nœud ; efficacité rapportée à la capacité des nœuds (§ 2) ; comparaison des deux modèles exploitée pour le cahier des charges d'un cluster plus puissant |
| Liaison réseau limitée à 100 Mbit/s, constatée sur un HP | Câbles de catégorie 5e ou 6 et switch Gigabit ; vitesse de liaison contrôlée sur chaque poste ; maître choisi parmi les HP reliés à 1 Gbit/s |
| Panne d'un poste ancien (disque, alimentation) | État des disques contrôlé à la remise ; le prototype fonctionne avec un nœud de moins ; panne signalée au service informatique |
| Perte de données présentes sur les postes | Image de chaque disque enregistrée et vérifiée avant tout effacement |
| Retard sur le calendrier | Travail technique terminé le 25 novembre ; séance de marge le 2 décembre |

---

%% place 26 %%

## 9. État des décisions

Le projet a reçu l'accord de l'école le 30 septembre 2026. Le tableau fait le point sur les décisions présentées lors de cette réunion.

%% Tableau : État des décisions | 7 58 35 %%

| N° | Décision | État |
|---|---|---|
| 1 | Attribution de postes de TP réservés au projet | Accordée : quatre postes, 2 Dell et 2 HP, remis le 7 oct. |
| 2 | Autorisation d'effacer les disques des postes attribués et d'y installer Linux, après sauvegarde | Accordée |
| 3 | Prêt du switch, des câbles et, si nécessaire, du disque externe, sur le stock de l'école | Accordé |
| 4 | Postes allumés une nuit lors d'un test d'endurance (facultatif) | À demander avant le 11 nov. |
| 5 | Choix du système d'exploitation | Laissé à l'équipe : Debian 13, justifié dans le prototype conceptuel |
| 6 | Contact avec le service informatique | Assuré en cas de besoin |

---

## 10. Conclusion

Ce prototype permettra d'établir, mesures à l'appui, si des postes existants, reliés par un réseau dédié, peuvent former un cluster de calcul stable et utile. Il sera mené au labo 5 du 7 octobre au 9 décembre 2026, sans dépense pour l'école, sur un réseau isolé et avec des postes restaurables à tout moment.

Ses résultats serviront de base au cahier des charges d'un cluster de calcul distribué plus puissant : les besoins en mémoire, en réseau et en puissance de calcul y seront précisés à partir de mesures faites à l'école, sur les calculs qui y sont pratiqués ; la comparaison des deux modèles de postes du prototype éclairera le choix du matériel. Ce cahier des charges sera communiqué au conseil scientifique de l'ESSAI avec une synthèse du rapport de recherche.
