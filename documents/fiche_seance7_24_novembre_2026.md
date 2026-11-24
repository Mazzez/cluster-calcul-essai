# Séance 7 : mardi 24 novembre 2026, 13 h 20 à 14 h 20

**Objectif** : vérifier les fichiers de `noeud02` et `noeud03` après la coupure du 23 novembre ; un seul compte, `achour`, avec le même numéro sur les cinq postes, et lui seul administrateur ; dépôt Git du projet sur le maître ; nouvelle mesure du débit de `noeud04` vers le maître.

Tout se fait sur le **maître**, avec le script `seance7.sh`. Il affiche un menu ; on tape le numéro d'une étape, puis Entrée. Chaque étape vérifie elle-même son résultat et affiche **RÉUSSI** ou **ÉCHEC**, avec la marche à suivre.

## Avant la séance

- Sur le Mac, clé « sarra » branchée, créer la copie du dépôt GitHub :

```
cd ~/cluster-calcul-essai
git pull
CLE="$(dirname "$(ls -d /Volumes/*/kit_depot 2>/dev/null | head -n 1)")"; echo "Clé : $CLE"
[ -d "$CLE/kit_depot" ] && git bundle create "$CLE/cluster-calcul-essai.bundle" --all && git bundle verify "$CLE/cluster-calcul-essai.bundle"
```

  La ligne « Clé : … » doit montrer la clé sur le Mac (`/Volumes/…`) : elle est trouvée grâce à son dossier `kit_depot`, quel que soit son nom. Si elle affiche « Clé : . », la clé n'est pas branchée. La dernière ligne doit finir par « is okay ».
- Copier à la racine de la clé, à côté de `kit_depot` : `seance7.sh` et `journal_de_bord.md` (version du 23 novembre, envoyée avec cette fiche).
- Vérifier que la clé contient encore `resultats_seance5` et `resultats_seance6`. S'ils manquent, le script prend les dossiers `~/seance5` et `~/seance6` du maître.
- Connaître les mots de passe :

| Compte | Poste | Étapes |
|---|---|---|
| `achour` | maître, puis les nœuds après l'étape 2 (même mot de passe) | 2, 4, 6, 8 |
| `touati`, `maalla` | `noeud02`, `noeud03` | 1 et 2 |
| `amara`, `bhouri` | `noeud01`, `noeud04` | 2 |

- Rôles proposés : une personne au clavier du maître ; une personne qui suit la fiche, note les heures sur la feuille de séance et prend les photos.

## Démarrage (13 h 20)

1. **Hors script** : brancher `noeud02` et `noeud03` sur une autre multiprise, ou directement au mur. Noter sur la feuille ce qui a été fait.
2. Allumer le maître, puis les quatre nœuds. Ouvrir la session `achour` sur le maître.
3. Brancher la clé « sarra » et l'ouvrir dans le gestionnaire de fichiers.
4. Dans la fenêtre de la clé : clic droit, puis « Open Terminal Here » (ou « Ouvrir un terminal ici »).
5. Taper `ls` : la liste doit montrer `seance7.sh`, `kit_depot`, `journal_de_bord.md` et `cluster-calcul-essai.bundle`.
6. Taper `bash seance7.sh` : le menu s'affiche.

## Déroulé

