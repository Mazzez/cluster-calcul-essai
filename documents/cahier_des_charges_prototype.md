# Cluster de calcul distribué à l'ESSAI — Cahier des charges du prototype

> **Projet de recherche** mené sous la supervision de Dr Ines Abdeljaoued-Tej
> **Équipe** : Mazzez Mohamed Amine, Bacem Ben Hamad, Sarra Ayadi
> Version révisée le 16 novembre 2026, qui tient compte du switch prêté, limité à 100 Mbit/s, et des relevés des 9 et 10 novembre

---

## 1. Introduction

L'ESSAI est une école spécialisée en statistique et en analyse de l'information. La simulation et l'apprentissage automatique occupent une place croissante dans ses TP, ses projets de fin d'études et les activités de ses clubs. Ces calculs se font aujourd'hui sur des ordinateurs portables personnels ou sur des services en ligne gratuits.

Le projet étudie une question : *des postes de TP existants, reliés par un réseau dédié, peuvent-ils former un cluster de calcul stable et utile pour les calculs pratiqués à l'ESSAI ?* Pour y répondre, l'équipe construit un prototype au labo 5, depuis le 7 octobre 2026, et le soumet à des mesures. Ces mesures serviront à établir le cahier des charges d'un cluster de calcul distribué plus puissant, qui sera communiqué au conseil scientifique de l'ESSAI avec une synthèse du rapport de recherche.

L'école a donné son accord le 30 septembre 2026. Il porte sur cinq postes de TP réservés au projet, de deux modèles (2 Dell OptiPlex 3020 et 3 HP 280 G1 MT), sur l'installation de Linux et sur le prêt d'un switch, de câbles réseau et, si nécessaire, d'un disque externe, pris sur le stock de l'école et rendus en fin de projet. Le switch prêté, un D-Link DES-1008A à 8 ports, limite chaque liaison à 100 Mbit/s : le prototype est construit et mesuré avec lui.

Le document suit la démarche d'un cahier des charges fonctionnel (norme NF EN 16271) : il exprime le besoin et ses critères de vérification (§ 2 et 3), puis décrit l'existant et la solution retenue (§ 4 à 8).

## 2. Expression du besoin

**Calculs visés.** Le prototype vise les calculs faits de tâches indépendantes, que chaque nœud traite sans échanger avec les autres : les simulations de Monte Carlo et les études de simulation ; le bootstrap et les autres méthodes de rééchantillonnage ; la validation croisée et la recherche d'hyperparamètres en apprentissage automatique. Ces calculs sollicitent peu le réseau et se découpent en un grand nombre de petites tâches. Sont hors du périmètre : l'apprentissage profond, faute de carte graphique adaptée ; les calculs qui échangent sans cesse des données entre machines ; les données trop volumineuses pour la mémoire d'un seul nœud.

**Exigences.** Le tableau 1 énonce les fonctions attendues du prototype (FS) et les contraintes qu'il doit respecter (FC). Pour chacune, il fixe un critère d'appréciation, le niveau visé et sa flexibilité, de F0 (impératif) à F3 (très négociable). Un niveau non atteint reste un résultat de la recherche : il est mesuré et expliqué dans le rapport.

%% Tableau : Exigences du prototype | 7 31 32 22 8 %%

