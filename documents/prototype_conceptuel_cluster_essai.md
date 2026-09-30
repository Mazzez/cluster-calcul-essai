# Cluster de calcul distribué à l'ESSAI — Prototype conceptuel

> **Projet de recherche** mené sous la supervision de Mme Ines Abdeljaoued-Tej
> **Équipe** : Mazzez Mohamed Amine, Bacem Ben Hamad, Sarra Ayadi
> Document de travail · réunion du 30 septembre 2026

---

## En bref

- **Le principe** : relier des postes de TP existants par un réseau dédié, pour qu'ils exécutent ensemble des calculs statistiques et d'apprentissage automatique.
- **Le fonctionnement** : un poste « maître » reçoit les calculs et les répartit entre les autres postes, les « nœuds de calcul », puis il rassemble les résultats.
- **La taille** : 4 postes à partir du 7 octobre (1 maître et 3 nœuds), puis 11 postes à partir du 14 octobre (1 maître et 10 nœuds).
- **L'isolement** : le cluster a son propre réseau, sans lien permanent avec celui de l'école ni avec Internet, et chaque poste peut retrouver son état d'origine à tout moment.
- **Les logiciels** : tous libres et gratuits.
- **La recherche** : mesurer la stabilité des postes, les performances du réseau, le gain de temps de calcul et la facilité d'utilisation.

---

## 1. Question de recherche

> Des postes de TP existants, reliés par un réseau dédié, peuvent-ils former un cluster de calcul stable et utile pour les calculs pratiqués à l'ESSAI ?

| Axe | Question mesurable |
|---|---|
| Stabilité | Les postes supportent-ils une charge de calcul prolongée, sans plantage ni surchauffe ? |
| Réseau | Quel est le débit réel entre les postes, et vers le maître quand tous les nœuds lui envoient des données en même temps ? |
| Performance | Quel gain de temps obtient-on en passant de 1 à 10 nœuds ? |
| Déploiement | Combien de temps faut-il pour installer, réinstaller ou restaurer un poste ? |
| Usage | Un étudiant ou un enseignant extérieur à l'équipe peut-il lancer un vrai calcul à l'aide d'un guide court ? |

---

## 2. Les calculs visés

Le prototype vise les calculs **faits de tâches indépendantes** : chaque nœud traite sa part sans échanger avec les autres pendant le calcul. C'est le cas de nombreux calculs pratiqués à l'école :

- les simulations de Monte Carlo et les études de simulation ;
- le bootstrap et les autres méthodes de rééchantillonnage ;
- la validation croisée et la recherche d'hyperparamètres en apprentissage automatique.

Ces calculs sollicitent peu le réseau, ce qui permet un bon rendement sur des postes modestes.

**Hors du périmètre du prototype** : l'apprentissage profond, faute de carte graphique adaptée ; les calculs qui échangent sans cesse des données entre machines ; les données trop volumineuses pour la mémoire d'un seul nœud.

---

## 3. Architecture

```mermaid
flowchart TB
    ECOLE["Réseau de l'école<br/>aucun lien permanent avec le cluster"]
    subgraph CLUSTER["Réseau dédié du cluster"]
        M["Poste maître<br/>répartition des calculs<br/>espace partagé<br/>dépôt de logiciels<br/>supervision"]
        SW["Switch Gigabit 16 ports"]
        N1["Nœuds 1 à 3<br/>à partir du 7 octobre"]
        N2["Nœuds 4 à 10<br/>à partir du 14 octobre"]
        M --- SW
        SW --- N1
        SW --- N2
    end
    ECOLE ~~~ CLUSTER
    classDef externe stroke-dasharray: 6 4
    class ECOLE externe
```

| Élément | Nombre | Rôle |
|---|---|---|
| Poste maître | 1 | Point d'entrée des utilisateurs : il répartit les calculs et rassemble les résultats. Il héberge l'espace de travail partagé, le dépôt local de logiciels, l'heure de référence et la supervision. Il ne calcule pas. |
| Nœuds de calcul | 3, puis 10 | Ils exécutent les calculs, sans interface graphique, pour réserver toute leur mémoire au calcul. |
| Switch Gigabit 16 ports | 1 | Il relie les postes du cluster entre eux, à l'écart du réseau de l'école. |

### Les postes

Relevé effectué sur un poste HP 280 G1 MT d'une salle de TP :