| Heure | Choix | Ce que fait le script | Mots de passe | Réussi si |
|---|---|---|---|---|
| 13 h 25 | 1 | Lance sur `noeud02` et `noeud03` la vérification des fichiers installés (`dpkg --verify`), puis la réinstallation des paquets abîmés depuis `/srv/depot`. Elle continue seule. **À la première ligne de suivi, appuyer sur Entrée** pour revenir au menu | `touati`, `maalla` | 2 fois « vérification lancée » |
| 13 h 27 | 2 | Compte `achour` sur les quatre nœuds, avec le numéro 1000 comme sur le maître ; amara, touati, maalla et bhouri passent au numéro 1001. Attente d'une minute au plus | `achour`, puis les 4 comptes des nœuds | 4 fois « achour 1000:1000, sudo, entre par clé » |
| 13 h 33 | 3 | Contrôle des comptes sur les cinq postes : numéro, groupe, sudo, mot de passe, entrée par clé | — | 5 lignes vertes ; **photo du tableau** |
| 13 h 35 | 1 | Résultat de la vérification. Si elle n'est pas finie, le suivi reprend (2 à 6 minutes de contrôle, puis la réinstallation) | — | 2 lignes vertes « contrôle final » |
| 13 h 40 | 4 | Dépôt Git `/srv/git/cluster-calcul-essai.git` : copie du dépôt GitHub, puis un commit avec le journal, `resultats/seance5` et `resultats/seance6` | `achour`, s'il est demandé | « RÉUSSI dépôt … dont 1 nouveau » |
| 13 h 43 | 5 | iperf3 : `noeud01` vers le maître (témoin), puis 3 fois `noeud04` vers le maître, 10 s chacune ; erreurs des cartes réseau | — | « aucune retransmission » ; **photo** |
| 13 h 47 | 6 | Répondre `o`. Sur chaque nœud, `achour` utilise sudo ; s'il y arrive, le compte d'installation perd sudo | `achour`, 4 ou 5 fois | 5 lignes vertes |
| 13 h 51 | 7 | Bilan, puis copie des résultats sur la clé | — | « fichiers copiés » ; **photo du bilan** |
| 13 h 53 | 8 | Arrêt des quatre nœuds | `achour`, 4 fois | 4 fois « arrêté » |
| 13 h 55 | — | Fermer le menu (0), éjecter la clé dans le gestionnaire de fichiers, puis `sudo poweroff` sur le maître | `achour` | |

**Étape 5, la question** : la première fois, appuyer sur Entrée. Si des retransmissions reviennent, changer le câble de `noeud04`, ou son port du switch, puis relancer l'étape 5 et taper ce qui a été changé, par exemple `câble` ou `port 6`. Le mot est noté avec les mesures.

**Après l'étape 2** : depuis le maître, `ssh noeud01` entre avec `achour`. Les anciens comptes gardent leur clé : `ssh amara@noeud01` marche toujours.

**Après l'étape 6** : seul `achour` administre les cinq postes, avec le mot de passe du maître. Les mots de passe d'amara, touati, maalla et bhouri ne servent plus pour sudo.

**Règles**

- Photographier l'écran à la fin de chaque étape, avant d'appuyer sur Entrée.
- Une étape en échec peut être relancée : ce qui est déjà fait est sauté, et seuls les nœuds manquants sont repris.
- Pendant l'étape 2, ne pas ouvrir de session sur l'écran d'un nœud : le changement de compte attend que personne ne soit connecté.
- Ne faire l'étape 6 qu'après les étapes 2 et 3 réussies.
- Si une coupure arrive pendant l'étape 1 : rallumer le nœud, puis relancer l'étape 1. La réinstallation attend maintenant l'écriture de chaque fichier sur le disque (plus de `--force-unsafe-io`) : elle reprend sans risque.
- Si le temps manque : garder l'étape 5 pour la séance 8, mais toujours faire les étapes 7 et 8.
- Ctrl+C pendant une demande de mot de passe : le script passe au nœud suivant.

## Si un message d'échec apparaît