| Réf. | Exigence | Critère d'appréciation | Niveau | Flex. |
|---|---|---|---|---|
| FS1 | Lancer depuis le maître un calcul R ou Python réparti sur 1 à 4 nœuds, selon la puissance de chacun | Efficacité parallèle $E$ d'une simulation de Monte Carlo (§ 3) ; durée de cette simulation sur chaque modèle | ≥ 80 % ; valeur mesurée | F1 |
| FS2 | Offrir un espace de travail partagé | Mêmes fichiers et mêmes droits sur chaque nœud | Tous les nœuds | F0 |
| FS3 | Limiter la mémoire de chaque tâche, selon le modèle du nœud | Sort d'une tâche qui dépasse sa limite | Arrêtée, sans bloquer le nœud | F0 |
| FS4 | Fournir des modèles de scripts R et Python et un guide d'utilisation court | Prise en main par les utilisateurs pilotes ; temps de calcul gagné | Valeur mesurée | F2 |
| FS5 | Gérer une file d'attente entre plusieurs utilisateurs (Slurm) | Calculs de plusieurs utilisateurs exécutés à tour de rôle | Si le calendrier le permet | F3 |
| FC1 | Relier les postes par un réseau dédié, sans lien permanent avec celui de l'école ni avec Internet | Débit entre deux postes ; paquets perdus ; débit de tous les nœuds vers le maître en même temps | ≥ 90 Mbit/s ; 0 % ; valeur mesurée | F1 |
| FC2 | Rester stable sous charge prolongée | Postes en service ; plantages ; température du processeur sous charge ; mémoire libre des nœuds au repos | ≥ 4 sur 5 ; aucun ; < 80 °C ; ≥ 3 Gio par Dell et ≥ 1,3 Gio par HP | F1 |
| FC3 | Installer et réinstaller les postes de façon automatisée | Postes installés ; durée de réinstallation d'un nœud par un volontaire | Tous ; ≤ 45 min | F1 |
| FC4 | Protéger le cluster | Accès à distance ; connexions entre postes ; droits d'administration | Aucun ; SSH par clé ; réservés à l'équipe | F0 |

S'y ajoutent quatre contraintes impératives (F0) : utiliser les postes existants, sans aucune modification matérielle ; n'employer que des logiciels libres et gratuits, aux versions figées pendant les mesures ; ne traiter que des données simulées ou publiques ; ne rien coûter à l'école.

Pour FC1, le débit visé vaut 90 % de la vitesse de liaison : 90 Mbit/s avec le switch prêté, limité à 100 Mbit/s (§ 4), au lieu des 900 Mbit/s prévus avec un switch Gigabit.

## 3. Méthodologie

Chaque critère du tableau 1 est mesuré sur le prototype, au labo 5 ; chaque séance est consignée dans un journal de bord. Les mesures portent sur six axes :

- **Réseau (FC1)** : vitesse de liaison de chaque poste ; débit (iperf3) entre deux postes, puis de tous les nœuds à la fois vers le maître ; pertes et latence (ping).
- **Stabilité (FC2)** : charge prolongée (stress-ng) ; charge, mémoire libre et température (lm-sensors) relevées chaque minute sur chaque poste ; état des disques (SMART) à chaque séance ; plantages consignés au journal.
- **Performance (FS1)** : une même simulation de Monte Carlo, exécutée cinq fois par configuration. Le nombre de processus est d'abord testé sur chaque modèle : de 1 à 4 sur un Dell, qui n'a pas d'hyper-threading ; 2 ou 4 sur un HP. La simulation tourne ensuite sur chaque nœud seul, puis sur 2, 3 et 4 nœuds ajoutés dans un ordre fixe : Dell, Dell, HP, HP. Second cas : la validation croisée d'un modèle d'apprentissage automatique.
- **Comparaison des modèles** : la même simulation et la même validation croisée sur un Dell seul et sur un HP seul, pour chiffrer ce qu'apportent 4 cœurs et 4 Go face à 2 cœurs et 2 Go.
- **Déploiement (FC3)** : chronométrage de chaque installation, et d'une réinstallation confiée à un volontaire, guide en main.
- **Usage (FS4)** : auprès des utilisateurs pilotes, temps de prise en main, temps de calcul gagné et difficultés rencontrées.

**Calcul de l'efficacité parallèle.** Les nœuds n'ont pas tous la même puissance. L'efficacité compare donc la vitesse du cluster à la somme des vitesses de ses nœuds, chacun mesuré seul sur la même simulation :

$$E = \frac{1/T_{\text{cluster}}}{\sum_i 1/T_i}$$