| Composant | Valeur | Conséquence pour le prototype |
|---|---|---|
| Processeur | Intel Core i3-4160 : 2 cœurs, 4 threads, 3,6 GHz | 20 cœurs de calcul avec 10 nœuds |
| Mémoire vive | 2 Go, dont 1,77 Gio utilisables | Environ 1,3 Gio libres par nœud avec un système allégé. La mémoire ne s'additionne pas d'un poste à l'autre : chaque tâche doit tenir dans celle d'un seul nœud |
| Disque | Disque dur de 500 Go à 7 200 tr/min, âgé d'une dizaine d'années | Lent : aucun nœud ne doit utiliser de swap sur ce disque. État des disques contrôlé (SMART) au début et à la fin du projet |
| Réseau | Carte Gigabit | Le poste relevé n'était connecté qu'à 100 Mbit/s : câbles et switch à contrôler |
| Carte graphique | Intel HD 4400 intégrée | Non utilisée pour le calcul |

> **À vérifier à l'inventaire du 7 octobre** : les postes attribués sont-ils tous de ce modèle, avec la même mémoire ?

---

## 4. Le trajet d'un calcul

```mermaid
sequenceDiagram
    actor U as Utilisateur
    participant M as Poste maître
    participant N as Nœuds de calcul
    U->>M: dépose son script et choisit le nombre de nœuds
    M->>N: répartit les tâches
    N->>N: calculent, chacun dans sa limite de mémoire
    N-->>M: renvoient leurs résultats
    M-->>U: rassemble les résultats dans son espace de travail
```

L'utilisateur part d'un modèle de script fourni, en R ou en Python. Chaque tâche s'exécute dans une limite de mémoire : une tâche trop gourmande est arrêtée au lieu de bloquer le nœud.

Deux modes de distribution sont introduits l'un après l'autre :

| Mode | Principe | Usage | Quand |
|---|---|---|---|
| Distribution directe | Les tâches sont envoyées aux nœuds par SSH : depuis R (packages `parallel` et `future`) ou, pour tout autre programme, Python compris, avec GNU Parallel | Un utilisateur à la fois ; mesures de performance | Dès l'installation |
| File d'attente | Un ordonnanceur, Slurm, reçoit les calculs de plusieurs utilisateurs et leur attribue les nœuds à tour de rôle | Plusieurs utilisateurs ; l'outil standard des centres de calcul | À partir de mi-novembre, si le calendrier le permet |

---

## 5. Organisation logicielle

| Couche | Poste maître | Nœuds de calcul |
|---|---|---|
| Système | Debian 13, avec un bureau léger (XFCE) lancé à la demande | Debian 13, sans interface graphique |
| Services communs | Espace de travail partagé (NFS), heure de référence (chrony), dépôt local de logiciels, supervision | Accès à l'espace partagé, synchronisation de l'heure, relevés automatiques |
| Calcul | Lancement et répartition des calculs ; contrôleur Slurm | R et Python ; exécution des tâches Slurm |
| Administration | Configuration automatisée (Ansible), dépôt Git, journal de bord | Configurés depuis le maître, jamais à la main |

**Principaux choix**

| Choix | Raison |
|---|---|
| Debian 13, versions figées pendant les mesures | Système stable et léger, adapté à 2 Go de mémoire ; mesures comparables d'une séance à l'autre |
| Isolement complet, logiciels apportés sur disque | Aucun lien avec le réseau de l'école ; les mêmes versions sur tous les postes |
| Interface graphique sur le maître seulement, en version légère | Avec GNOME, 1,1 Gio sont déjà occupés au repos sur ces postes |
| Calculs à tâches indépendantes | Peu d'échanges sur le réseau, donc un bon rendement sur ce matériel |
| Distribution directe d'abord, Slurm ensuite | Obtenir des mesures tôt, puis passer à l'outil standard |
| Configuration automatisée (Ansible) | Des postes configurés à l'identique et réinstallables à la demande |
| Limite de mémoire par tâche, pas de swap sur le disque dur | Un poste qui swappe sur ce disque devient inutilisable |

Ubuntu Server LTS reste possible si le service informatique préfère rester sur Ubuntu, déjà installé sur les postes.

---

## 6. Réseau et sécurité

