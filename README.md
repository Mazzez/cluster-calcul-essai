# Cluster de calcul distribué à l'ESSAI

**Projet de recherche** mené à l'ESSAI (École supérieure de la statistique et de l'analyse de l'information, Université de Carthage), sous la supervision de Dr Ines Abdeljaoued-Tej.

**Équipe** : Mazzez Mohamed Amine, Bacem Ben Hamad, Sarra Ayadi.

Le projet étudie une question : des postes de TP existants, reliés par un réseau dédié, peuvent-ils former un cluster de calcul stable et utile pour les calculs pratiqués à l'ESSAI, comme les simulations de Monte Carlo, le bootstrap ou la validation croisée ?

Pour y répondre, l'équipe construit un prototype au labo 5 depuis le 7 octobre 2026. Il compte cinq postes (2 Dell OptiPlex 3020 et 3 HP 280 G1 MT) sous Debian 13.7 : un maître et quatre nœuds de calcul, reliés par un switch dédié. Les mesures faites sur ce prototype serviront à établir le cahier des charges d'un cluster plus puissant, qui sera communiqué au conseil scientifique de l'ESSAI.

## État au 19 novembre 2026

- Les cinq postes sont installés et reliés au réseau du cluster : 172.20.0.1 pour le maître, 172.20.0.11 à 172.20.0.14 pour les nœuds. Le maître se connecte aux nœuds par clé SSH.
- Premières mesures (séance 5) : 0 % de pertes, latence moyenne de 0,28 à 0,29 ms, débit de 94 Mbit/s. Ce débit est proche de la limite du switch prêté, un modèle à 100 Mbit/s.
- Les 176 paquets du dépôt local de logiciels sont téléchargés. Ils seront installés sur le maître à la séance 6 ; suivront l'heure commune (chrony) et la mesure du débit avec iperf3.
- Le rapport de recherche est prévu pour le 9 décembre 2026.

Le détail de chaque séance est dans le journal de bord (`documents/journal_de_bord.md`). Le travail à venir est dans la liste « À faire » de la dernière séance.

## Contenu du dépôt

| Chemin | Contenu |
|---|---|
| `documents/journal_de_bord.md` | Journal de bord : une entrée par séance, avec l'état des postes, les mesures, les incidents et les décisions |
| `documents/cahier_des_charges_prototype.*` | Cahier des charges du prototype, version 6 du 16 novembre 2026 (.md, .tex et .pdf) |
| `documents/proposition_cluster_essai.*` | Proposition de prototype, septembre 2026 |
| `documents/annexe_seances_9-10_novembre_2026.*` | Commandes et résultats des séances 3 et 4 |
| `documents/journal_de_bord_papier.*` | Carnet de séance à imprimer : une feuille à remplir sur place à chaque séance |
| `documents/checklist_installation_maitre.pdf` | Checklist d'installation du maître (séance 2) |
| `documents/fiche_seance5_17_novembre_2026.md` | Fiche de la séance 5 |
| `documents/depot_local_18_novembre_2026.md` | Notice du dépôt local de logiciels |
| `documents/annotations/` | Annotations de Dr Ines Abdeljaoued-Tej sur la première version du cahier des charges et du prototype conceptuel |
| `documents/avril_2026/` | Première idée du projet, envoyée le 21 avril 2026 : rapport, guide et script |
| `scripts/` | `seance5.sh`, lancé sur le maître à la séance 5, et `telecharger_depot.sh`, qui télécharge le dépôt local |
| `resultats/seance5/` | Les 61 fichiers produits par `seance5.sh` pendant la séance 5 |

Les paquets Debian ne sont pas dans le dépôt : celui de smartmontools, utilisé à la séance 5, et les 176 paquets du dépôt local restent sur la clé USB du projet.

## Structure prévue

Dans ses annotations sur le cahier des charges (page 8 de `documents/annotations/cahier_des_charges_v1_annote.pdf`), Dr Ines Abdeljaoued-Tej propose une arborescence pour le dépôt : `README.md`, `LICENCE`, `Makefile`, `Docs/`, `Configs/`, `Shared/`, `Server/`, `Client/`, `scripts/`, `data/` et `Examples/`.

Le dépôt garde pour l'instant ses trois dossiers : `documents/`, `scripts/` et `resultats/`, qui correspondent à `Docs/`, `scripts/` et `data/`. Le code et les configurations à venir suivront cette structure.

## Un historique reconstruit

L'historique de ce dépôt a été reconstruit après coup, le 19 novembre 2026, à partir du journal de bord et des versions successives des documents. Chaque commit correspond à une étape du projet (une version de document, une séance ou une mise à jour du journal), à la date où elle a eu lieu, à l'heure de Tunis :

- une version de document est datée de la création de son PDF, ou à défaut de son envoi ou de son enregistrement ;
- une séance est datée de son heure de fin, avec les documents préparés pour elle ; quand cette heure n'est pas connue, comme pour la séance 1, le commit est daté de midi ;
- le journal de bord a été commencé le 1er novembre 2026 ; l'entrée de la séance 1 a été rédigée à partir des échanges du 7 octobre. Chaque commit de séance contient l'entrée complète de cette séance, même si elle a été complétée plus tard ; les notes ajoutées ensuite (« Fait le … ») apparaissent dans le commit du jour où elles ont été écrites.

De mai à août 2026, le projet n'a produit aucun document. Le 8 juin, Dr Ines Abdeljaoued-Tej a proposé un premier test sur trois postes de la salle « aquarium », pour observer la stabilité du système et les performances du réseau ; l'équipe a donné son accord le 18 juin.

Les commits sont au nom de Mazzez Mohamed Amine, qui a reconstruit l'historique. Le travail de chaque séance est celui des présents notés dans le journal de bord.
