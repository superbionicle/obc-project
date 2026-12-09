# ICD — Interface Control Document `obc` v1

Ce document est le contrat du projet : le firmware, la station sol et les tests s'y conforment. Il est **figé** pendant tout le parcours. C'est ton « besoin client ».

Chaque exigence porte un identifiant `[REQ-xxx-nnn]`. À partir de l'étape 14, chaque exigence doit être couverte par au moins un test qui cite son identifiant.

Le protocole est **inspiré** des standards spatiaux CCSDS 133.0-B (Space Packet) et ECSS-E-ST-70-41C (PUS-C). Il en reprend la structure et la logique, avec des simplifications assumées et signalées par **[simplifié]**. En entretien, sache dire ce qui est standard et ce qui ne l'est pas.

## 1. Conventions

- Tous les champs multi-octets sont transmis en **big-endian** (ordre réseau), comme dans CCSDS. Attention : le Cortex-M4 et ton Mac sont little-endian.
- Numérotation des bits à la façon CCSDS : le bit 0 est le bit de **poids fort** du premier octet.
- Types : `u8/u16/u32` non signés, `i16/i32` signés en complément à deux.
- OBT (On-Board Time) : millisecondes depuis le dernier démarrage, `u32`. Il repasse à 0 après environ 49,7 jours. **[simplifié]** (le standard utilise le format CUC).

## 2. Couche physique et délimitation

| Paramètre | Valeur |
|---|---|
| Liaison | USART2 du STM32F446RE (PA2 TX, PA3 RX), reliée au port série virtuel du ST-LINK de la Nucleo |
| Format | 115 200 bauds, 8 bits, sans parité, 1 bit de stop, sans contrôle de flux |
| Délimitation | `COBS(paquet)` suivi d'un octet `0x00` |

- **[REQ-FRM-001]** Chaque paquet est encodé en COBS (Consistent Overhead Byte Stuffing) puis suivi d'un unique octet délimiteur `0x00`. L'encodage COBS ne produit jamais d'octet `0x00`.
- **[REQ-FRM-002]** Un récepteur se resynchronise sur le prochain `0x00` après toute erreur (décodage COBS invalide, trame trop longue, paquet invalide).
- **[REQ-FRM-003]** Un récepteur rejette sans planter toute trame encodée de plus de 258 octets (hors délimiteur), et toute trame vide.
- **[REQ-FRM-004]** Une erreur de décodage COBS est comptée (compteur `parserErrorCount`) et la trame est ignorée silencieusement.

## 3. Paquet (CCSDS Space Packet)

```
+----------------------- en-tête primaire (6 octets) -----------------------+
| Version | Type | Sec.Hdr | APID    | Seq.Flags | Seq.Count | Data Length |
|  3 bits | 1 b  |  1 bit  | 11 bits |  2 bits   |  14 bits  |   16 bits   |
+---------------------------------------------------------------------------+
| En-tête secondaire PUS | Données applicatives | PEC (CRC-16, 2 octets)    |
+---------------------------------------------------------------------------+
```

| Champ | Valeur |
|---|---|
| Version | toujours `0` |
| Type | `0` = TM (bord → sol), `1` = TC (sol → bord) |
| Sec.Hdr | toujours `1` (en-tête secondaire PUS présent) |
| APID | `0x010` pour l'application OBC. Les autres APID sont rejetés |
| Seq.Flags | toujours `0b11` (paquet non segmenté) |
| Seq.Count | TM : compteur par APID, +1 à chaque TM émise, repasse à 0 après 16 383. TC : compteur géré par le sol |
| Data Length | (nombre d'octets après l'en-tête primaire) − 1 |
| PEC | CRC-16/CCITT-FALSE calculé sur **tout le paquet sauf le PEC**, transmis en big-endian |

- **[REQ-PKT-001]** Un paquet fait au minimum 6 + 5 + 2 = 13 octets (TC sans donnée) et au maximum 256 octets.
- **[REQ-PKT-002]** Le champ Data Length doit être cohérent avec la taille réellement reçue. Sinon, erreur `INVALID_LENGTH`.
- **[REQ-PKT-003]** Le compteur de séquence TM est continu : le sol détecte les TM perdues par les trous dans Seq.Count.

### 3.1 CRC (PEC)

CRC-16/CCITT-FALSE : polynôme `0x1021`, valeur initiale `0xFFFF`, sans réflexion, sans XOR final. C'est le CRC prescrit par l'ECSS pour le PEC.

- **[REQ-PKT-004]** Vecteur de test : l'ASCII `"123456789"` donne `0x29B1`. Le CRC d'une entrée vide est `0xFFFF`.

### 3.2 En-tête secondaire TC (5 octets)

