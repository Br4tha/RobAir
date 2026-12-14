# Audit de sécurité RobAir, version 2 (13/12/2026)

> Version 2 de l'audit red team J3 de Manaia Logologofolau (27/11/2026, `docs/audit-red-team-J3.md`). Même grille ; on y ajoute l'état des risques R-1 à R-5, les nouveaux constats et un correctif proposé pour N-1, à relire et à committer par Manaia.

## 1. Périmètre et méthode

- Date : 13/12/2026. Branche `chore/cible-mac`, commit `e63db48`. Lecture seule, aucun secret recopié.
- Méthode : skills securitymaxxing (security-review-method, injection, api, authz), en 3 volets : (1) configuration, secrets, dépendances, STRIDE ; (2) réseau, parsing, contrôle d'accès ; (3) cryptographie et appairage.
- Référence : `docs/audit-red-team-J3.md` (colonne « J3 » : risque déjà connu, R-x).
- Limites : code du relais absent du dépôt ; arrêt forcé iOS et build sans entitlement non testés sur matériel ; Handshake et Pairing relus par le volet 3 seulement.
- « Confirmé » = tracé dans le code. « Plausible » = conditionnel ou non testé sur appareil.

## 1 bis. État des risques résiduels de J3

| Risque J3 | Objet | État au 13/12 | Constats liés |
|---|---|---|---|
| R-1 | UUID de service BLE fixe (pistage) | Non corrigé | C-7, F7, N-4 |
| R-2 | Relais radio prolongeant la proximité | Limite assumée, inchangée | F7 |
| R-3 | Déni de service sur le Wi-Fi local | Toujours ouvert, et élargi | N-2, F3 |
| R-4 | Repli vers l'ancien trousseau macOS | Confirmé, non corrigé | F2 |
| R-5 | Bundle id en dur, cible Mac absente | Corrigé ; l'ancien id reste dans l'historique public | C-14 |

## 2. Constats par sévérité

| ID | Sévérité | Constat | Preuve | J3 ou nouveau | Statut |
|---|---|---|---|---|---|
| N-1 | Haute | Alerte arrivée par le relais jamais relevée : le relais n'est interrogé que si `alertActive` | CentraleModel.swift:113-116, :141 | Nouveau | Confirmé ; correctif proposé (§3 a) |
| C-1 | Haute | Fermeture forcée de l'app iPhone : surveillance coupée sans alerte | BeaconLink.swift:49 ; BeaconPeripheral.swift:39 ; CentraleModel.swift:500-509 | Nouveau | Plausible (non testé appareil) |
| C-2 | Haute | Balise volée avec le téléphone : lien intact, aucune alerte | Constants.swift:46-57 | Nouveau | Confirmé (conception) |
| F1 | Moyenne | SAS d'appairage à 6 chiffres sans engagement préalable | Pairing.swift:118-125 ; CentraleModel.swift:198-226 | Nouveau | Plausible |
| F2 | Moyenne | Repli silencieux vers l'ancien trousseau macOS : ACL Touch ID et ThisDeviceOnly perdus | KeychainStore.swift:40, :58-63 ; MacStores.swift:53-58 | J3 (R-4), non corrigé | Confirmé |
| N-2 | Moyenne | Demande de secours non signée : occupe l'unique créneau et épuise le quota | CentraleModel.swift:285-293, :313-318 ; ChannelServer.swift:217-221 | Partiel (R-3) | Confirmé |
| C-3 | Moyenne | Mode avion ou coupure données : l'alerte reste dans la file locale | TelemetrySender.swift ; Constants.swift:61 | Nouveau (limite J1) | Confirmé |
| C-4 | Moyenne | Mac en veille : relais non interrogé | CentraleModel.swift:112-113 | Nouveau | Confirmé |
| C-5 | Moyenne | Mac compromis : lecture de toutes les positions | Modèle J1 | Nouveau | Confirmé (conception) |
| C-6 | Moyenne | Relais qui retient ou supprime sans détection ; code serveur hors dépôt | RelayAPI.swift:77 ; CODEOWNERS | Nouveau | Confirmé |
| C-7 | Moyenne | UUID de service BLE fixe : pistage du porteur | Constants (UUID) ; J3 R-1 | J3 (R-1), non corrigé | Confirmé |
| C-8 | Moyenne | Localisation arrière-plan fragile (WhenInUse seul) après relance BLE | LocationTracker.swift:19, :31-43 | Nouveau | Plausible |
| N-3 | Basse | Message du relais supprimé même si son traitement échoue | CentraleModel.swift:418-425 | Nouveau | Confirmé |
| N-4 | Basse | Identifiant iPhone stable et en clair dans chaque enveloppe | Telemetry.swift:83-102 | Partiel (R-1, R-3) | Confirmé |
| N-5 | Basse | Journal des refus limité à 1 entrée / 5 s : du bruit masque une attaque | CentraleModel.swift:453-459 | Nouveau | Confirmé |
| F3 | Basse | Le Mac signe pour tout ClientHello pendant la session opérateur (DoS) | Handshake.swift:171-180 ; CentraleModel.swift:146-155 | Proche de R-3 | Confirmé |
| F4 | Basse | Code court de secours sur environ 20 bits | Challenges.swift:148-153 | Nouveau | Confirmé |
| F5 | Basse | Effacement mémoire du coffre au mieux | VaultStore.swift ; Bytes.swift:88-92 | Nouveau (limite documentée) | Confirmé |
| F6 | Basse | Désarmement local reposant sur un booléen Face ID (appareil jailbreaké) | AppModel.swift:273-276, :374-386, :508-523 | Nouveau | Plausible |
| F7 | Basse | Relais BLE prolongeant la proximité ; UUID fixe | Beacon.swift:8-10 ; BeaconLink.swift:71-87 | J3 (R-2, R-1) | Confirmé |
| C-9 | Basse | Dépôt public sans scan de secrets ni CI | .github/ | Nouveau | Confirmé |
| C-10 | Basse | Pas d'entitlement de protection des données par défaut (cible iOS) | project.xcproj ; VaultStore.swift:53 | Nouveau | Confirmé |
| C-11 | Basse | ackSecret en clair dans la file de télémétrie | TelemetrySender.swift:134 | J3 | Confirmé |
| C-12 | Basse | cleanup.sh laisse conteneur et trousseau de la centrale | scripts/cleanup.sh | Nouveau | Plausible |
| C-13 | Info | TEAM non validé par setup.sh | scripts/setup.sh | Nouveau | Confirmé |
| C-14 | Info | Ancien bundle id personnel dans l'historique public | J3 R-5 | J3 (R-5), corrigé | Confirmé |
| C-15 | Info | Écart de cible de déploiement iOS 17.6 / projet 27.2 | project.xcproj | Nouveau | Confirmé |

