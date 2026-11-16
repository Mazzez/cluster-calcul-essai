---
title: "Cluster de calcul distribué à l'ESSAI"
subtitle: "Annexe : commandes exécutées et résultats des séances des 9 et 10 novembre 2026"
author: 'Mazzez Mohamed Amine, Bacem Ben Hamad et Sarra Ayadi`\\`{=latex} sous la supervision de Dr Ines Abdeljaoued-Tej'
date: "15 novembre 2026"
---

## Présentation {-}

Cette annexe accompagne le compte rendu des séances 3 et 4 du prototype, tenues au labo 5 le lundi 9 novembre 2026 (de 13 h 20 à 14 h 30, puis de 16 h à 18 h) et le mardi 10 novembre 2026 (de 13 h 20 à 14 h 10). Elle reprend, dans l'ordre, les commandes exécutées sur les postes et leurs résultats.

Conventions :

- Les commandes sont reproduites telles qu'elles ont été exécutées, et leurs sorties transcrites depuis les photos des écrans. Les saisies refusées pour une faute de frappe ne sont pas reproduites ; leurs conséquences sont indiquées à la section 4.
- `[…]` signale une sortie abrégée. Les adresses IPv6 de lien local sont notées `fe80::…/64`.
- La fonction `t` affiche la température la plus haute du processeur, en millièmes de degré : `63000` correspond à 63 °C.
- Le 9 novembre, les nœuds affichaient le temps universel, soit une heure de moins qu'à Tunis, et le maître l'heure de Tunis. Depuis le 10 novembre, les cinq postes sont à l'heure de Tunis.

| Poste | Modèle | Processeur | Disque | Interface | Adresse fixe |
|:---------|:--------------------|:--------------|:---------------------|:--------|:---------------|
| `maitre` | HP 280 G1 MT | Core i3-4160 | WD WD5000AAKX | `enp3s0` | 172.20.0.1/24 |
| `noeud01` | Dell OptiPlex 3020 | Core i5-4570 | Seagate ST500DM002 | `enp2s0` | 172.20.0.11/24 |
| `noeud02` | HP 280 G1 MT | Core i3-4160 | WD WD5000AAKX | `enp3s0` | 172.20.0.12/24 |
| `noeud03` | HP 280 G1 MT | Core i3-4160 | WD WD5000AAKX | `enp3s0` | 172.20.0.13/24 |
| `noeud04` | Dell OptiPlex 3020 | Core i5-4570 | Seagate ST500DM002 | `enp2s0` | 172.20.0.14/24 |

: Postes du prototype

Les cinq postes sont reliés par le switch du cluster, sans lien avec le réseau de l'école : un D-Link DES-1008A (version matérielle E1, n° d'inventaire 2938) à 8 ports 10/100 Mbit/s.

## 1. Séance 3 — lundi 9 novembre 2026

**Horaire** : de 13 h 20 à 14 h 30, puis de 16 h à 18 h. **Présents** : Mazzez Mohamed Amine et Sarra Ayadi.

**Objectif** : contrôler les cinq postes, puis les faire tourner 15 minutes à pleine charge, comme premier test de stabilité.

### 1.1 Contrôle des postes

Commandes exécutées sur chaque poste :

```
t() { cat /sys/devices/platform/coretemp.0/hwmon/hwmon*/temp*_input | sort -n | tail -1; }
hostname; cat /etc/debian_version; ls -d /sys/firmware/efi; id
grep -m1 'model name' /proc/cpuinfo; free -h; t
lsblk -o NAME,MODEL,SIZE,MOUNTPOINT; sudo ls /boot/efi/EFI
cat /sys/class/net/en*/speed; ip -br addr; systemctl is-active ssh; timedatectl
```

Sortie sur le maître, au contrôle refait à 17 h 26 :

