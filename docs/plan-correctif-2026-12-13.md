# Plan correctif RobAir (13/12/2026)

Date : 13/12/2026. Soutenance dans 2 jours (J5), mardi 15/12.
Lecteur : Manaia (implémente et commite). Architecte : Samuel.
Source unique des constats : `docs/audit-securite-2026-12-13.md`. Les identifiants, sévérités et `fichier:ligne` ci-dessous viennent de cet audit.

## 1. Base de travail et vérification

- Base : branche `feat/redesign-liquid-glass` (commit `4c5b3e0`), qui contient `chore/cible-mac`. L'audit a été fait sur `chore/cible-mac` au commit `e63db48`.
- Une branche par lot, créée à partir de cette base.
- Vérification de chaque lot, dans cet ordre :
  1. `swift build` et `swift test` dans RobAirKit.
  2. `xcodebuild` des schémas Centrale (macOS) et RobAir (iOS), avec `CODE_SIGNING_ALLOWED=NO`.
  3. Un essai réel iPhone + Mac.

## 2. Récapitulatif

Les efforts sont des estimations.

| Lot | Constats | Sévérité max | Effort estimé | Quand |
|---|---|---|---|---|
| 0 | N-1, C-12, C-13, C-15 | Haute (N-1) | environ 1 h | Avant la soutenance |
| 1 | F1, N-2, F3, F4, S-3 | Moyenne | 1,5 à 2 j | Après la soutenance |
| 2 | F2, F5, F6, C-10, C-11, S-4, S-5 | Moyenne (F2) | environ 1 j | Après la soutenance |
| 3 | C-3, C-4, C-7, C-8, N-3, N-4, N-5, poll rapide en alerte, S-1, S-2 | Moyenne | environ 1,5 j | Après la soutenance |
| 4 | C-9 | Basse | environ 0,5 j | Après la soutenance |

## 3. Lot 0 : avant la soutenance

Risque faible. Aucun changement de protocole.
Règle : rien qui touche l'appairage ou la crypto avant le 15/12.

| Constat | Sévérité | Action |
|---|---|---|
| N-1 | Haute | Appliquer le patch déjà prêt (voir ci-dessous) |
| C-12 | Basse | `scripts/cleanup.sh` : nettoyer aussi le conteneur et le trousseau de la centrale |
| C-13 | Info | `scripts/setup.sh` : valider la valeur de TEAM |
| C-15 | Info | Aligner la cible de déploiement iOS sur 17.6 (écart avec le projet, `project.xcproj`) |

**N-1 (CentraleModel.swift:113-116, :141).** Le relais n'est interrogé que si `alertActive`. Une alerte venue d'un autre réseau reste donc invisible.
- Patch : `fix-n1-poll-relais.patch` (branche `fix/n1-poll-relais`).
- Il fait interroger le relais en permanence (minuteur de 30 s). Un drapeau `relayPollInFlight` évite les chevauchements.
- Testé : 105 tests verts, build Centrale OK. Il s'applique sur `4c5b3e0`.
- Commande : `git apply fix-n1-poll-relais.patch`
- Reste à faire : relecture, commit, PR, mise à jour de J2 §2.2.
- Non inclus : « plus vite pendant une alerte » (voir Lot 3).

## 4. Lot 1 : appairage et authentification

Branche : `fix/f1-n2-appairage`. Après la soutenance.
**Casse la compatibilité** : les deux apps se mettent à jour ensemble et il faut ré-appairer.

| Constat | Sévérité | Preuve |
|---|---|---|
| F1 | Moyenne | Pairing.swift:118-125 ; CentraleModel.swift:198-226 |
| N-2 | Moyenne | CentraleModel.swift:285-293, :313-318 ; ChannelServer.swift:217-221 |
| F3 | Basse | Handshake.swift:171-180 ; CentraleModel.swift:146-155 |
| F4 | Basse | Challenges.swift:148-153 |
| S-3 | Moyenne | CentraleModel.swift:236-240 ; DashboardView.swift:210 |

**F1 : engagement + SAS à 8 chiffres.**
1. L'iPhone envoie d'abord un hash de ses clés publiques, avec séparation de domaine, plus un nonce de 32 octets.
2. Le Mac répond.
3. L'iPhone révèle ses clés et son nonce.
4. Le Mac vérifie la révélation contre l'engagement. Sinon, rejet.
5. Le nonce entre dans le calcul du SAS.
6. SAS = valeur sur au moins 5 octets, modulo 10^8, affiché en 4+4 dans `PairingView` (iOS) et `PairingSheet` (Mac).

Piste de l'audit, à garder : le Mac n'enregistre l'appairage qu'après un accusé signé par la clé de l'iPhone.