- **Isolement complet** : le cluster n'a aucun lien permanent avec le réseau de l'école ni avec Internet. Son switch ne relie que les postes du cluster.
- **Logiciels** : ils sont réunis à l'avance, sur des machines virtuelles, dans un dépôt local copié sur un disque externe puis installé sur le maître. Tous les postes s'installent à partir de ce dépôt, avec les mêmes versions.
- **Exception** : si un logiciel manque, le maître seul peut être débranché du cluster et raccordé au réseau de l'école le temps de le télécharger, pendant un créneau convenu avec le service informatique.
- **Adressage** : adresses fixes, sans serveur DHCP, dans une plage distincte de celles de l'école. Même branché par erreur sur une prise de l'école, le cluster ne distribuerait aucune adresse. Le switch et les câbles sont étiquetés pour éviter ce type d'erreur.
- **Accès** : utilisation sur place, depuis le poste maître ; aucun accès à distance.
- **Échanges de fichiers** : scripts et résultats entrent et sortent par clé USB, sur le poste maître uniquement.
- **Connexions entre les postes** : SSH par clé uniquement, sans connexion par mot de passe ; comptes nominatifs ; droits d'administration réservés à l'équipe.
- **Données** : uniquement des données simulées ou publiques ; aucune donnée personnelle.

---

## 7. Installation, restauration et exploitation

- **Aucune modification matérielle** : aucun boîtier n'est ouvert.
- **Sauvegarde préalable** : avant toute installation, l'image de chaque disque est enregistrée sur un disque externe (Clonezilla). Si le service informatique dispose d'une image de référence des postes, elle peut suffire.
- **Installation automatisée** : une clé USB lance une installation sans intervention, puis le maître configure chaque poste avec Ansible, à partir de son dépôt local. Plusieurs postes s'installent en parallèle.
- **Réinstallation d'un nœud** : moins de 45 minutes, en suivant le guide.
- **Restauration** : tout poste retrouve son état d'origine à partir de son image, à tout moment.
- **Supervision** : relevés automatiques de la charge, de la mémoire, de la température et de l'état des disques ; journal de bord à chaque séance.
- **Énergie** : les postes sont éteints entre deux séances, sauf pour les tests d'endurance programmés avec l'accord de l'école. La consommation électrique est mesurée.
- **Traçabilité** : scripts, configurations et documentation sont versionnés dans un dépôt Git.

---

## 8. Protocole de mesure

| Axe | Méthode |
|---|---|
| Réseau | Débit mesuré avec iperf3 entre deux postes, puis de tous les nœuds vers le maître en même temps ; pertes et latence |
| Stabilité | Charge prolongée (stress-ng) ; relevés de température (lm-sensors), de mémoire libre et de l'état des disques (SMART) ; plantages consignés au journal |
| Performance | Une même simulation de Monte Carlo en R, exécutée sur 1, 2, 4, 6, 8 et 10 nœuds, cinq fois chacune : accélération et efficacité parallèle. Le nombre de processus par nœud (2 ou 4) est d'abord testé sur un seul poste. Second cas : la validation croisée d'un modèle d'apprentissage automatique |
| Déploiement | Durée d'installation par poste ; durée de réinstallation d'un nœud par un volontaire |
| Usage | Utilisateurs pilotes : temps de prise en main, temps de calcul gagné, difficultés rencontrées |

---

## 9. Construction par étapes

Calendrier prévisionnel, sous réserve de l'attribution des postes. Les séances ont lieu le mercredi, sous la supervision de Mme Abdeljaoued-Tej, à des horaires fixés selon sa disponibilité.

| Étape | Date | Contenu |
|---|---|---|
| Préparation | 1er → 6 oct. | Maquette sur machines virtuelles : installation automatisée, configuration, dépôt local de logiciels, programmes de mesure |
| Socle | 7 oct. | Inventaire, sauvegarde des disques, installation des 4 premiers postes, réseau dédié |
| Extension | 14 oct. | Sauvegarde et installation des 7 postes suivants, premières mesures réseau |
| — | 21 et 28 oct. | Semaines de devoirs surveillés : pas de séance |
| Mesures | 4 et 11 nov. | Réseau à 11 postes, performances, endurance, réinstallation |
| Utilisateurs pilotes | 18 et 25 nov. | Calculs lancés par des utilisateurs extérieurs à l'équipe ; Slurm si le calendrier le permet |
| Rapport | 2 et 9 déc. | Analyse et rédaction ; remise du rapport de recherche à la superviseure le 9 décembre |

---

## 10. Points à valider avec le service informatique

1. Le système : Debian 13 ou Ubuntu Server LTS.
2. L'existence d'une image de référence des postes, c'est-à-dire la copie du système qui sert à les réinstaller : elle dispenserait de sauvegarder chaque disque.