```
maitre
13.7
/sys/firmware/efi
uid=1000(achour) gid=1000(achour) groups=1000(achour),24(cdrom),25(floppy),27(sudo),29(audio),30(dip),44(video),46(plugdev),100(users),101(netdev),102(scanner),106(lpadmin)
model name      : Intel(R) Core(TM) i3-4160 CPU @ 3.60GHz
               total        used        free      shared  buff/cache   available
Mem:           1.8Gi       755Mi       790Mi        73Mi       557Mi       1.0Gi
Swap:             0B          0B          0B
[t : chemin mal saisi, voir section 4]
NAME   MODEL                      SIZE MOUNTPOINT
sda    WDC WD5000AAKX-60U6AA0   465.8G
├─sda1                            487M /boot/efi
├─sda2                           93.1G /
└─sda3                          372.2G /home
sr0    hp DVD-RAM GHC0N          1024M
BOOT  debian
100
lo               UNKNOWN        127.0.0.1/8 ::1/128
enp3s0           UP             fe80::…/64
active
               Local time: Mon 2026-11-09 17:26:32 GMT
           Universal time: Mon 2026-11-09 17:26:32 UTC
                 RTC time: Mon 2026-11-09 17:26:32
                Time zone: Europe/London (GMT, +0000)
System clock synchronized: no
              NTP service: active
          RTC in local TZ: no
```