## 3. Trois correctifs prioritaires

**a. N-1 : poll permanent du relais (effort : 0,5 jour).** Interroger le relais toutes les 30 à 60 s en continu, plus vite pendant une alerte, et plus seulement quand `alertActive`. C'est le cas d'usage exact du relais : aujourd'hui, une alerte venue d'un autre réseau reste invisible jusqu'à un clic manuel ou un redémarrage. Ajouter un test (Mac hors du Wi-Fi de l'iPhone). Ce même poll prépare le traitement de C-1, C-3 et C-4 (silence = alerte).

**Correctif proposé (branche locale `fix/n1-poll-relais`, non commitée, transmise en patch `fix-n1-poll-relais.patch`).** Le minuteur de 30 s interroge le relais en permanence, et plus seulement si `alertActive`. Un drapeau `relayPollInFlight` empêche deux interrogations de se chevaucher. Le commentaire de `relayPollInterval` (Constants.swift) signale l'écart avec J2 §2.2. Deux fichiers, 6 lignes ajoutées et 2 retirées. Vérifié le 13/12 : `swift build` OK, `swift test` 105 tests, 0 échec, `xcodebuild` du schéma Centrale (sans signature) OK. Reste à faire par Manaia : relecture, commit, PR, et mise à jour de J2 §2.2. Le « plus vite pendant une alerte » n'est pas inclus.

**b. F1 + N-2 : appairage et secours (effort : 1,5 jour).**
- F1 : engagement H(clé‖nonce) envoyé avant révélation de chaque clé, SAS dérivé du transcript complet, et SAS porté à 8 chiffres ou 4 mots. Le Mac n'enregistre l'appairage qu'après un accusé signé par la clé de l'iPhone.
- N-2 : authentifier la demande de secours avant d'occuper le créneau ; ne compter dans le quota que les demandes acceptées ; libérer le créneau à 120 s ou à la fermeture de la connexion.

**c. F2 : entitlement `keychain-access-groups` (effort : 0,5 jour, plus une rotation si le repli a déjà eu lieu).** Ajouter l'entitlement, interdire le repli pour les éléments protégés par `.userPresence`/`.biometry` (erreur au lieu de bascule), supprimer le drapeau global, afficher « stockage dégradé ». Si un build a déjà basculé : rotation de K_id_Mac (ré-appairage) et de K_enc (1 jour de plus).

## 4. Réponses pour la soutenance

**C-1, fermeture forcée de l'app.** C'est une limite d'iOS : une app balayée par l'utilisateur n'est jamais relancée par le système, aucune astuce BLE n'y change rien. Je l'assume dans le modèle de menace et je la traite par le silence : si le Mac ou le relais ne reçoit aucun statut signé pendant N intervalles alors que l'état est « armé », c'est lui qui lève l'alerte. Ce contrôle n'est pas encore codé, il vient après le correctif N-1.

**C-2, balise volée avec le téléphone.** Le déclencheur de RobAir est la rupture du lien entre la balise et le téléphone, donc un voleur qui emporte les deux reste invisible : c'est une limite de ce modèle, pas un bogue. Elle se réduit en ajoutant un déclencheur indépendant de la balise (déplacement par géorepérage ou accéléromètre pendant l'armement). Je ne prétends pas couvrir le vol de l'ensemble sans ce second signal.

## 5. Points positifs vérifiés

- Aucun secret dans l'arbre de travail ni dans tout l'historique git ; Signing.local.xcconfig ignoré, jamais commité.
- Aucune dépendance externe dans RobAirKit : pas de surface supply-chain.
- Relais : TLS évalué et clé publique épinglée (SHA-256), session éphémère ; aucune exception ATS.
- Mac : sandbox et hardened runtime ; clés Keychain en ThisDeviceOnly ; K_id iPhone en biométrie.
- Canal : HKDF avec transcript, AES-GCM à nonce jamais réutilisé, rejeu et fraîcheur ±30 s, HMAC en temps constant, appairage limité à 3 essais avec jeton à usage unique de 5 min.
- Parsing strict : trames bornées, JSON sans champ inconnu, identifiants relais en liste blanche.
- Ruleset GitHub « Protection main » actif ; logs sans position, clé ni RSSI.