| Champ | Type | Description |
|---|---|---|
| PUS version + ack flags | u8 | 4 bits de poids fort : version PUS = `2`. 4 bits de poids faible : drapeaux d'acquittement |
| Service type | u8 | voir §4 |
| Service subtype | u8 | voir §4 |
| Source ID | u16 | identifiant de l'émetteur. Station sol = `0x0001` |

Drapeaux d'acquittement (bits de poids faible) : `0b1000` acceptation, `0b0100` démarrage, `0b0010` progression, `0b0001` fin d'exécution. Le firmware ne gère que l'acceptation et la fin d'exécution. **[simplifié]**

### 3.3 En-tête secondaire TM (11 octets)

| Champ | Type | Description |
|---|---|---|
| PUS version + time status | u8 | `0x20` (version 2, statut horloge 0) |
| Service type | u8 | |
| Service subtype | u8 | |
| Message type counter | u16 | compteur par couple (service, sous-service), part de 0 au démarrage |
| Destination ID | u16 | `0x0001` (station sol) |
| Time | u32 | OBT en ms **[simplifié]** |

## 4. Services

| Service | TC (sol → bord) | TM (bord → sol) |
|---|---|---|
| ST[1] Vérification des requêtes | — | (1,1) acceptation OK, (1,2) acceptation KO, (1,7) exécution OK, (1,8) exécution KO |
| ST[3] Housekeeping | (3,5) activer, (3,6) désactiver, (3,27) rapport ponctuel | (3,25) rapport de paramètres |
| ST[5] Événements | — | (5,1) info, (5,2) sévérité basse, (5,3) moyenne, (5,4) haute |
| ST[8] Gestion de fonctions | (8,1) exécuter une fonction | — |
| ST[17] Test | (17,1) « are you alive » | (17,2) réponse |

### 4.1 ST[1] — Vérification des requêtes

- Données d'un rapport de succès : `requestId` (4 octets) = les 4 premiers octets de l'en-tête primaire de la TC (Packet ID + Sequence Control).
- Données d'un rapport d'échec : `requestId` (4 octets) + `errorCode` (u16).

| Code | Nom | Cas |
|---|---|---|
| `0x0001` | INVALID_LENGTH | Data Length incohérent, ou données applicatives de mauvaise taille |
| `0x0002` | INVALID_CRC | PEC faux |
| `0x0003` | ILLEGAL_APID | Type ≠ TC, ou APID ≠ `0x010` |
| `0x0004` | ILLEGAL_SERVICE | Service ou sous-service non supporté |
| `0x0005` | ILLEGAL_ARGUMENT | Argument hors plage (mode inconnu, SID inconnu…) |
| `0x0006` | SELF_TEST_FAILED | Retour en NOMINAL refusé : un capteur est en défaut |
| `0x0007` | UNSUPPORTED_PUS_VERSION | Version PUS ≠ 2 |

- **[REQ-SVC-001]** Les contrôles d'acceptation sont faits dans l'ordre du tableau ci-dessus (1, 2, 3, 7, 4, 5). Le premier échec produit un TM(1,2) avec son code.
- **[REQ-SVC-002]** Les rapports d'**échec** sont toujours émis. Les rapports de **succès** ne le sont que si le drapeau correspondant est positionné dans la TC.
- **[REQ-SVC-003]** Un paquet trop court pour contenir un en-tête primaire complet est ignoré silencieusement (aucun `requestId` exploitable) et compté dans `parserErrorCount`.
- **[REQ-PERF-001]** Le TM(1,1) ou TM(1,2) est émis moins de 50 ms après la réception du dernier octet de la TC.

### 4.2 ST[3] — Housekeeping

TC(3,5), (3,6) et (3,27) portent un seul octet : `sid` (u8).

**SID 1 — système (24 octets).** Période : 1 s en NOMINAL, 10 s en SAFE.

| Champ | Type | Description |
|---|---|---|
| sid | u8 | `1` |
| validity | u8 | bit 0 : baro valide, bit 1 : IMU valide, bit 2 : marge de pile valide (poids faible = bit 0) |
| mode | u8 | 0 BOOT, 1 NOMINAL, 2 SAFE |
| bootCount | u16 | nombre de démarrages depuis la mise sous tension |
| resetCause | u8 | 0 inconnue, 1 power-on, 2 broche reset, 3 watchdog, 4 logiciel, 5 brown-out |
| uptimeSeconds | u32 | secondes depuis le démarrage |
| temperatureCdeg | i16 | température en centièmes de °C |
| pressurePa | u32 | pression en pascals |
| minStackFreeWords | u16 | plus petite marge de pile parmi les tâches, en mots de 32 bits |
| tcAcceptedCount | u16 | TC acceptées depuis le démarrage |
| tcRejectedCount | u16 | TC rejetées depuis le démarrage |
| parserErrorCount | u16 | trames ignorées (COBS invalide, trop longues, trop courtes) |

