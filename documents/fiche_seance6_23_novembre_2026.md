# Séance 6 : lundi 23 novembre 2026, 13 h 20 à 14 h 20

**Objectif** : installer les logiciels du dépôt local sur les cinq postes, donner la même heure à tout le cluster (chrony), puis mesurer le débit du réseau avec iperf3.

Tout se fait sur le **maître**, avec le script `seance6.sh`. Il affiche un menu ; on tape le numéro d'une étape, puis Entrée. Chaque étape vérifie elle-même son résultat et affiche **RÉUSSI** ou **ÉCHEC**, avec la marche à suivre.

## Avant la séance

- Copier `seance6.sh` à la racine de la clé « sarra », à côté du dossier `kit_depot`. Ce dossier contient `depot` : les 426 paquets du kit mis à jour le 22 novembre, tous vérifiés.
- Connaître les cinq mots de passe :

| Poste | Compte |
|---|---|
| `maitre` | `achour` |
| `noeud01` | `amara` |
| `noeud02` | `touati` |
| `noeud03` | `maalla` |
| `noeud04` | `bhouri` |

- Avoir un téléphone à l'heure, pour contrôler l'heure du maître : elle deviendra l'heure de tout le cluster.
- Rôles proposés : une personne au clavier du maître ; une personne qui suit la fiche, note les heures sur la feuille de séance et prend les photos.

## Démarrage (13 h 20)

1. Allumer le maître, puis les quatre nœuds. Ouvrir la session `achour` sur le maître.
2. Brancher la clé « sarra » et l'ouvrir dans le gestionnaire de fichiers.
3. Dans la fenêtre de la clé : clic droit, puis « Open Terminal Here » (ou « Ouvrir un terminal ici »).
4. Taper `ls` : la liste doit montrer `seance6.sh` et `kit_depot`.
5. Taper `bash seance6.sh` : le menu s'affiche.

## Déroulé

| Heure | Choix | Ce que fait le script | Mots de passe | Réussi si |
|---|---|---|---|---|
| 13 h 25 | 1 | Heure du maître comparée au téléphone, et réglée si l'écart dépasse 5 s ; dépôt copié de la clé dans `/srv/depot`, puis vérifié ; chrony installé : le maître donne l'heure au réseau | `achour` | « dépôt dans /srv/depot » et « chrony actif » |
| 13 h 28 | 2 | Copie du dépôt vers les quatre nœuds (environ 2 minutes), puis installation lancée sur chaque nœud. Elle continue seule. | les 4 comptes des nœuds | 4 fois « installation lancée » |
| 13 h 33 | 3 | Installation sur le maître. Toutes les 20 s, une ligne montre l'avancement des cinq postes, en % | `achour`, s'il est demandé | « RÉUSSI maître » |
| 13 h 45 | 4 | Attend la fin des nœuds, puis contrôle les logiciels des cinq postes : R, Python, JAGS, Dask, Octave, Slurm, MUNGE, chrony, iperf3… | — | 5 lignes vertes « contrôles sur … » |
| 13 h 48 | 5 | Heure commune : écart de chaque nœud avec le maître, avant et après chrony | — | 4 fois « synchronisé » |
| 13 h 50 | 6 | Débit iperf3 : chaque nœud seul, dans les deux sens, puis les quatre ensemble (environ 2 minutes) | — | « 8 mesures sur 8 à 90 Mbit/s ou plus » ; **photo du tableau** |
| 13 h 55 | 7 | Bilan, puis copie des résultats sur la clé | — | « fichiers copiés » ; **photo du bilan** |
| 14 h 00 | 8 | Arrêt des quatre nœuds | les 4 comptes des nœuds | 4 fois « arrêté » |
| 14 h 05 | — | Fermer le menu (0), éjecter la clé dans le gestionnaire de fichiers, puis `sudo poweroff` sur le maître | `achour` | |

Les durées des installations sont estimées : ces disques durs sont lents, compter 5 à 15 minutes. Les cinq postes installent en même temps.

**Régler l'heure du maître (étape 1)** : si l'écart avec le téléphone dépasse 5 secondes, répondre `o`, puis taper l'heure du téléphone avec 20 secondes d'avance, par exemple `13:26:40` quand il affiche 13:26:20. Appuyer sur Entrée au moment exact où le téléphone affiche cette heure. Le script refuse un écart de plus de 10 minutes : c'est sûrement une faute de frappe.

