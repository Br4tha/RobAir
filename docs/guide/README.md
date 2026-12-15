# Guide d'utilisation de RobAir

> Version du 15/12/2026, captures prises sur iPhone et sur la Centrale macOS.

Si le téléphone s'éloigne de son propriétaire, RobAir verrouille son coffre, exige Face ID et envoie sa position à un Mac. Trois appareils travaillent ensemble.

| Appareil | Rôle |
|---|---|
| **iPhone A · Capteur** | Le téléphone à protéger. Il surveille la Balise, garde le coffre chiffré et envoie l'alerte. |
| **iPhone B · Balise** | Le téléphone que le propriétaire garde sur lui, app ouverte. Il prouve sa présence toutes les 10 s. |
| **Mac · Centrale** | Reçoit les alertes et les positions, tient un journal signé, autorise les actions sensibles par Touch ID. |

- **Bluetooth** (Balise ↔ Capteur) : le téléphone est-il encore près de moi ?
- **Wi-Fi local** (Capteur ↔ Mac) : l'alerte et les positions, chiffrées de bout en bout.

**Ce que RobAir ne fait pas :** il ne peut pas verrouiller tout l'iPhone, car iOS ne le permet à aucune app sans gestion d'entreprise (MDM). RobAir verrouille son propre coffre et donne l'alerte.

## Sommaire