**SID 2 — IMU (18 octets).** Période : 100 ms en NOMINAL. Désactivé en SAFE.

| Champ | Type | Description |
|---|---|---|
| sid | u8 | `2` |
| validity | u8 | bit 0 : IMU valide |
| sampleTimeMs | u32 | OBT de l'échantillon |
| accelX/y/z_mg | 3 × i16 | accélération en milli-g |
| gyroX/y/z_cdps | 3 × i16 | vitesse angulaire en centi-degrés par seconde |

- **[REQ-SVC-010]** Un paramètre dont le capteur est en défaut vaut 0 et son bit de validité est à 0. Le rapport est quand même émis.
- **[REQ-PERF-002]** Période du SID 1 en NOMINAL : 1 000 ms ± 1 %. Période du SID 2 : 100 ms ± 5 %.
- **[REQ-SVC-011]** TC(3,27) produit immédiatement un TM(3,25) du SID demandé, quel que soit le mode.

### 4.3 ST[5] — Événements

Données : `eventId` (u16) + `aux` (u32).

| eventId | Nom | Sévérité | aux |
|---|---|---|---|
| `0x0001` | BOOT | (5,1) | bits 31–16 : `resetCause` ; bits 15–0 : `bootCount` |
| `0x0002` | MODE_CHANGED | (5,1), ou (5,4) si le nouveau mode est SAFE | bits 31–16 : `cause` (eventId déclencheur, ou 0 si TC) ; bits 15–8 : ancien mode ; bits 7–0 : nouveau mode |
| `0x0010` | IMU_FAULT | (5,3) | nombre d'échecs consécutifs |
| `0x0011` | BARO_FAULT | (5,2) | nombre d'échecs consécutifs |

### 4.4 ST[8] — Gestion de fonctions

Données de TC(8,1) : `functionId` (u8) + arguments.

| functionId | Nom | Arguments | Effet |
|---|---|---|---|
| `0x01` | SET_MODE | `mode` (u8) : 1 ou 2 | Demande de changement de mode. BOOT est refusé (ILLEGAL_ARGUMENT) |
| `0x02` | RESET | aucun | Reset logiciel après émission du TM(1,1). Pas de TM(1,7) |
| `0x7E` | INJECT_FAULT | `target` (u8 : 1 IMU, 2 baro), `enable` (u8) | **Build de test uniquement.** Simule un capteur en panne |
| `0x7F` | FORCE_HANG | aucun | **Build de test uniquement.** Bloque une tâche pour déclencher le watchdog |

- **[REQ-SVC-020]** Les fonctions `0x7E` et `0x7F` n'existent que si le firmware est compilé avec `OBC_TEST_FEATURES=ON`. Sinon, elles sont rejetées avec ILLEGAL_ARGUMENT.

### 4.5 ST[17] — Test

TC(17,1) sans donnée → TM(17,2) sans donnée.

## 5. Modes et FDIR

```
           self-test OK                 TC SET_MODE SAFE, ou panne capteur
  BOOT ──────────────────▶ NOMINAL ──────────────────────────────────▶ SAFE
    │                         ▲                                          │
    │ self-test KO, ou        └──────────────────────────────────────────┘
    │ 3 resets watchdog         TC SET_MODE NOMINAL (si self-test OK)
    └──────────────────────────────────────────────────────────────────▶ SAFE
```

| Mode | LED LD2 (PA5) | HK SID 1 | HK SID 2 |
|---|---|---|---|
| BOOT (0) | allumée fixe | — | — |
| NOMINAL (1) | clignote à 1 Hz | 1 s | 100 ms |
| SAFE (2) | clignote à 5 Hz | 10 s | désactivé |

- **[REQ-MOD-001]** Au démarrage, le firmware est en BOOT, émet l'événement BOOT, lance un self-test (lecture des registres d'identification des capteurs), puis passe en NOMINAL si le self-test réussit, en SAFE sinon. Durée de BOOT ≤ 2 s.
- **[REQ-MOD-002]** Chaque changement de mode émet un événement MODE_CHANGED.
- **[REQ-MOD-003]** Le retour en NOMINAL depuis SAFE se fait uniquement par TC, et seulement si un nouveau self-test réussit. Sinon : TM(1,8) avec SELF_TEST_FAILED.
- **[REQ-FDIR-001]** Un capteur est déclaré en défaut après 3 lectures consécutives en échec (erreur de bus, ou identifiant incorrect). Il émet alors son événement de panne.
- **[REQ-FDIR-002]** Une panne de l'IMU en NOMINAL provoque le passage en SAFE. Une panne du baromètre n'en provoque pas : elle est seulement signalée (validité à 0 et événement).
- **[REQ-FDIR-003]** Un watchdog indépendant (IWDG) réinitialise la carte si une tâche cesse de signaler son activité. Délai entre le blocage et le reset ≤ 1,5 s. Le watchdog n'est rafraîchi que si **toutes** les tâches surveillées ont signalé leur activité depuis le dernier rafraîchissement.
- **[REQ-FDIR-004]** La cause du dernier reset et le compteur de démarrages sont conservés à travers les resets (registres de sauvegarde RTC). Après 3 resets watchdog consécutifs, le firmware démarre directement en SAFE.