où $T_i$ est la durée de la simulation sur le nœud $i$ seul et $T_{\text{cluster}}$ sa durée sur les nœuds réunis, la somme portant sur les nœuds utilisés. Par exemple, si un Dell seul met 16 minutes et un HP seul 24 minutes, les quatre nœuds réunis mettraient 4 min 48 s dans le cas idéal ; une efficacité de 80 % correspond à 6 minutes au plus. Avec des nœuds identiques, $E$ est le gain de vitesse divisé par le nombre de nœuds. La courbe d'accélération est aussi tracée en nombre de processus, de 1 jusqu'au total du cluster.

## 4. Étude de l'existant

Les cinq postes attribués sont des postes de TP du labo 5, de deux modèles (tableau 2).

%% Tableau : Caractéristiques des postes, relevées sur un poste de chaque modèle | 20 40 40 %%

| Composant | Dell OptiPlex 3020 | HP 280 G1 MT |
|---|---|---|
| Nombre | 2 | 3 |
| Processeur | Intel Core i5-4570 : 4 cœurs, 4 threads, 3,2 GHz (3,6 GHz en turbo) | Intel Core i3-4160 : 2 cœurs, 4 threads, 3,6 GHz |
| Mémoire vive | 4 Go, dont 3,8 Gio utilisables | 2 Go, dont 1,77 Gio utilisables |
| Disque | Seagate ST500DM002, 500 Go à 7 200 tr/min | Western Digital WD5000AAKX, 500 Go à 7 200 tr/min |
| Carte réseau | Gigabit | Gigabit Realtek |
| Carte graphique | Intel HD 4600 intégrée | Intel HD 4400 intégrée |
| Système d'origine | Windows 7, démarrage en mode Legacy | Ubuntu 22.04, démarrage en mode UEFI |

Trois constats orientent la solution :

- **Mémoire** : sur les nœuds, sans interface graphique, il reste au repos 3,4 à 3,5 Gio disponibles sur un Dell et 1,5 Gio sur un HP (relevés du 10 novembre). La mémoire ne s'additionne pas d'un poste à l'autre : chaque tâche doit tenir dans celle d'un seul nœud.
- **Disques** : ces disques durs, âgés d'une dizaine d'années, sont lents, et leur état doit être suivi.
- **Réseau** : les cartes sont Gigabit, mais le switch prêté au cluster, un D-Link DES-1008A, est un modèle 10/100 : la liaison est de 100 Mbit/s sur les cinq postes (relevé du 9 novembre).

Reste à relever l'état du disque de chaque poste (SMART).

## 5. Architecture de la solution

%% Figure : Architecture du prototype %%

```mermaid
flowchart LR
    ECOLE["Réseau de l'école<br/>aucun lien permanent"]
    subgraph CLUSTER["Réseau du cluster : 172.20.0.0/24"]
        M["Poste maître<br/>HP 280 G1 MT<br/>maitre, 172.20.0.1<br/>répartition des calculs, espace partagé,<br/>dépôt de logiciels, supervision"]
        SW["Switch 10/100 Mbit/s<br/>8 ports"]
        N1["noeud01 · Dell OptiPlex 3020 · 172.20.0.11"]
        N2["noeud02 · HP 280 G1 MT · 172.20.0.12"]
        N3["noeud03 · HP 280 G1 MT · 172.20.0.13"]
        N4["noeud04 · Dell OptiPlex 3020 · 172.20.0.14"]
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

Le cluster relie cinq postes par un switch 10/100 Mbit/s qui lui est réservé (figure 1). Un HP sert de poste maître et ne calcule pas ; les deux Dell et les deux autres HP sont les nœuds de calcul. Les adresses sont fixes et les noms des postes sont déclarés dans `/etc/hosts`, identique sur tous les postes : le cluster n'a besoin ni de serveur DHCP ni de serveur DNS. La plage 172.20.0.0/24 reste à confirmer comme distincte de celles de l'école.

%% Figure : Traitement d'un calcul par le cluster %%

```mermaid
flowchart TD
    A(["Script et données déposés dans /home"]) --> B["Découpage en tâches, bien plus<br/>nombreuses que les processus"]
    B --> C["Une tâche envoyée<br/>à chaque processus libre"]
    C --> D["Exécution sur un nœud,<br/>dans sa limite de mémoire"]
    D --> E{"Limite dépassée ?"}
    E -- non --> F["Résultat écrit dans /home"]
    E -- oui --> G["Tâche arrêtée et signalée,<br/>nœud toujours disponible"]
    F --> H{"Reste-t-il des tâches ?"}
    G --> H
    H -- oui --> C
    H -- non --> I(["Résultats rassemblés par le maître"])