1. [Installation et premier lancement](#1-installation-et-premier-lancement)
2. [Appairage](#2-appairage)
3. [Armer et désarmer](#3-armer-et-désarmer)
4. [En cas d'alerte](#4-en-cas-dalerte)
5. [La Centrale sur le Mac](#5-la-centrale-sur-le-mac)
6. [La démo en 6 étapes](#6-la-démo-en-6-étapes)
7. [Dépannage](#7-dépannage)

## 1. Installation et premier lancement

Il faut un Mac avec Xcode et macOS 14, deux iPhone sous iOS 17.6 ou plus, et le Mac et le Capteur sur le même Wi-Fi. Comptez 15 minutes la première fois.

1. Dans le dossier du projet, lancer `sh scripts/setup.sh`. Il demande le Team ID (10 caractères, dans Xcode › Settings › Accounts) et un préfixe comme `fr.m2.prenom`, puis lance les 105 tests.
2. Dans Xcode, **Open Existing Project** puis `RobAir/RobAir.xcodeproj`.
3. Schéma **Centrale**, destination **My Mac**, ⌘R.
4. Brancher chaque iPhone : schéma **RobAir**, destination l'iPhone, ⌘R.
5. Sur l'iPhone, au premier lancement : activer *Réglages › Confidentialité et sécurité › Mode développeur*, puis faire confiance au développeur dans *Réglages › Général › VPN et gestion de l'appareil*.
6. L'app demande « Quel rôle joue cet iPhone ? » : **Capteur** sur le téléphone à protéger, **Balise** sur celui que l'on garde sur soi.
7. Accepter le Bluetooth, la localisation « Lors de l'utilisation », Face ID et le réseau local quand iOS les demande.

> **Compte Apple gratuit :** l'app expire au bout de 7 jours. La réinstaller la veille d'une démo.

<img src="img/iphone-role.webp" alt="Choix du rôle au premier lancement : Capteur ou Balise" width="260">

## 2. Appairage

Deux appairages, une seule fois chacun, toujours par QR code : le QR se lit à quelques centimètres, personne ne peut l'intercepter à distance. D'abord le Capteur avec le Mac, puis le Capteur avec la Balise.

### Déverrouiller la Centrale (Mac)

Au lancement, la carte « Centrale » indique **Verrouillée · Refuse l'iPhone**. Cliquer **Déverrouiller (Touch ID)** : elle passe à **Ouverte · Accepte l'iPhone** pour 30 minutes. Sinon, « Appairer un iPhone » affiche : « Déverrouillez d'abord la centrale (Touch ID) : une clé de chiffrement est nécessaire. »

<img src="img/mac-tableau-de-bord.png" alt="Tableau de bord de la Centrale, déverrouillée" width="640">

### Capteur ↔ Mac

1. Sur le Mac, cliquer **Appairer un iPhone**. Un QR apparaît, valable 5 minutes et une seule fois.
2. Sur le Capteur, l'écran « Appairer avec la centrale » est affiché. Toucher **Scanner le QR code du Mac** et viser l'écran du Mac.
3. Les deux écrans affichent un code à 6 chiffres. Les comparer.
4. S'ils sont identiques, cliquer sur le Mac **Identiques : confirmer (Touch ID)**.

> **Si les codes diffèrent :** ne pas confirmer. Quelqu'un s'est peut-être glissé entre les deux appareils. Annuler et recommencer.

<img src="img/mac-qr-appairage.png" alt="Le QR d'appairage affiché par le Mac" width="640">

<img src="img/iphone-appairer-centrale.webp" alt="Sur le Capteur : Appairer avec la centrale" width="260">

### Capteur ↔ Balise

1. Sur la Balise, l'écran indique **En attente du capteur**. Dans la carte « Lier au Capteur », toucher **Afficher le QR code**.
2. Sur le Capteur, toucher **Scanner le QR code de la balise** et viser l'écran de la Balise.
3. La Balise passe à **Capteur relié** et met à jour « Dernier contact » à chaque défi, toutes les 10 secondes.

> **Ce QR contient la clé secrète de la Balise.** Il s'efface au bout de 60 secondes. Ne le montrer qu'au Capteur, ne jamais le photographier ni le publier. **Générer une nouvelle clé** remplace la clé : le Capteur devra rescanner le QR.

<img src="img/iphone-balise.webp" alt="L'écran de la Balise avant l'appairage" width="260">

## 3. Armer et désarmer

On arme en partant, on désarme avec Face ID en revenant. Tout se passe sur le Capteur, la Balise dans la poche.

1. **Se relier au Mac.** Si besoin, toucher **Se connecter à la centrale** (Face ID). La Centrale doit être ouverte.
2. **Armer.** Balise à proximité, toucher **Armer la surveillance**. Le bouton reste grisé tant que la Balise n'est pas présente. Le Mac affiche **ARMÉ · balise présente**.
3. **Le coffre.** Des notes secrètes chiffrées : **Ouvrir avec Face ID** pour les lire, **Fermer le coffre** après. Il se referme tout seul en cas d'alerte.
4. **Désarmer.** **Désarmer avec Face ID**. Seul le propriétaire peut le faire.
5. **Tester sans alerte.** **Envoyer un essai à la centrale** envoie une position de test au Mac.

Tant que la surveillance est armée, « Oublier la balise » et « Oublier cette centrale » sont grisés. Désarmés, ils exigent Face ID.

## 4. En cas d'alerte

L'alerte part dès que le Capteur perd la Balise : Bluetooth coupé, signal trop faible, ou Balise qui ne répond plus au défi. Elle arrive en moins de 15 secondes.

| Où | Ce qui se passe |
|---|---|
| Capteur | Écran d'alerte rouge, coffre fermé (« Le coffre est fermé. La centrale a été prévenue. »), Face ID exigé. La position part tout de suite, puis toutes les 15 secondes. |
| Mac | L'état passe à **ALERTE · VOL PROBABLE**, le Mac bipe, la position apparaît sur la carte « Où est l'iPhone ? » et une entrée s'ajoute au journal. |

**Trois façons de lever l'alerte :**

1. **Le propriétaire, sur le Capteur :** **Lever l'alerte avec Face ID**. C'est le cas normal.
2. **Depuis le Mac, téléphone retrouvé :** **Fin d'alerte (téléphone retrouvé)**. Le Capteur affiche « La centrale demande » et le propriétaire valide avec **Confirmer avec Face ID**.
3. **Déverrouillage de secours**, si Face ID échoue vraiment trois fois (« Annuler » ne compte pas) : le Capteur affiche un code et un QR. Sur le Mac, **Lire une demande de secours**, comparer le code, puis **Autoriser (Touch ID)**. Si la réponse n'arrive pas par le Wi-Fi, le Capteur la scanne avec **Scanner la réponse du Mac**.

Le secours ne débloque que RobAir : le coffre demande toujours Face ID. Après l'alerte, rallumer le Bluetooth de la Balise, attendre qu'elle soit présente, puis réarmer.

## 5. La Centrale sur le Mac

| État affiché | Ce qu'il veut dire |
|---|---|
| AUCUN IPHONE APPAIRÉ | Commencer par « Appairer un iPhone ». |
| NON VÉRIFIÉ | Aucun état signé reçu du Capteur depuis 30 secondes, ou armé sans Balise confirmée. Passer d'armé à cet état fait biper le Mac. |
| DÉSARMÉ | Capteur relié, surveillance coupée. |
| ARMÉ · balise présente | Surveillance active. |
| ALERTE · VOL PROBABLE | Le Capteur a perdu la Balise. |

| Élément | À quoi il sert |
|---|---|
| Déverrouiller (Touch ID) / Verrouiller | Ouvre la Centrale aux connexions du Capteur pendant 30 minutes, ou la referme. |
| Où est l'iPhone ? | La carte. Les positions n'apparaissent qu'en alerte ; une position ancienne est marquée « différée » avec sa date réelle. |
| Événements récents · Vérifier le journal | Le journal d'audit signé. La vérification répond « Intact », « Tronqué » ou « Rupture à l'entrée n ». |
| Fin d'alerte · Désarmer la surveillance | Demandes à distance ; le propriétaire confirme par Face ID sur le Capteur. |
| Acquitter l'alerte sans preuve… | En alerte seulement : retire l'alerte côté Mac sans preuve de l'iPhone. C'est noté au journal. |
| Réglages du relais… · Interroger le relais maintenant | Extension : un relais Internet qui ne voit que du chiffré. Le Mac l'interroge seul toutes les 30 secondes. |
| Oublier cet iPhone · Réinitialiser la centrale | Efface l'appairage, ou tout (clés, appairage, relais, journal). La réinitialisation sert en fin de séance sur un Mac prêté. |

## 6. La démo en 6 étapes

Le scénario testé sur deux vrais iPhone le 14/12. Couper le Bluetooth de la Balise déclenche l'alerte de façon fiable.

1. **Ouvrir la Centrale :** sur le Mac, Déverrouiller (Touch ID).
2. **Armer :** montrer la Balise présente sur le Capteur, puis Armer la surveillance.
3. **Couper le Bluetooth de la Balise :** écran rouge sur le Capteur en moins de 15 s, Face ID exigé.
4. **Montrer le Mac :** ALERTE · VOL PROBABLE, la position sur la carte, l'entrée au journal.
5. **Lever l'alerte :** Lever l'alerte avec Face ID sur le Capteur.
6. **Revenir à l'état normal :** rallumer le Bluetooth de la Balise, réarmer, puis Vérifier le journal sur le Mac.

> **À dire pendant l'étape 3 :** « La Balise ne répond plus au défi HMAC. Le Capteur ferme son coffre, signe sa position avec une clé de la Secure Enclave, la chiffre pour le Mac et l'envoie sur le Wi-Fi. »

## 7. Dépannage

| Ce que l'on voit | Cause | Solution |
|---|---|---|
| « Déverrouillez d'abord la centrale (Touch ID) » | Centrale verrouillée : sa clé de chiffrement n'est pas accessible. | Déverrouiller (Touch ID), puis recommencer. |
| Le Mac demande le mot de passe du trousseau « session » pour « robair.mac.journal » | Repli vers l'ancien trousseau macOS, connu et prévu dans le plan correctif (F2). | Saisir le mot de passe de session du Mac, puis Autoriser. |
| Dans le simulateur : « L'appairage n'a pas marché », Erreur Keychain (-34018) | Le simulateur n'a pas les droits sur le trousseau protégé ni la Secure Enclave. | Appairer avec de vrais iPhone. |
| « Armer la surveillance » reste grisé | Balise absente. | Rapprocher la Balise, vérifier son Bluetooth et que son app est ouverte. |
| Le Capteur ne trouve pas le Mac | Pas le même Wi-Fi, ou réseau qui bloque la découverte locale. | Même réseau ; autoriser « Réseau local » pour RobAir dans les Réglages. |
| « L'appairage n'a pas marché » sur un vrai iPhone | QR expiré (5 minutes) ou 3 essais ratés. | Relancer « Appairer un iPhone » sur le Mac. |
| « Balise active » alors que son Bluetooth est coupé | L'écran de la Balise ne lit pas encore l'état du Bluetooth (S-1). | Se fier à « Capteur relié » et à « Dernier contact ». |
| L'app ne s'ouvre plus | Compte Apple gratuit : expiration à 7 jours. | Réinstaller depuis Xcode. |

<img src="img/mac-erreur-verrouillee.png" alt="Erreur : Déverrouillez d'abord la centrale" width="640">

**Fin de séance sur un Mac prêté :**

1. Dans la Centrale, **Réinitialiser la centrale**, puis confirmer « Effacer clés, appairage, relais et journal ».
2. Dans le Terminal, `sh scripts/cleanup.sh`.
3. Se déconnecter de son compte Apple dans Xcode › Settings › Accounts.