## 6. Ressources et qualité

- **[REQ-RES-001]** Aucune allocation dynamique dans le firmware, ni à l'initialisation ni après. Aucun `malloc`, `new` ou allocation FreeRTOS dynamique ne doit pouvoir être lié.
- **[REQ-RES-002]** Le firmware de release occupe au plus 50 % de la flash (256 Kio) et au plus 50 % de la RAM statique (64 Kio).
- **[REQ-RES-003]** Le firmware est compilé sans exceptions ni RTTI (`-fno-exceptions -fno-rtti`).
- **[REQ-RES-004]** `libs/protocol` compile à l'identique pour l'hôte et pour la cible, sans aucune modification de son code.

## 7. Station sol

- **[REQ-GND-001]** La station sol déclare le lien **perdu** si elle ne reçoit aucune TM pendant 3 s, et **rétabli** à la première TM reçue ensuite.
- **[REQ-GND-002]** La station sol compte les TM perdues à partir des trous dans Seq.Count.
- **[REQ-GND-003]** Une TC sans TM(1,1) ni TM(1,2) au bout de 1 s est déclarée en **timeout**. Elle n'est **pas** renvoyée automatiquement : c'est l'opérateur qui décide (une TC n'est pas forcément idempotente).

## 8. Vecteurs d'or

Calculés selon ce document et vérifiés par un programme de référence indépendant. Ton code doit les produire **à l'octet près**.

**V1 — CRC.** `crc16("123456789") = 0x29B1`, `crc16("") = 0xFFFF`, `crc16({0x00}) = 0xE1F0`, `crc16({0xFF}) = 0xFF00`.

**V2 — COBS** (vecteurs de référence de l'algorithme) :

| Entrée | Encodé |
|---|---|
| `00` | `01 01` |
| `00 00` | `01 01 01` |
| `00 11 00` | `01 02 11 01` |
| `11 22 00 33` | `03 11 22 02 33` |
| `11 22 33 44` | `05 11 22 33 44` |
| `11 00 00 00` | `02 11 01 01 01` |
| 254 octets `01 02 … FE` | `FF 01 02 … FE` |

**V3 — TC(17,1).** APID `0x010`, Seq.Count 0, drapeaux acceptation + exécution (`0b1001`), source `0x0001`, sans donnée.

```
Paquet : 18 10 C0 00 00 06 29 11 01 00 01 30 6A        (PEC = 0x306A)
Fil    : 04 18 10 C0 01 05 06 29 11 01 04 01 30 6A 00
```

**V4 — Réponses du bord à V3** (OBT = 1000 ms, Seq.Count TM 0, 1, 2) :

```
TM(1,1)  : 08 10 C0 00 00 10 20 01 01 00 00 00 01 00 00 03 E8 18 10 C0 00 97 EC
TM(17,2) : 08 10 C0 01 00 0C 20 11 02 00 00 00 01 00 00 03 E8 64 1A
TM(1,7)  : 08 10 C0 02 00 10 20 01 07 00 00 00 01 00 00 03 E8 18 10 C0 00 E8 C4
```

Fil de TM(1,1) : `04 08 10 C0 01 05 10 20 01 01 01 01 02 01 01 06 03 E8 18 10 C0 03 97 EC 00`

**V5 — TC(8,1) SET_MODE SAFE.** Seq.Count 1, drapeaux `0b1001`, `functionId = 0x01`, `mode = 0x02` :

```
Paquet : 18 10 C0 01 00 08 29 08 01 00 01 01 02 78 38
Fil    : 05 18 10 C0 01 05 08 29 08 01 06 01 01 02 78 38 00
```

**V6 — Service inconnu.** TC(99,1), Seq.Count 2 : `18 10 C0 02 00 06 29 63 01 00 01 10 D1`. Réponse attendue (Seq.Count TM 3, OBT 1000) :

```
TM(1,2) : 08 10 C0 03 00 12 20 01 02 00 00 00 01 00 00 03 E8 18 10 C0 02 00 04 DE 89
```
