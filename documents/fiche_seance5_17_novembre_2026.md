# Séance 5 : mardi 17 novembre 2026, 13 h 20 à 14 h 20

**Objectif** : piloter les quatre nœuds depuis le maître. Après la séance, une commande tapée une seule fois sur le maître suffit pour tous les postes.

Tout se fait sur le **maître**, avec le script `seance5.sh`. Il affiche un menu ; on tape le numéro d'une étape, puis Entrée. Chaque étape vérifie elle-même son résultat et affiche **RÉUSSI** ou **ÉCHEC**, avec la marche à suivre.

## Avant la séance

- Copier sur une clé USB ordinaire (pas la clé d'installation Debian), à la racine, les deux fichiers : `seance5.sh` et `smartmontools_7.4-3_amd64.deb`.
- Connaître les cinq mots de passe :

| Poste | Compte |
|---|---|
| `maitre` | `achour` |
| `noeud01` | `amara` |
| `noeud02` | `touati` |
| `noeud03` | `maalla` |
| `noeud04` | `bhouri` |

- Rôles proposés : une personne au clavier du maître ; une personne qui suit la fiche, note les heures sur la feuille de séance et prend les photos.

## Démarrage (13 h 20)

1. Allumer le maître, puis les quatre nœuds. Ouvrir la session `achour` sur le maître.
2. Brancher la clé USB et l'ouvrir dans le gestionnaire de fichiers.
3. Dans la fenêtre de la clé : clic droit, puis « Open Terminal Here » (ou « Ouvrir un terminal ici »).
4. Si le clavier tape de travers (a et q échangés, par exemple), taper d'abord `setxkbmap fr`. Avec ce défaut, il faut appuyer sur les touches : s e t x k b , q p espace f r.
5. Taper `ls` : la liste doit montrer `seance5.sh`. Sinon, taper `cd /media/achour/*/` et recommencer.
6. Taper `bash seance5.sh` : le menu s'affiche.

## Déroulé

| Heure | Choix | Ce que fait le script | Mots de passe | Réussi si |
|---|---|---|---|---|
| 13 h 25 | 1 | Clavier français à chaque ouverture de session | — | « clavier français » |
| 13 h 27 | 2 | Noms des postes dans `/etc/hosts` du maître, puis ping de chaque nœud par son nom | `achour` | 4 fois « 0 % de pertes » |
| 13 h 30 | 3 | Clé SSH : le maître entre sur les nœuds sans mot de passe | les 4 comptes des nœuds | 4 fois « connexion sans mot de passe » |
| 13 h 40 | 4 | Sur chaque nœud : même `/etc/hosts`, installation de smartmontools, état du disque | les 4 comptes des nœuds (pour `sudo`) | 4 fois « /etc/hosts identique » et l'état du disque |
| 13 h 50 | 5 | Relevés, environ 2 minutes : fichiers de chauffe du 9 novembre, liste des paquets de chaque poste, latence (100 pings) et débit apparent par SSH | — | le tableau réseau |
| 13 h 55 | 6 | État du disque du maître | `achour`, s'il est demandé | « bon état » |
| 14 h 00 | 7 | Bilan, puis copie des résultats sur la clé | — | « fichiers copiés » ; **photo du bilan** |
| 14 h 05 | 8 | Arrêt des quatre nœuds | les 4 comptes des nœuds | 4 fois « arrêté » |
| 14 h 10 | — | Fermer le menu (0), éjecter la clé dans le gestionnaire de fichiers, puis `sudo poweroff` sur le maître | `achour` | |

Le script demande chaque mot de passe en nommant le poste et le compte. Il indique aussi la disposition du clavier du maître (fr ou us) au moment où l'on tape.

**Règles**

- Photographier l'écran à la fin de chaque étape, avant d'appuyer sur Entrée.
- Une étape en échec peut être relancée : ce qui est déjà fait est sauté, et seuls les nœuds manquants sont repris.
- Après l'étape 1, les touches des chiffres marchent avec ou sans Maj.
- Ctrl+C pendant une demande de mot de passe : le script passe au nœud suivant.
- Le débit de l'étape 5 passe par SSH : c'est une première mesure, en attendant iperf3.

## Si un message d'échec apparaît

| Message | Que faire |
|---|---|
| « ne répond pas » ou « 100 % de pertes » | Le nœud est-il allumé ? Son câble est-il branché au switch ? Puis relancer l'étape. |
| Mot de passe refusé (« Sorry, try again », « la clé n'est pas installée », « mot de passe refusé ») | Vérifier le compte dans le tableau ci-dessus. Si le mot de passe marche sur le poste lui-même : choix **9**, qui change la disposition du clavier du maître (fr ou us), puis relancer l'étape. |
| « refuse les connexions pour un moment » | Le nœud se protège après plusieurs essais refusés. Attendre une minute sans rien tenter vers lui, puis relancer l'étape 3. |
| « disque non relevé » | Noter le message, puis continuer. |
| « impossible d'écrire sur la clé » | Clé protégée ou pleine : les résultats restent dans le dossier `seance5` du maître. |
| Autre problème | M'envoyer une photo de l'écran. |

## Ce que la séance modifie sur les postes

- **Maître** :
  - clavier français à l'ouverture de session, par le fichier `~/.config/autostart/clavier-fr.desktop` ; l'écran de connexion ne change pas, et le mot de passe s'y tape comme avant ;
  - `/etc/hosts` remplacé, l'ancien fichier étant gardé sous `/etc/hosts.avant-seance5` ;
  - clé SSH `~/.ssh/id_ed25519` et comptes des nœuds dans `~/.ssh/config` : `ssh noeud01` suffit ;
  - smartmontools installé.
- **Nœuds** :
  - `/etc/hosts` identique à celui du maître, l'ancien fichier étant gardé ;
  - clé du maître ajoutée à `~/.ssh/authorized_keys` ;
  - smartmontools installé ;
  - un dossier `~/seance5` avec les fichiers de la séance.

## Après la séance

M'envoyer la photo du bilan et le dossier `resultats_seance5` de la clé (au moins `journal_seance5.txt` et `bilan_seance5.txt`), avec les heures et les présents de la feuille de séance. Je complète alors le journal de bord.