**Règles**

- Photographier l'écran à la fin de chaque étape, avant d'appuyer sur Entrée.
- Une étape en échec peut être relancée : ce qui est déjà fait est sauté, et seuls les nœuds manquants sont repris.
- Pendant l'attente des étapes 3 et 4, Entrée ramène au menu : les installations continuent. Relancer l'étape pour reprendre le suivi.
- Ne pas éteindre un poste pendant son installation (un % s'affiche dans le suivi).
- Garder la clé branchée jusqu'à l'étape 7.
- Si le temps manque : garder l'étape 6 (iperf3) pour la séance 7, mais toujours faire les étapes 7 et 8.
- Ctrl+C pendant une demande de mot de passe : le script passe au nœud suivant.

## Si un message d'échec apparaît

| Message | Que faire |
|---|---|
| « kit_depot/depot introuvable » | La clé « sarra » est-elle branchée ? Le script a-t-il été lancé depuis la clé, à côté de `kit_depot` ? |
| « fichier(s) abîmé(s) ou absent(s) sur la clé » | Sur le Mac : relancer `sh telecharger_depot.sh` dans `kit_depot`. Il retélécharge seulement les fichiers abîmés. Puis relancer l'étape 1. |
| « pas de réponse par SSH » | Le nœud est-il allumé ? Son câble est-il branché au switch ? Puis relancer l'étape. |
| « installation non lancée » | Mot de passe refusé : vérifier le compte dans le tableau ci-dessus. Si le mot de passe marche sur le poste lui-même : choix **9**, qui change la disposition du clavier du maître (fr ou us), puis relancer l'étape 2. |
| « installation en échec » ou « arrêtée » | Relancer l'étape 2 (l'étape 3 pour le maître) : l'installation reprend là où elle s'était arrêtée. |
| « pas synchronisé sur le maître » | Attendre une minute, puis relancer l'étape 5. Sinon, relancer l'étape 2 pour ce nœud. |
| « sous 90 Mbit/s » | Noter les valeurs ; vérifier le câble et le port du switch, puis relancer l'étape 6. |
| Autre problème | M'envoyer une photo de l'écran. |

## Ce que la séance modifie sur les postes

- **Les cinq postes** :
  - dépôt local dans `/srv/depot`, déclaré à apt par `/etc/apt/sources.list.d/depot.sources` : c'est leur seule source de logiciels ;
  - logiciels installés depuis ce dépôt : 266 paquets ajoutés et 2 mis à jour sur le maître, 286 ajoutés et 1 mis à jour sur chaque nœud (calcul du 22 novembre) ;
  - chrony remplace `systemd-timesyncd` ; la source Internet de Debian est désactivée dans `/etc/chrony/chrony.conf`, dont l'original est gardé sous `chrony.conf.avant-seance6` ;
  - un dossier `~/seance6` avec les fichiers et les relevés de la séance.
- **Maître** : serveur de temps pour le réseau 172.20.0.0/24 (`/etc/chrony/conf.d/cluster.conf`) ; heure réglée sur le téléphone, si besoin. Jupyter Notebook, Ansible, Git, GNU Parallel et le serveur NFS ne sont installés que sur lui.
- **Nœuds** : heure prise sur le maître (`/etc/chrony/sources.d/cluster.sources`).
- **Pas encore réglé, c'est normal** : MUNGE démarre avec une clé propre à chaque poste (une clé commune viendra avec Slurm) ; `slurmd` et `slurmctld` ne démarrent pas encore, faute de configuration ; le serveur NFS ne partage encore rien.

## Ce qui a été testé

Le script a été essayé sur cinq postes Debian 13 simulés, reliés par un réseau limité à 100 Mbit/s, avec un dépôt de test calculé de la même façon. Le déroulé complet a réussi. Pannes volontaires : un paquet abîmé sur la clé, un nœud éteint, un mot de passe refusé trois fois, un retour au menu pendant le suivi, et une installation coupée net à 30 %. Chaque fois, le script l'a signalé, et l'étape relancée a terminé le travail.

## Après la séance

M'envoyer la photo du bilan et le dossier `resultats_seance6` de la clé (au moins `journal_seance6.txt` et `bilan_seance6.txt`), avec les heures et les présents de la feuille de séance. Je complète alors le journal de bord.