**N-2 : authentifier la demande de secours.** Signature ou MAC avec une clé déjà partagée. Sans authentification valide, la demande est rejetée avant d'occuper le créneau. L'audit propose aussi : ne compter dans le quota que les demandes acceptées, libérer le créneau à 120 s ou à la fermeture de la connexion.

**F3.** Le Mac ne signe le ClientHello que pour un iPhone appairé ou pendant une session d'appairage ouverte.

**F4.** Code de secours d'au moins environ 40 bits, ou limite de tentatives.

**S-3 (relevé par Samuel, 14/12) : « Oublier cet iPhone » sans authentification.** Le bouton de la Centrale retire le capteur de la surveillance (appairage effacé, boîte du relais fermée, alerte levée) sans confirmation ni Touch ID. Quelqu'un qui a accès au Mac déverrouillé peut donc couper la surveillance. C'est l'équivalent côté Mac de RT-2. Correctif : exiger Touch ID (session opérateur ne suffit pas, comme pour les autres actions sensibles), puis journaliser.

Tests attendus :
- une révélation falsifiée est rejetée ;
- le SAS fait 8 chiffres ;
- une demande de secours non signée est rejetée.

## 5. Lot 2 : stockage et secrets locaux

Branche : `fix/stockage`. Après la soutenance.

| Constat | Sévérité | Preuve | Correctif attendu (audit) |
|---|---|---|---|
| F2 | Moyenne | KeychainStore.swift:40, :58-63 ; MacStores.swift:53-58 | Voir ci-dessous. Symptôme observé par Samuel le 14/12 : la Centrale demande l'accès au trousseau dès le lancement. |
| F5 | Basse | VaultStore.swift ; Bytes.swift:88-92 | Constat : effacement mémoire au mieux (limite documentée). L'audit ne donne pas de correctif. À décider avec Samuel. |
| F6 | Basse | AppModel.swift:273-276, :374-386, :508-523 | Constat : désarmement local reposant sur un booléen Face ID (appareil jailbreaké). L'audit ne donne pas de correctif. À décider avec Samuel. |
| C-10 | Basse | project.xcproj ; VaultStore.swift:53 | Constat : pas d'entitlement de protection des données par défaut (cible iOS). Correctif implicite : ajouter cet entitlement. |
| C-11 | Basse | TelemetrySender.swift:134 | Constat : `ackSecret` en clair dans la file de télémétrie. Correctif implicite : le protéger. |
| S-4 | Basse | MacStores.swift:48-54 ; DashboardView.swift:188 | Repli de K_id_Mac sur une clé logicielle sans accord de l'opérateur. Il est écrit dans le journal système et affiché dans la ligne « Clé maîtresse » du tableau de bord, mais sans alerte visible. Correctif : bandeau « protection réduite », ou refuser le repli sans accord explicite. À traiter avec F2. |
| S-5 | Basse | MacStores.swift:178, :197-202, :207, :232 | La clé de signature du journal est logicielle et rangée dans le même service Keychain (`robair.mac.journal`) que l'ancre. Un administrateur du Mac peut réécrire le journal et l'ancre ensemble. Correctif à terme : signer avec une clé Secure Enclave, ou copier l'ancre au relais. |

