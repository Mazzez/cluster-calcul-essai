# Cluster de calcul distribué à l'ESSAI

**Proposition de prototype (v1) — octobre à décembre 2026**

Porteurs du projet : Mazzez Mohamed Amine, Bacem Ben Hamad · Supervision : Mme Ines Abdeljaoued-Tej · 22 septembre 2026

---

> **Objectif** — Construire d'ici le **9 décembre 2026**, sur **10 postes existants** de l'école, un prototype de cluster de calcul stable et mesuré, puis remettre un dossier permettant de décider de son amélioration. À terme : doter l'ESSAI d'une plateforme de calcul pour les TP, les projets de fin d'études et les clubs.

## Pourquoi l'ESSAI

- École spécialisée en statistique et en analyse de l'information : simulation et apprentissage automatique sont au cœur de la formation.
- Le machine learning et l'IA sont désormais présents dans les TP, les PFE et les activités des clubs (EMLC, ASIA).
- Ces calculs se font aujourd'hui sur des portables personnels ou des services en ligne gratuits.
- Complémentaire du supercalculateur national du CCK (inauguré le 23 juillet 2026) : un cluster local sert à apprendre, aux TP d'une promotion entière et aux tests rapides ; il prépare aussi aux usages du CCK.

## Ce que nous proposons

- **10 postes réservés** dès le départ (1 maître + 9 nœuds de calcul), **installés progressivement** : 3 le 21 octobre, les 7 autres le 28 octobre si l'installation automatisée est validée.
- Linux serveur stable (Debian ou Ubuntu LTS), sans interface graphique, installé et configuré automatiquement.
- Réseau dédié (switch Gigabit), séparé du réseau de l'école.
- Séances le mercredi après-midi, sous supervision, avec 3 à 4 étudiants volontaires.

## Critères de réussite

| Objectif | Indicateur | Cible | Échéance |
|---|---|---|---|
| **Réseau intranet** | Débit entre postes (iperf3), pertes | ≥ 900 Mbit/s ; 0 % | 28 oct. |
| **Stabilité du système** | Postes opérationnels, plantages, température sous charge | ≥ 9/10 ; aucun ; < 80 °C | 28 oct. → 25 nov. |
| **Déploiement** | Installation automatisée ; réinstallation d'un poste par un volontaire | 7 postes en 1 séance ; ≤ 45 min | 28 oct. ; 11 nov. |
| **Performance** | Efficacité parallèle, simulation Monte Carlo en R (1 → 9 nœuds) | ≥ 80 % (accélération ≥ 7,2) | 4 et 11 nov. |
| **Usage réel** | Utilisateurs hors équipe ayant lancé un vrai calcul | ≥ 3 | 18 → 25 nov. |
| **Décision** | Rapport de résultats, besoins mesurés, devis | ≤ 12 pages | 9 déc. |

## Calendrier

| 22 sept. → 9 oct. | 14 oct. | 21 oct. | 28 oct. | 4 → 11 nov. | 18 → 25 nov. | 9 déc. |
|---|---|---|---|---|---|---|
| Cadrage, maquette sur machines virtuelles, enquête sur les besoins | Inventaire et mesures initiales | Installation de 3 postes | Extension à 10 postes, mesures réseau | Performances, test de charge | Utilisateurs pilotes | Remise du dossier |

**Ensuite, si les critères sont atteints :** version 2 au second semestre, avec extension de la RAM à 8–16 Go par poste (≈ 1 200 à 1 500 DT).

## Garanties

- **Réseau isolé** : aucun impact sur le réseau de l'école, aucun accès depuis l'extérieur.
- **Image de l'installation actuelle** sauvegardée avant effacement : postes restaurables en fin de projet.
- Passage de 3 à 10 postes **conditionné** à la réussite de l'installation automatisée.
- Configuration documentée et versionnée, journal de bord à chaque séance : projet reproductible par d'autres étudiants.

## Points à valider

1. Accord de l'administration : 10 postes et effacement de leurs disques.
2. Salle et postes ; switch Gigabit et câbles (≈ 280 DT si achat).
3. Mise en relation avec 2 ou 3 enseignants, futurs utilisateurs pilotes.
4. Association de l'EMLC et d'ASIA ; contact avec le CCK si possible.
5. Première séance le mercredi 14 octobre 2026.

---

*Document de travail · 22 septembre 2026*