Sortie sur `noeud04`, à 16 h 29, heure de Tunis (15 h 29 à l'écran ; début de la sortie hors de la photo) :

```
[…]
               total        used        free      shared  buff/cache   available
Mem:           3.8Gi       324Mi       3.5Gi       952Ki       148Mi       3.4Gi
Swap:             0B          0B          0B
32000
NAME   MODEL                      SIZE MOUNTPOINT
sda    ST500DM002-1BD142        465.8G
├─sda1                            487M /boot/efi
└─sda2                          465.3G /
sr0    MATSHITA DVD+/-RW SW830   1024M
BOOT  debian
100
lo               UNKNOWN        127.0.0.1/8 ::1/128
enp2s0           UP             169.254.104.70/16 fe80::…/64
active
               Local time: Mon 2026-11-09 15:29:04 GMT
           Universal time: Mon 2026-11-09 15:29:04 UTC
                 RTC time: Mon 2026-11-09 15:29:04
                Time zone: Europe/London (GMT, +0000)
System clock synchronized: no
              NTP service: active
          RTC in local TZ: no
```

Sur `noeud01`, `noeud02` et `noeud03`, les sorties ont défilé hors des photos. Restent lisibles le disque et les partitions de `noeud01`, identiques à ceux de `noeud04`, et le fuseau de `noeud02` (`Europe/London`). Ces contrôles ont été refaits le 10 novembre (section 2.1). La vitesse de liaison est de 100 Mbit/s sur les cinq postes, le switch DES-1008A étant un modèle 10/100.

### 1.2 Test de stabilité : 15 minutes à pleine charge

Commandes, dans le terminal où la fonction `t` est définie :

```
for i in $(seq $(nproc)); do timeout 15m sha256sum /dev/zero & done
for m in $(seq 16); do echo $(date +%T) $(t); sleep 60; done | tee ~/chauffe.log
```

La première lance un calcul SHA-256 sur `/dev/zero` par processeur logique, soit quatre par poste, arrêté par `timeout` au bout de 15 minutes (code de sortie 124). La seconde relève chaque minute, pendant 16 minutes, la température la plus haute du processeur et l'enregistre dans `~/chauffe.log`.

Bilan, après la fin des calculs :

```
sort -n -k2 ~/chauffe.log | tail -1
cat /sys/devices/system/cpu/cpu*/thermal_throttle/*_count | sort -u
sudo dmesg --level=emerg,alert,crit,err
```

Sortie complète sur le maître, pour la seconde chauffe, faite après la correction de l'heure (section 1.4) :

```
achour@maitre:~$ t
31000
achour@maitre:~$ for i in $(seq $(nproc)); do timeout 15m sha256sum /dev/zero & done
[1] 2554
[2] 2555
[3] 2556
[4] 2557
achour@maitre:~$ for m in $(seq 16); do echo $(date +%T) $(t); sleep 60; done | tee ~/chauffe.log
17:38:30 57000
17:39:30 60000
17:40:30 61000
17:41:30 61000
17:42:30 63000
17:43:30 63000
17:44:30 63000
17:45:30 63000
17:46:30 63000
17:47:30 63000
17:48:30 63000
17:49:30 64000
17:50:30 63000
17:51:30 63000
17:52:30 63000
17:53:30 37000
[1]   Exit 124                timeout 15m sha256sum /dev/zero
[2]   Exit 124                timeout 15m sha256sum /dev/zero
[3]-  Exit 124                timeout 15m sha256sum /dev/zero
[4]+  Exit 124                timeout 15m sha256sum /dev/zero
achour@maitre:~$ sort -n -k2 ~/chauffe.log | tail -1
17:49:30 64000
achour@maitre:~$ cat /sys/devices/system/cpu/cpu*/thermal_throttle/*_count | sort -u
0
```

\newpage

Le tableau 2 donne les températures relevées sur les cinq postes. En italique, les relevés pris après la fin de la charge. Le 9 novembre, les nœuds affichaient le temps universel, une heure de moins qu'à Tunis : le tableau donne l'heure affichée au premier relevé, puis l'heure de Tunis correspondante. Les relevés de `noeud02` n'ont pas d'heure, à la suite d'une faute de frappe dans le format de date.

| Relevé | `maitre` | `noeud01` | `noeud02` | `noeud03` | `noeud04` |
|:--------------------------|------:|------:|------:|------:|------:|
| Heure affichée au 1^er^ relevé | 17:38:30 | 15:38:14 | — | 15:23:28 | 15:35:11 |
| Heure de Tunis au 1^er^ relevé | 17:38:30 | 16:38:14 | — | 16:23:28 | 16:35:11 |
| 1 | 57 | 60 | 59 | 65 | 60 |
| 2 | 60 | 62 | 60 | 66 | 62 |
| 3 | 61 | 64 | 60 | 68 | 62 |
| 4 | 61 | 64 | 60 | 65 | 62 |
| 5 | 63 | 65 | 61 | 66 | 60 |
| 6 | 63 | 64 | 61 | 67 | 61 |
| 7 | 63 | 62 | 62 | 67 | 60 |
| 8 | 63 | 64 | 62 | 65 | 60 |
| 9 | 63 | 64 | 60 | 66 | 63 |
| 10 | 63 | 63 | 61 | 66 | 61 |
| 11 | 63 | 63 | 61 | 66 | 62 |
| 12 | 64 | 65 | 62 | 65 | 62 |
| 13 | 63 | 63 | 61 | 66 | *41* |
| 14 | 63 | 65 | *41* | *39* | *38* |
| 15 | 63 | *42* | *37* | *35* | *36* |
| 16 | *37* | *38* | *35* | *35* | *35* |
| **Maximum sous charge** | **64** | **65** | **62** | **68** | **63** |

: Températures relevées chaque minute pendant la chauffe, en °C

La surveillance a démarré moins d'une minute à quatre minutes après le lancement de la charge, d'où 12 à 15 relevés sous charge selon le poste. Au repos, `t` affichait `31000` sur le maître et `32000` sur `noeud04`.

| Poste | Maximum (`sort`) | Ralentissements | Erreurs du noyau (`dmesg`) |
|:----------|:----------------------|:--------------|:------------------------------|
| `maitre` | `17:49:30 64000` | `0` | 11 lignes ACPI, de 8,8 à 9,4 s après le démarrage |
| `noeud01` | `15:51:14 65000`, soit 16 h 51 à Tunis | `0` | Aucune |
| `noeud02` | `T% 62000` | `0` | 11 lignes ACPI, de 13,0 à 13,6 s après le démarrage |
| `noeud03` | 68 °C, lu à l'écran (journal enregistré sous `~/chauffre.log`) | `0` | 11 lignes ACPI, de 10,1 à 10,8 s après le démarrage |
| `noeud04` | `15:43:11 63000`, soit 16 h 43 à Tunis | `0` | Aucune |

: Bilan de la chauffe sur chaque poste ; ralentissements thermiques lus dans `thermal_throttle`

Les onze lignes d'erreurs sont les mêmes sur les trois HP, aux horodatages près. Sur le maître :

```
[    8.763234] ACPI BIOS Error (bug): Attempt to CreateField of length zero (20240827/dsopcode-133)
[    8.763262] ACPI Error: Aborting method \_SB.WMID.WQBD due to previous error (AE_AML_OPERAND_VALUE) (20240827/psparse-529)
[    8.770054] ACPI BIOS Error (bug): Attempt to CreateField of length zero (20240827/dsopcode-133)
[    8.770072] ACPI Error: Aborting method \_SB.WMID.WQBD due to previous error (AE_AML_OPERAND_VALUE) (20240827/psparse-529)
[    9.360313] ACPI BIOS Error (bug): AE_AML_BUFFER_LIMIT, Index (0x000000050) is beyond end of object (length 0x50) (20240827/exoparg2-393)
[    9.360354] ACPI Error: Aborting method \_SB.WMID.WQBE due to previous error (AE_AML_BUFFER_LIMIT) (20240827/psparse-529)
[    9.362668] ACPI BIOS Error (bug): AE_AML_BUFFER_LIMIT, Index (0x000000050) is beyond end of object (length 0x50) (20240827/exoparg2-393)
[    9.362690] ACPI Error: Aborting method \_SB.WMID.WQBE due to previous error (AE_AML_BUFFER_LIMIT) (20240827/psparse-529)
[    9.364891] ACPI BIOS Error (bug): AE_AML_BUFFER_LIMIT, Field [D008] at bit offset/length 128/8 exceeds size of target Buffer (128 bits) (20240827/dsopcode-198)
[    9.364896] ACPI Error: Aborting method \HWMC due to previous error (AE_AML_BUFFER_LIMIT) (20240827/psparse-529)
[    9.364903] ACPI Error: Aborting method \_SB.WMID.WMAA due to previous error (AE_AML_BUFFER_LIMIT) (20240827/psparse-529)
```

Le noyau les marque « (bug) » : il les attribue au BIOS des HP, et non à Linux. Le BIOS fournit au système des tables ACPI, qui décrivent le matériel et contiennent de petits programmes exécutés par le noyau. Sur les HP, ceux de l'interface WMI, qui donne accès aux fonctions propres au constructeur comme les réglages du BIOS, comportent des erreurs : le noyau les interrompt et poursuit le démarrage. Ces erreurs ne surviennent qu'au démarrage, entre 8,8 et 13,6 s selon le poste ; elles ne sont pas réapparues pendant la charge, et les deux Dell n'en ont aucune. Elles sont sans effet sur le cluster, qui n'utilise pas ces fonctions : la température, en particulier, est lue directement dans le processeur, sans passer par ces tables.

### 1.3 Logiciels disponibles pour apt

Sur le maître :

```
achour@maitre:~$ apt-cache policy stress-ng lm-sensors smartmontools iperf3 chrony nfs-kernel-server parallel ansible munge slurm-wlm r-base | grep -E '^[a-z]|Install|Candidat'
lm-sensors:
  Installed: 1:3.6.2-2
  Candidate: 1:3.6.2-2
chrony:
  Installed: (none)
  Candidate: (none)
nfs-kernel-server:
  Installed: (none)
  Candidate: (none)
```

Pour chacun des onze logiciels prévus pour le cluster, la commande demande à apt, l'outil d'installation des logiciels de Debian, la version installée (`Installed`) et la version qu'il peut installer (`Candidate`) ; le filtre `grep` ne garde que ces deux lignes et le nom du logiciel. Seul lm-sensors est installé. Les paquets chrony et nfs-kernel-server sont connus d'apt, mais sans version à installer (`Candidate: (none)`) ; les huit autres (stress-ng, smartmontools, iperf3, parallel, ansible, munge, slurm-wlm et r-base) n'apparaissent pas du tout : apt ne les connaît pas.

Le maître n'ayant accès ni à Internet ni au réseau de l'école, apt ne peut donc installer, pour l'instant, aucun des logiciels manquants. Reste à vérifier s'ils se trouvent malgré tout sur la clé d'installation, en parcourant directement son contenu ; sinon, ils viendront du dépôt local prévu au cahier des charges.

### 1.4 Correction de l'heure du maître

L'horloge du maître avait une heure d'avance sur le temps universel : à 17 h 26, heure de Tunis, elle affichait `Universal time: 17:26:32 UTC`. Le fuseau `Europe/London` masquait ce décalage. Correction à 17 h 34 :

```
achour@maitre:~$ sudo timedatectl set-timezone Africa/Tunis
achour@maitre:~$ sudo timedatectl set-ntp false
achour@maitre:~$ sudo timedatectl set-time '2026-11-09 17:34:00'
achour@maitre:~$ timedatectl
               Local time: Mon 2026-11-09 17:34:08 CET
           Universal time: Mon 2026-11-09 16:34:08 UTC
                 RTC time: Mon 2026-11-09 16:34:09
                Time zone: Africa/Tunis (CET, +0100)
System clock synchronized: no
              NTP service: inactive
          RTC in local TZ: no
```

\needspace{9\baselineskip}

## 2. Séance 4 — mardi 10 novembre 2026

**Horaire** : de 13 h 20 à 14 h 10. **Présents** : Mazzez Mohamed Amine, Sarra Ayadi et Bacem Ben Hamad.

**Objectif** : corriger le fuseau horaire des nœuds, compléter leurs contrôles et configurer les adresses fixes du réseau du cluster.

\needspace{10\baselineskip}

### 2.1 Fuseau horaire et contrôles des nœuds

Commandes exécutées sur chaque nœud :

```
sudo timedatectl set-timezone Africa/Tunis
hostname; ls -d /sys/firmware/efi; grep -m1 'model name' /proc/cpuinfo
free -h; lsblk -d -o NAME,MODEL; cat /sys/class/net/en*/speed
systemctl is-active ssh; timedatectl
```

Sortie sur `noeud01`, à 13 h 46 :

```
noeud01
[ls : saisie erronée ; démarrage en UEFI vérifié le 7 octobre]
model name      : Intel(R) Core(TM) i5-4570 CPU @ 3.20GHz
               total        used        free      shared  buff/cache   available
Mem:           3.8Gi       304Mi       3.5Gi       956Ki       126Mi       3.5Gi
Swap:             0B          0B          0B
[lsblk : saisie erronée ; disque ST500DM002-1BD142 relevé le 9 novembre]
100
active
               Local time: Tue 2026-11-10 13:46:07 CET
           Universal time: Tue 2026-11-10 12:46:07 UTC
                 RTC time: Tue 2026-11-10 12:46:06
                Time zone: Africa/Tunis (CET, +0100)
System clock synchronized: no
              NTP service: active
          RTC in local TZ: no
```

Sortie sur `noeud02`, à 13 h 35 :

```
noeud02
/sys/firmware/efi
model name      : Intel(R) Core(TM) i3-4160 CPU @ 3.60GHz
               total        used        free      shared  buff/cache   available
Mem:           1.8Gi       311Mi       1.5Gi       956Ki       124Mi       1.5Gi
Swap:             0B          0B          0B
NAME MODEL
sda  WDC WD5000AAKX-60U6AA0
sr0  hp DVD-RAM GHC0N
cat: /sys/class/net/enp3s0/speed: Invalid argument
active
               Local time: Tue 2026-11-10 13:35:57 CET
           Universal time: Tue 2026-11-10 12:35:57 UTC
                 RTC time: Tue 2026-11-10 12:35:57
                Time zone: Africa/Tunis (CET, +0100)
System clock synchronized: no
              NTP service: active
          RTC in local TZ: no
```

Sortie sur `noeud03`, à 13 h 38 :

```
noeud03
/sys/firmware/efi
model name      : Intel(R) Core(TM) i3-4160 CPU @ 3.60GHz
               total        used        free      shared  buff/cache   available
Mem:           1.8Gi       329Mi       1.5Gi       968Ki       125Mi       1.5Gi
Swap:             0B          0B          0B
NAME MODEL
sda  WDC WD5000AAKX-60U6AA0
sr0  hp DVD-RAM GHC0N
100
active
               Local time: Tue 2026-11-10 13:38:47 CET
           Universal time: Tue 2026-11-10 12:38:47 UTC
                 RTC time: Tue 2026-11-10 12:38:47
                Time zone: Africa/Tunis (CET, +0100)
System clock synchronized: no
              NTP service: active
          RTC in local TZ: no
```

\needspace{18\baselineskip}

Sortie sur `noeud04`, à 13 h 32 :

```
noeud04
/sys/firmware/efi
model name      : Intel(R) Core(TM) i5-4570 CPU @ 3.20GHz
               total        used        free      shared  buff/cache   available
Mem:           3.8Gi       313Mi       3.5Gi       956Ki       125Mi       3.4Gi
Swap:             0B          0B          0B
NAME MODEL
sda  ST500DM002-1BD142
sr0  MATSHITA DVD+/-RW SW830
100
active
               Local time: Tue 2026-11-10 13:32:51 CET
           Universal time: Tue 2026-11-10 12:32:51 UTC
                 RTC time: Tue 2026-11-10 12:32:50
                Time zone: Africa/Tunis (CET, +0100)
System clock synchronized: no
              NTP service: active
          RTC in local TZ: no
```

Les quatre nœuds affichent l'heure de Tunis sans autre réglage : leurs horloges étaient justes en temps universel. Sur `noeud02`, l'interface réseau était éteinte au moment du contrôle (`Invalid argument`) ; elle est active depuis la configuration de l'adresse fixe (section 2.2).

### 2.2 Adresses fixes

Sur le maître, qui passe par NetworkManager :

```
achour@maitre:~$ sudo nmcli con add type ethernet ifname enp3s0 con-name cluster ipv4.method manual ipv4.addresses 172.20.0.1/24
Connection 'cluster' (01b79871-ffe1-442c-bce6-4abf95d1a851) successfully added.
achour@maitre:~$ sudo nmcli con up cluster
Connection successfully activated (D-Bus active path: /org/freedesktop/NetworkManager/ActiveConnection/7)
```

Sur chaque nœud, l'interface est déclarée en adresse fixe dans `/etc/network/interfaces`, sur le modèle suivant (ici pour `noeud04`), puis le nœud est redémarré avec `sudo reboot` :

```
allow-hotplug enp2s0
iface enp2s0 inet static
    address 172.20.0.14/24
```

Les fichiers modifiés n'ont pas été photographiés ; le résultat est vérifié après le redémarrage :

```
amara@noeud01:~$ ip -br addr
lo               UNKNOWN        127.0.0.1/8 ::1/128
enp2s0           UP             172.20.0.11/24 fe80::…/64

touati@noeud02:~$ ip -br addr
lo               UNKNOWN        127.0.0.1/8 ::1/128
enp3s0           UP             172.20.0.12/24 fe80::…/64

maalla@noeud03:~$ ip -br addr
lo               UNKNOWN        127.0.0.1/8 ::1/128
enp3s0           UP             172.20.0.13/24 fe80::…/64

bhouri@noeud04:~$ ip -br addr
lo               UNKNOWN        127.0.0.1/8 ::1/128
enp2s0           UP             172.20.0.14/24 fe80::…/64
```

### 2.3 Test de connectivité depuis le maître

```
achour@maitre:~$ for i in 11 12 13 14; do ping -c 3 -q 172.20.0.$i | grep loss; done
3 packets transmitted, 3 received, 0% packet loss, time 2032ms
3 packets transmitted, 3 received, 0% packet loss, time 2044ms
3 packets transmitted, 3 received, 0% packet loss, time 2042ms
3 packets transmitted, 3 received, 0% packet loss, time 2044ms
```

Le maître joint les quatre nœuds, sans perte de paquets.

\needspace{20\baselineskip}

## 3. Synthèse au regard du cahier des charges

| Critère (cahier des charges, version 5) | Niveau visé | Résultat | Remarque |
|:-----------------------------|:------------------|:------------------|:---------------------------|
| FC2 : postes en service | Au moins 4 sur 5 | 5 sur 5 | Test court de 15 minutes |
| FC2 : plantages | Aucun | Aucun | |
| FC2 : température du processeur sous charge | Moins de 80 °C | De 62 à 68 °C au plus | Aucun ralentissement thermique |
| FC2 : mémoire disponible des nœuds au repos | 3 Gio par Dell, 1,3 Gio par HP | 3,4 et 3,5 Gio (Dell), 1,5 Gio (HP) | Conforme sur les quatre nœuds |
| FC1 : paquets perdus | 0 % | 0 % | Trois paquets du maître vers chaque nœud |
| FC1 : débit entre deux postes | Au moins 900 Mbit/s | Liaison limitée à 100 Mbit/s | Switch 10/100 ; débit à mesurer avec iperf3 |
| FC1 : débit de tous les nœuds vers le maître | Valeur mesurée | Non mesuré | Après installation d'iperf3 |

: Premiers résultats au regard des critères FC1 et FC2

Ces valeurs viennent d'un test court. La charge prolongée, une nuit avec stress-ng, et les mesures de débit avec iperf3 restent à faire, une fois ces logiciels installés depuis le dépôt local.

## 4. Incidents et corrections

- **Fonction `t` du maître (9 novembre)** : chemin d'abord mal saisi (`coretemp.0/howmon*`, puis `coretemp.0/hwmon*`). La première chauffe du maître, de 16 h 14 à 16 h 29, n'a donc relevé aucune température. Après correction, `t` affichait `31000`, et la chauffe a été refaite de 17 h 38 à 17 h 53.
- **Mode de démarrage du maître (9 novembre)** : contrôle d'abord mal saisi (`ls-d`, puis `/sys/frimware/efi`), refait à 17 h 26 avec le résultat `/sys/firmware/efi`.
- **Relevés de `noeud02` et `noeud03` (9 novembre)** : format de date mal saisi sur `noeud02` (`+T%`), d'où des relevés sans heure ; journal de `noeud03` enregistré sous `~/chauffre.log`, d'où des températures lues à l'écran.
- **Clavier du maître (9 novembre)** : disposition française appliquée pour la session avec `setxkbmap fr` ; réglage permanent à faire.
- **Fuseau horaire** : `Europe/London` sur les postes à l'installation ; corrigé sur le maître le 9 novembre et sur les nœuds le 10 novembre.
- **Adresses des nœuds (10 novembre)** : la commande `nmcli`, propre au maître, a d'abord été lancée sur les nœuds (`sudo: nmcli: command not found`) ; leurs adresses ont été réglées dans `/etc/network/interfaces`.
- **Interface de `noeud02` (10 novembre)** : éteinte au contrôle (`Invalid argument`), active après la configuration de l'adresse fixe.