```

Un calcul suit le trajet de la figure 2. L'utilisateur part d'un modèle de script fourni, en R ou en Python, qu'il place avec ses données dans son répertoire de l'espace partagé. Le calcul est découpé en beaucoup plus de tâches que de processus : dès qu'un processus termine une tâche, il en reçoit une autre. Les Dell, plus rapides, traitent ainsi davantage de tâches que les HP, et tous les nœuds restent occupés presque jusqu'à la fin. La distribution se fait d'abord avec GNU Parallel, qui envoie les tâches par SSH avec un nombre de processus fixé pour chaque nœud : un seul utilisateur à la fois, ce qui suffit aux mesures. Slurm, l'ordonnanceur des centres de calcul, prend ensuite le relais si le calendrier le permet : il attribue les nœuds aux calculs de plusieurs utilisateurs, à tour de rôle, selon les cœurs et la mémoire déclarés pour chacun.

## 6. Rôle de chaque poste et protocoles d'échange

Le maître organise et conserve ; les nœuds calculent (tableau 3).

%% Tableau : Rôle de chaque poste | 19 40.5 40.5 %%

| | Poste maître | Nœuds de calcul |
|---|---|---|
| Système et logiciels | Debian 13, bureau léger Xfce lancé à la demande ; Ansible, Git, GNU Parallel ; R et Python, pour préparer les scripts et assembler les résultats | Debian 13, sans interface graphique ; R et Python avec leurs bibliothèques de calcul ; outils de relevé (lm-sensors, smartmontools) |
| Services au démarrage | Serveur NFS ; serveur de temps (chrony) ; MUNGE et contrôleur Slurm (`slurmctld`) ; serveur SSH | Client NFS ; heure prise sur le maître (chrony) ; MUNGE et démon Slurm (`slurmd`) ; serveur SSH ; relevés automatiques |
| Données conservées | Espace de travail partagé (`/home`) ; dépôt de logiciels, mesures et dépôt Git (`/srv`) ; copie sur un support externe en fin de séance | Aucune donnée propre : le système, les fichiers temporaires des tâches et les journaux |
| Administration | Configure tous les postes avec Ansible, par SSH ; seul poste où entrent et sortent les fichiers (clé USB) | Configurés depuis le maître, jamais à la main |
| En cas de panne | Le cluster s'arrête ; restauration depuis l'image du maître et la dernière sauvegarde | Le cluster continue avec un nœud de moins ; réinstallation en moins de 45 minutes |

Le maître est allumé en premier, car les nœuds en dépendent pour l'heure, l'espace partagé et Slurm ; à l'arrêt, les nœuds s'éteignent d'abord, puis le maître, après la sauvegarde de fin de séance.

%% Tableau : Protocoles d'échange | 18 16 36 30 %%

| Échange | Sens | Contenu | Protocole |
|---|---|---|---|
| Configuration et lancement des tâches | Maître → nœuds | Configuration et installation des logiciels (Ansible) ; lancement des tâches (GNU Parallel) | SSH, port TCP 22, par clé |
| File d'attente | Maître ↔ nœuds | Soumission des calculs, attribution des nœuds, état des tâches | Slurm, ports TCP 6817 et 6818 ; messages authentifiés par MUNGE |
| Espace partagé | Maître ↔ nœuds | Scripts, données et résultats (`/home`) | NFS v4, port TCP 2049 |
| Dépôt de logiciels | Maître → nœuds | Paquets Debian et bibliothèques R et Python (`/srv/depot`, lecture seule) | NFS v4, port TCP 2049 |
| Relevés | Nœuds → maître | Charge, mémoire, température, état des disques (`/srv/mesures`) | NFS v4, port TCP 2049 |
| Heure | Maître → nœuds | Heure de référence du cluster | NTP (chrony), port UDP 123 |
| Fichiers des utilisateurs | Utilisateur ↔ maître | Scripts, données et résultats | Clé USB, sur le maître seulement |

Pendant un calcul, les nœuds n'échangent aucune donnée entre eux : tout passe par le maître et par l'espace partagé. L'heure commune est indispensable : MUNGE rejette les messages dont l'horodatage est trop décalé, et les relevés des différents postes doivent pouvoir être comparés.

## 7. Choix techniques

- **Debian 13 plutôt qu'Ubuntu Server LTS** : son installation minimale se limite à l'essentiel, alors qu'Ubuntu Server, qui en est dérivé, ajoute par défaut snapd et cloud-init, inutiles sur un réseau isolé et superflus sur des postes de 2 Go ; les deux fournissent R, Python et Slurm.
- **Installation hors ligne, depuis l'image DVD de Debian 13.7** : le serveur SSH, le client NFS et le bureau Xfce s'installent sans réseau ; les autres logiciels viennent d'un dépôt local copié sur le maître, aux mêmes versions sur tous les postes.
- **Tous les postes en mode UEFI** : une seule recette de partitionnement pour l'installation automatisée ; les Dell ont été passés en mode UEFI.
- **Maître sur un HP** : les deux Dell, plus puissants, sont réservés au calcul ; les nœuds disposent ainsi de 12 cœurs et 16 threads, contre 10 cœurs si un Dell servait de maître.
- **Interface graphique sur le maître seulement, en version légère** : avec GNOME, 1,1 Gio sont déjà occupés au repos sur un HP.
- **Limite de mémoire par tâche, sans swap** : la limite est appliquée par le noyau (cgroups) ; aucune partition d'échange n'est créée, car un poste qui swappe sur ces disques devient inutilisable.
- **Configuration par Ansible, depuis un dépôt Git** : les postes sont configurés à l'identique et réinstallables à la demande. Les comptes sont créés avec les mêmes identifiants (UID) sur tous les postes ; sans cela, les droits sur l'espace partagé différeraient d'un poste à l'autre.
- **Espace de travail servi par le maître en NFS** : les mêmes fichiers et les mêmes clés SSH sur tous les postes, et des nœuds réinstallables sans perte de données.

## 8. Arborescence des fichiers

Tous les postes suivent l'arborescence standard de Linux (norme FHS, annexe A). Cinq répertoires portent le fonctionnement du cluster :

- `/home` : sur le maître, l'espace de travail partagé, sur sa propre partition, exporté en NFS ; les nœuds le montent et n'ont pas de `/home` local.
- `/srv` : sur le maître, le dépôt de logiciels (`/srv/depot`, exporté en lecture seule), les relevés et résultats de mesure (`/srv/mesures`) et le dépôt Git (`/srv/git`) ; les nœuds montent `/srv/depot` et `/srv/mesures`.
- `/etc` : la configuration du système et des services (`/etc/hosts`, `/etc/exports` sur le maître, `/etc/fstab` sur les nœuds, `/etc/slurm`, `/etc/munge`, `/etc/chrony`, `/etc/ssh`), écrite par Ansible depuis le dépôt Git, jamais à la main.
- `/opt/cluster` : les scripts de relevé et de mesure et les modèles de scripts R et Python, copiés à l'identique sur chaque poste par Ansible.
- `/tmp` : remis sur le disque local (`systemctl mask tmp.mount`), car Debian 13 le place en mémoire, jusqu'à la moitié de la RAM.

**Partitions.** Chaque disque de 500 Go a une partition EFI de 512 Mo. Sur le maître, `/` occupe 100 Go et `/home` le reste, environ 400 Go : une réinstallation du système ne touche pas aux données des utilisateurs, et un espace partagé plein ne bloque pas le système. Sur les nœuds, `/` occupe tout le reste du disque. Aucun poste n'a de partition d'échange (§ 7).

## 9. Discussion

**Premiers résultats.** Les quatre nœuds ont été installés le 7 octobre, depuis une clé USB dont l'image avait été vérifiée octet par octet. Deux enseignements en ressortent. Le mode de démarrage doit être contrôlé avant chaque installation : lancée par erreur en mode Legacy, la première installation de `noeud01` ne démarrait pas ; l'installateur doit afficher son menu UEFI. Les comptes créés à l'installation diffèrent d'un nœud à l'autre et ont tous les droits d'administration : Ansible les remplacera par des comptes identiques, et l'administration sera réservée à l'équipe. Sur décision de la superviseure, les disques ont été effacés sans image préalable ; l'état dans lequel les postes seront rendus est à convenir avec le service informatique. Les 9 et 10 novembre, les cinq postes ont tenu un premier test de 15 minutes à pleine charge, sans plantage et à 68 °C au plus ; ils ont ensuite reçu leurs adresses fixes, et le maître joint les quatre nœuds sans perte de paquets.

**Limites.** Le prototype ne compte que quatre nœuds : au-delà, l'évolution de l'efficacité sera extrapolée, et non mesurée. Le réseau est limité à 100 Mbit/s par liaison : les calculs visés échangent peu de données (§ 2), mais tout le trafic de l'espace partagé passe par le maître, dont la liaison sert les quatre nœuds à la fois. Le débit qu'il reçoit de tous les nœuds en même temps dira si le réseau freine les calculs, et si un cluster plus grand doit confier le stockage à un poste distinct. Les disques sont anciens : leur état est relevé à chaque séance, et la panne d'un nœud n'arrête pas le cluster. Enfin, les séances durent au plus une heure, le lundi et le mardi pendant la pause déjeuner : les mesures, préparées et scriptées à l'avance, doivent tenir dans ce créneau, et le test d'endurance demande une nuit, avec l'accord de l'école.

**Perspectives.** Les mesures fixeront les principaux paramètres du cluster plus puissant : l'efficacité obtenue de 1 à 4 nœuds indiquera le gain à attendre de nœuds supplémentaires ; la comparaison des deux modèles chiffrera l'effet du nombre de cœurs et de la mémoire, donc la configuration de chaque nœud ; les mesures faites à 100 Mbit/s diront si le réseau freine déjà les calculs visés et quel débit prévoir pour le cluster plus puissant ; l'usage des utilisateurs pilotes orientera le choix des logiciels.

## 10. Conclusion

Le prototype répondra à la question de recherche par des mesures, selon des critères fixés à l'avance (tableau 1) et une méthode reproductible (§ 3). Le maître est installé, et les cinq postes sont reliés au switch du cluster avec leurs adresses fixes ; les prochaines séances installeront les logiciels depuis le dépôt local, puis viendront les mesures et les calculs des utilisateurs pilotes. Le rapport de recherche sera remis le 9 décembre : que les niveaux visés soient atteints ou non, ses résultats fonderont le cahier des charges du cluster de calcul distribué plus puissant.

%% saut de page %%

## Annexe

### A. Arborescence standard des postes

Les répertoires propres au cluster (`/etc`, `/home`, `/opt`, `/srv`, `/tmp`) sont décrits au § 8. Le tableau ci-dessous donne les autres répertoires de la norme FHS et leur usage dans le cluster ; ceux marqués d'un astérisque sont virtuels : le noyau les crée en mémoire à chaque démarrage, ils n'occupent pas le disque.

%% Tableau : Autres répertoires de l'arborescence et usage dans le cluster | 16 36 48 %%

| Répertoire | Contenu | Usage dans le cluster |
|---|---|---|
| `/` | Racine : point de départ de toute l'arborescence | Partition principale du disque local de chaque poste (ext4) |
| `/bin`, `/lib`, `/sbin` | Commandes de base, bibliothèques partagées et commandes d'administration ; sur Debian 13, liens vers `/usr/bin`, `/usr/lib` et `/usr/sbin` | Identiques sur tous les postes |
| `/boot` | Noyau Linux et chargeur de démarrage (GRUB) | Local à chaque poste ; version du noyau figée pendant les mesures |
| `/dev`\* | Fichiers de périphériques : disque (`/dev/sda`), clé USB, carte réseau | Créés automatiquement (udev) ; la clé USB n'est branchée que sur le maître |
| `/proc`\* | État du noyau et des processus en cours | Source des relevés de charge (`/proc/loadavg`) et de mémoire (`/proc/meminfo`) |
| `/root` | Répertoire personnel de l'administrateur (`root`) | Inutilisé : l'équipe administre avec `sudo`, depuis des comptes nominatifs |
| `/run`\* | Données d'exécution des services : sockets, numéros de processus | Par exemple la socket de MUNGE ; vidé à chaque démarrage |
| `/sys`\* | Vue du matériel et des réglages du noyau | Températures (`/sys/class/hwmon`) ; limites de mémoire des tâches (cgroups, `/sys/fs/cgroup`) |
| `/usr` | Programmes et bibliothèques installés par les paquets | R, Python, Slurm et leurs dépendances, aux mêmes versions sur tous les postes |
| `/var` | Données variables | Journaux (`/var/log`), état des services dont Slurm (`/var/lib`), cache des paquets (`/var/cache/apt`) ; local à chaque poste |

### B. Glossaire

%% Tableau : Glossaire | 18 82 %%

| Terme | Définition |
|---|---|
| Ansible | Outil qui configure plusieurs postes à l'identique, par SSH, à partir de fichiers de description (*playbooks*) |
| cgroups | Mécanisme du noyau Linux qui limite les ressources d'un groupe de processus, ici la mémoire de chaque tâche |
| chrony | Service qui synchronise l'heure des postes, par le protocole NTP |
| DHCP, DNS | Services réseau qui attribuent automatiquement les adresses des postes (DHCP) et traduisent leurs noms en adresses (DNS) |
| Fast Ethernet, Gigabit Ethernet | Normes de réseau filaire, à 100 Mbit/s par liaison (Fast Ethernet, matériel dit « 10/100 ») et à 1 000 Mbit/s (Gigabit Ethernet) |
| FHS | *Filesystem Hierarchy Standard* : norme qui fixe l'arborescence des répertoires des systèmes Linux |
| Gio | Gibioctet : $2^{30}$ octets, soit environ 1,07 Go ; unité des quantités de mémoire affichées par Linux |
| GNU Parallel | Outil qui exécute des tâches en parallèle, sur un ou plusieurs postes |
| iperf3 | Outil qui mesure le débit entre deux machines d'un réseau |
| Legacy, UEFI | Modes de démarrage d'un PC : Legacy reprend l'ancien BIOS ; UEFI, le mode actuel, démarre depuis une partition EFI |
| lm-sensors | Outil qui relève la température du processeur et des autres composants |
| MUNGE | Service qui authentifie les messages échangés par Slurm, grâce à une clé commune à tous les postes et à l'horodatage |
| NFS | *Network File System* : partage de fichiers en réseau ; les nœuds accèdent aux répertoires du maître comme à des répertoires locaux |
| Processus | Programme en cours d'exécution ; chaque processus d'un nœud traite une tâche à la fois |
| Slurm | Ordonnanceur des centres de calcul : il tient une file d'attente et attribue les nœuds aux calculs |
| SMART | Autodiagnostic intégré aux disques durs, qui signale leur usure ; smartmontools en lit les résultats |
| SSH | *Secure Shell* : protocole de connexion chiffrée entre deux machines |
| stress-ng | Outil qui soumet un poste à une charge prolongée |
| Swap | Espace disque utilisé comme complément de la mémoire vive |
| Tâche | Partie indépendante d'un calcul, traitée par un processus |
| Thread | Fil d'exécution ; l'hyper-threading permet à un cœur d'en exécuter deux à la fois |
| UID | Identifiant numérique d'un compte sous Linux |
| Xfce, GNOME | Environnements de bureau (interfaces graphiques) de Linux : GNOME est celui de Debian par défaut, Xfce est plus léger |
