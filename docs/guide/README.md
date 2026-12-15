# Guide d'utilisation de RobAir

RobAir protège votre iPhone contre le vol.
Si quelqu'un part avec votre téléphone, l'app se bloque et envoie sa position à votre Mac.

## Ce qu'il vous faut

- **Un iPhone à protéger.** Dans l'app, il s'appelle le **Capteur**.
- **Un deuxième iPhone que vous gardez sur vous.** Il s'appelle la **Balise**.
- **Un Mac.** Il s'appelle la **Centrale**. Il reçoit les alertes.

Le Capteur et le Mac doivent être sur le même Wi-Fi.

> RobAir ne bloque pas tout l'iPhone. Il bloque seulement son coffre secret et donne l'alerte.

## Sommaire

1. [Installer l'app](#1-installer-lapp)
2. [Relier les appareils](#2-relier-les-appareils)
3. [Activer la protection](#3-activer-la-protection)
4. [Si le téléphone est volé](#4-si-le-téléphone-est-volé)
5. [Le Mac](#5-le-mac)
6. [Faire la démo](#6-faire-la-démo)
7. [En cas de problème](#7-en-cas-de-problème)

## 1. Installer l'app

1. Sur le Mac, ouvrez le Terminal dans le dossier du projet.
2. Tapez `sh scripts/setup.sh`. Répondez aux deux questions.
3. Ouvrez `RobAir/RobAir.xcodeproj` dans Xcode.
4. Choisissez **Centrale** et **My Mac**. Appuyez sur ⌘R. L'app du Mac s'ouvre.
5. Branchez le premier iPhone. Choisissez **RobAir** et cet iPhone. Appuyez sur ⌘R.
6. Faites pareil avec le deuxième iPhone.

La première fois, l'iPhone peut refuser d'ouvrir l'app. Dans ce cas :

- allez dans *Réglages › Confidentialité et sécurité* et activez le **Mode développeur** ;
- puis allez dans *Réglages › Général › VPN et gestion de l'appareil* et faites confiance au développeur.

Quand l'app s'ouvre, elle vous demande quel rôle a cet iPhone :

- touchez **Capteur** sur le téléphone à protéger ;
- touchez **Balise** sur le téléphone que vous gardez sur vous.

Acceptez toutes les autorisations demandées (Bluetooth, position, Face ID, réseau local).

<img src="img/iphone-role.webp" alt="L'app demande : Capteur ou Balise ?" width="260">

> L'app marche 7 jours. Après, il faut la réinstaller depuis Xcode.

## 2. Relier les appareils

On relie les appareils une seule fois, avec des QR codes.

### Étape 1 : ouvrir le Mac

Sur le Mac, cliquez sur **Déverrouiller (Touch ID)** et posez votre doigt.
Le Mac affiche alors **Ouverte**. Il accepte l'iPhone pendant 30 minutes.

<img src="img/mac-tableau-de-bord.png" alt="Le Mac est ouvert" width="640">

> Si vous oubliez cette étape, le Mac affiche une erreur quand vous voulez relier l'iPhone.

### Étape 2 : relier le Capteur au Mac

1. Sur le Mac, cliquez sur **Appairer un iPhone**. Un QR code s'affiche.
2. Sur le Capteur, touchez **Scanner le QR code du Mac**.
3. Visez le QR code du Mac avec l'iPhone.
4. Un code à 6 chiffres s'affiche sur les deux écrans.
5. Si les deux codes sont pareils, cliquez sur **Identiques : confirmer (Touch ID)** sur le Mac.

> Si les codes ne sont pas pareils, ne confirmez pas. Recommencez.

<img src="img/mac-qr-appairage.png" alt="Le QR code affiché par le Mac" width="640">

<img src="img/iphone-appairer-centrale.webp" alt="Le Capteur prêt à scanner le QR code du Mac" width="260">

### Étape 3 : relier le Capteur à la Balise

1. Sur la Balise, touchez **Afficher le QR code**.
2. Sur le Capteur, touchez **Scanner le QR code de la balise**.
3. Visez le QR code de la Balise avec le Capteur.
4. La Balise affiche **Capteur relié**. C'est bon.

> Ne montrez ce QR code qu'au Capteur. Ne le prenez jamais en photo : il contient une clé secrète.

<img src="img/iphone-balise.webp" alt="L'écran de la Balise" width="260">

## 3. Activer la protection

Tout se fait sur le Capteur. Gardez la Balise dans votre poche, avec l'app ouverte.

- **Pour protéger le téléphone :** touchez **Armer la surveillance**.
  Le bouton ne marche que si la Balise est tout près.
- **Pour arrêter la protection :** touchez **Désarmer avec Face ID**.
- **Pour lire vos notes secrètes :** touchez **Ouvrir avec Face ID**. Touchez **Fermer le coffre** après.
- **Pour faire un essai :** touchez **Envoyer un essai à la centrale**. Le Mac reçoit une position de test.

Quand la protection est activée, personne ne peut la couper sans votre visage.

## 4. Si le téléphone est volé

Le Capteur s'éloigne de la Balise. Moins de 15 secondes plus tard :

- **sur le Capteur**, un écran rouge s'affiche, le coffre se ferme et l'app demande Face ID ;
- **sur le Mac**, une alerte s'affiche, le Mac fait un bip et la position du téléphone apparaît sur la carte.

### Comment arrêter l'alerte

- **Le plus simple :** sur le Capteur, touchez **Lever l'alerte avec Face ID**.
- **Depuis le Mac :** cliquez sur **Fin d'alerte (téléphone retrouvé)**. Puis, sur le Capteur, touchez **Confirmer avec Face ID**.
- **Si Face ID ne marche pas 3 fois :** le Capteur affiche un code et un QR code. Sur le Mac, cliquez sur **Lire une demande de secours**, vérifiez le code, puis cliquez sur **Autoriser (Touch ID)**.

Ensuite, rallumez le Bluetooth de la Balise et réactivez la protection.

## 5. Le Mac

En haut de la fenêtre, le Mac affiche l'état du téléphone :

| Ce que vous voyez | Ce que ça veut dire |
|---|---|
| AUCUN IPHONE APPAIRÉ | Aucun iPhone n'est relié. Commencez par le relier. |
| DÉSARMÉ | L'iPhone est relié, mais la protection est arrêtée. |
| ARMÉ · balise présente | La protection marche. Tout va bien. |
| NON VÉRIFIÉ | Le Mac n'a pas de nouvelles de l'iPhone depuis 30 secondes. |
| ALERTE · VOL PROBABLE | Le téléphone s'est éloigné de la Balise. |

Dans la fenêtre, vous trouvez aussi :

- **Où est l'iPhone ?** : la carte. Elle montre la position seulement pendant une alerte.
- **Événements récents** : tout ce qui s'est passé. Cliquez sur **Vérifier le journal** pour voir si quelqu'un l'a modifié.
- **Verrouiller** : ferme le Mac aux connexions de l'iPhone.
- **Réinitialiser la centrale** : efface tout. À faire à la fin, sur un Mac prêté.

## 6. Faire la démo

1. Sur le Mac, cliquez sur **Déverrouiller (Touch ID)**.
2. Sur le Capteur, touchez **Armer la surveillance**.
3. Sur la Balise, **coupez le Bluetooth**.
4. Montrez l'écran rouge sur le Capteur.
5. Montrez l'alerte et la position sur le Mac.
6. Sur le Capteur, touchez **Lever l'alerte avec Face ID**.
7. Rallumez le Bluetooth de la Balise.

Phrase à dire pendant l'étape 4 :
« La Balise ne répond plus. Le Capteur ferme son coffre et envoie sa position au Mac, chiffrée et signée. »

## 7. En cas de problème

| Problème | Que faire |
|---|---|
| Le Mac dit « Déverrouillez d'abord la centrale » | Cliquez sur **Déverrouiller (Touch ID)**, puis recommencez. |
| Le Mac demande un mot de passe au lancement | Tapez le mot de passe de la session du Mac, puis cliquez sur **Autoriser**. |
| **Armer la surveillance** est grisé | Rapprochez la Balise. Vérifiez que son Bluetooth est allumé et que l'app est ouverte. |
| Le Capteur ne trouve pas le Mac | Mettez le Capteur et le Mac sur le même Wi-Fi. |
| « L'appairage n'a pas marché » | Le QR code a expiré. Cliquez de nouveau sur **Appairer un iPhone** sur le Mac. |
| L'appairage ne marche pas dans le simulateur | C'est normal. Utilisez de vrais iPhone. |
| L'app ne s'ouvre plus | Elle a plus de 7 jours. Réinstallez-la depuis Xcode. |

<img src="img/mac-erreur-verrouillee.png" alt="L'erreur quand le Mac n'est pas ouvert" width="640">

### À la fin, sur un Mac prêté

1. Dans l'app du Mac, cliquez sur **Réinitialiser la centrale** et confirmez.
2. Dans le Terminal, tapez `sh scripts/cleanup.sh`.
3. Dans Xcode, déconnectez votre compte Apple (*Settings › Accounts*).