**F2 (correctif de l'audit).**
- Ajouter l'entitlement `keychain-access-groups`.
- Interdire le repli pour les éléments protégés par `.userPresence` ou `.biometry` : renvoyer une erreur au lieu de basculer.
- Supprimer le drapeau global.
- Afficher « stockage dégradé ».
- Confirmé par le test de bout en bout de Samuel (14/12) : la bascule silencieuse de `KeychainStore.swift:59` déclenche une demande d'accès au trousseau au lancement de la Centrale. Une erreur claire est préférable à une bascule.
- Si un build a déjà basculé : rotation de K_id_Mac (ré-appairage) et de K_enc, environ 1 jour de plus.

L'audit ne détaille pas le correctif de F5, F6, C-10 et C-11. Les lignes « implicite » sont une lecture du constat, pas une consigne de l'audit.

## 6. Lot 3 : réseau, relais, BLE, télémétrie

Branche : `fix/reseau-ble`. Après la soutenance.

| Constat | Sévérité | Preuve |
|---|---|---|
| C-3 | Moyenne | TelemetrySender.swift ; Constants.swift:61 |
| C-4 | Moyenne | CentraleModel.swift:112-113 |
| C-7 | Moyenne | Constants (UUID) ; J3 R-1 |
| C-8 | Moyenne | LocationTracker.swift:19, :31-43 |
| N-3 | Basse | CentraleModel.swift:418-425 |
| N-4 | Basse | Telemetry.swift:83-102 |
| N-5 | Basse | CentraleModel.swift:453-459 |
| Poll rapide en alerte | (complément de N-1) | Constants.swift (`relayPollInterval`) |
| S-1 | Basse | BeaconModeView.swift:31 ; BeaconModel.swift |
| S-2 | Info | relay/robair_relay.py:198 |

- Poll rapide : interroger le relais plus vite pendant une alerte. N-1 le prévoit dans l'audit (§3 a) mais son patch ne l'inclut pas.
- Piste de l'audit pour C-3 et C-4 : le poll permanent de N-1 prépare le traitement « silence = alerte ».
- L'audit ne détaille pas de correctif pour C-3, C-4, C-7, C-8, N-3, N-4, N-5. À cadrer avec Samuel avant de coder.
- Rappel : N-3 = un message du relais est supprimé même si son traitement échoue.
- **S-1 (test de Samuel, 14/12) :** le mode Balise affiche « Balise active » même quand le Bluetooth est coupé ou refusé. Le texte est écrit en dur et `BeaconModel` n'expose pas l'état du Bluetooth. Pas une faille : le Capteur détecte quand même la rupture (fail-safe). Mais l'écran trompe l'utilisateur. Correctif : publier l'état de `CBPeripheralManager` (allumé, éteint, refusé) et l'afficher.
- **S-2 (test de Samuel, 14/12) :** un corps de requête de plus de 6 Ko (`MAX_BODY`) reçoit une 400 au lieu d'une 413. Un message décodé de plus de 4 Ko reçoit déjà une 413 (ligne 267). Correctif : distinguer « trop gros » de « JSON invalide » dans `read_json`, avec un test. Aucun impact de sécurité, diagnostic plus clair.

## 7. Lot 4 : outillage

Branche : à nommer. Après la soutenance.

| Constat | Sévérité | Action |
|---|---|---|
| C-9 | Basse | Scan de secrets, plus une CI GitHub Actions minimale qui lance build et tests (`.github/` est vide de ces contrôles) |

## 7 bis. Évolution proposée (hors correctifs)

**App Intent « Armer RobAir » (idée de Samuel, 14/12).** Un Raccourci pour armer depuis Siri ou l'écran d'accueil.
- L'intent **arme seulement**, il ne désarme jamais : désarmer passe toujours par Face ID dans l'app (sinon on recrée RT-2).
- L'armement garde la vérification de la balise : sans balise présente, l'intent échoue avec un message clair.
- Après les lots 1 à 3, si le temps le permet.

## 8. Ce qui ne se corrige pas en code

À présenter en soutenance comme des limites assumées, avec la mitigation possible.

| Constat | Nature | Mitigation possible |
|---|---|---|
| C-1 (Haute) | Limite iOS : une app fermée de force n'est jamais relancée | Silence = alerte : le Mac ou le relais lève l'alerte s'il ne reçoit aucun statut signé pendant N intervalles alors que l'état est « armé ». Pas encore codé, vient après N-1. |
| C-2 (Haute) | Conception : la balise volée avec le téléphone garde le lien intact | Déclencheur indépendant de la balise (géorepérage ou accéléromètre pendant l'armement). Ne pas prétendre couvrir le vol de l'ensemble sans ce second signal. |
| C-5 (Moyenne) | Conception : un Mac compromis lit toutes les positions (modèle J1) | Aucune dans l'audit. |
| C-6 (Moyenne) | Code du relais hors dépôt (RelayAPI.swift:77 ; CODEOWNERS) : un relais peut retenir ou supprimer sans détection | Aucune dans l'audit. |
| F7 (Basse) et R-2 | Relais BLE qui prolonge la proximité : limite assumée | Aucune dans l'audit. |
| C-14 (Info) | Corrigé. L'ancien bundle id reste dans l'historique public (R-5). | Rien à faire. |

Renvois des risques J3 vers les lots :
- R-1 (UUID BLE fixe) : traité par C-7 et N-4, Lot 3.
- R-3 (déni de service Wi-Fi local) : Lot 1 (N-2, F3).
- R-4 (repli vers l'ancien trousseau) : F2, Lot 2.

## 9. Ordre de fusion et conflits

Ordre : Lot 0, puis Lot 1, puis Lot 3, puis Lot 2, puis Lot 4.

**Point chaud : `MacApp/CentraleModel.swift`.** Il est touché par N-1 (Lot 0), le Lot 1 et le Lot 3, dans des zones différentes. Fusionner dans l'ordre ci-dessus, et relancer les tests (build, `swift test`, `xcodebuild`) à chaque étape.

## 10. Constats non placés

Aucun : les 27 constats de l'audit (N-1 à N-5, C-1 à C-15, F1 à F7) sont dans un lot ou dans la section 8. Constats relevés par Samuel le 14/12 : S-1 et S-2 au lot 3, S-3 au lot 1, S-4 et S-5 au lot 2 ; la bascule du trousseau est F2 (lot 2). Le compte de tests périmé dans la doc (103 au lieu de 105) est corrigé dans la même PR. Réserve : C-5 et C-6 n'ont aucune mitigation dans l'audit.