| Message | Que faire |
|---|---|
| « pas de réponse » ou « ne répond pas » | Le nœud est-il allumé ? Son câble est-il branché au switch ? Puis relancer l'étape. |
| « non lancé(e) », ou mot de passe refusé (« Sorry, try again ») | Vérifier le compte dans le tableau ci-dessus. Si le mot de passe marche sur le poste lui-même : choix **9**, qui change la disposition du clavier du maître (fr ou us), puis relancer l'étape. |
| « aucun compte administrateur n'entre par clé » | Le nœud se protège peut-être après plusieurs essais refusés : attendre une minute, puis relancer l'étape. Si le message revient : photo de l'écran. |
| « vérification arrêtée avant la fin (coupure ?) » | Relancer l'étape 1 : tout est refait, sans risque. |
| « fichiers abîmés dans des paquets absents du dépôt local » | Noter la liste (photo), puis continuer. Ces paquets viennent de l'image DVD : ils seront réinstallés plus tard. |
| « réinstallation refusée » | Rien n'a été changé. Photo de l'écran, puis continuer. |
| « rien n'a changé : une session reste ouverte avec … » | Sur l'écran du nœud, taper `exit` pour fermer la session, puis relancer l'étape 2. |
| « changement refusé par les contrôles » | Rien n'a été changé. Photo du message au-dessus, puis continuer. |
| « cluster-calcul-essai.bundle absent de la clé » | Faire la copie sur le Mac (voir « Avant la séance »), ou garder l'étape 4 pour la séance 8. |
| « retransmissions » | Changer le câble de `noeud04`, ou son port du switch, puis relancer l'étape 5. |
| « achour n'entre pas par clé : … garde sudo » | Relancer l'étape 2 pour ce nœud, puis l'étape 6. |
| « … garde sudo (mot de passe d'achour refusé …) » | Relancer l'étape 6 ; si le mot de passe marche sur le nœud lui-même : choix 9, puis étape 6. |
| Autre problème | M'envoyer une photo de l'écran. |

## Ce que la séance modifie sur les postes

- **`noeud02` et `noeud03`** :
  - les paquets dont un fichier est abîmé (vide, absent ou coupé) sont réinstallés depuis `/srv/depot`, à la même version ;
  - un fichier de configuration abîmé est rangé dans `/var/tmp/seance7/mis_de_cote`, puis remis par le paquet ; un fichier de configuration modifié exprès est gardé tel quel ;
  - les relevés de la vérification sont dans `/var/tmp/seance7`, puis copiés sur la clé.
- **Les quatre nœuds** :
  - compte `achour` : numéro 1000, groupe 1000, membre de `sudo`, même mot de passe que sur le maître, clé SSH du maître ;
  - amara, touati, maalla et bhouri passent au numéro 1001 (groupe 1001) ; ils gardent leurs fichiers, leur mot de passe et la clé du maître ; ils perdent sudo à l'étape 6 ;
  - un dossier `~/seance7` avec les fichiers de la séance.
- **Maître** :
  - `achour` ne change pas et reste administrateur ;
  - `~/.ssh/config` : `ssh noeud01` entre avec `achour` (ancien fichier : `~/.ssh/config.avant-seance7`) ;
  - dépôt Git `/srv/git/cluster-calcul-essai.git` : l'historique de GitHub, plus un commit « Séance 7 » signé « Équipe cluster ESSAI ».
- **Ne change pas** : `root` (verrouillé, ce que vérifie l'étape 6), le serveur SSH, MUNGE, Slurm et NFS.

## Ce qui a été testé

Le script a été essayé sur cinq postes Debian 13 simulés, dans l'état laissé par la séance 6, avec des fichiers abîmés comme après la coupure : sur `noeud02` et `noeud03`, 5 fichiers vidés (dont un fichier de configuration), 1 supprimé et 1 fichier de configuration coupé de moitié. Le déroulé complet, dans l'ordre 1, 2, 3, 1, 4, 5, 6, 7, 8, a réussi : les 7 fichiers ont été réparés. Pannes volontaires :

- un nœud éteint (étapes 1 et 2) ;
- un mot de passe refusé trois fois : `touati` (étape 1), `maalla` (étape 2), `achour` sur `noeud01` (étape 6) ;
- une coupure de courant de `noeud02` pendant la réinstallation ;
- une session restée ouverte sur `noeud04` pendant le changement de compte ;
- un changement de compte coupé au milieu sur `noeud01` ;
- le fichier `cluster-calcul-essai.bundle` absent de la clé ;
- un fichier abîmé dans un paquet absent du dépôt local ;
- les étapes 1, 2, 4 et 6 relancées deux fois.

Chaque fois, le script l'a signalé ; l'étape relancée a terminé le travail, sauf pour le fichier hors du dépôt, signalé « à revoir ». Les postes simulés sont rapides : la vérification y prend 15 s, contre 2 à 6 minutes prévues sur ces disques.

## Après la séance

- M'envoyer la photo du bilan et le dossier `resultats_seance7` de la clé (au moins `journal_seance7.txt` et `bilan_seance7.txt`), avec les heures et les présents de la feuille de séance. Je complète alors le journal de bord.
- Sur le Mac, ramener le commit du maître sur GitHub :

```
cd ~/cluster-calcul-essai
CLE="$(dirname "$(ls -d /Volumes/*/kit_depot 2>/dev/null | head -n 1)")"; echo "Clé : $CLE"
git pull "$CLE/resultats_seance7/git/cluster-calcul-essai_maitre.bundle" main
git push
```

- Cahier des charges : remplacer « comptes nominatifs » par le compte unique `achour`, choisi le 23 novembre.
