# Synthèse des audits de sécurité de RobAir

> Synthèse au 15/12/2026, rédigée pour la soutenance. Elle résume quatre audits sans les modifier. Les rapports d'origine font foi : [audit J3](audit-red-team-J3.md), [audit du 13/12](audit-securite-2026-12-13.md), [plan correctif](plan-correctif-2026-12-13.md) et les issues GitHub des deux groupes.

## En bref

- **4 audits** : deux faits par notre équipe, deux faits par d'autres groupes.
- **40 constats différents** au total.
- **4 failles corrigées** et **4 défauts de configuration corrigés**.
- **13 attaques bloquées**, chacune prouvée par un test automatique.
- **La cryptographie a tenu.** Toutes les failles étaient dans la logique de l'app, autour de la crypto.
- **Aucune faille n'a été inventée.** Chaque constat pointe une ligne de code.

## Les 4 audits

| Audit | Quand | Qui | Comment | Ce qu'il a trouvé |
|---|---|---|---|---|
| **1. Audit interne J3** | 27/11 | Notre équipe | Lecture du code et 105 tests automatiques, sans appareil | 3 failles (corrigées), 5 risques |
| **2. Audit interne complet** | 13 et 14/12 | Notre équipe | Lecture du code en 3 volets (configuration, réseau, crypto), puis test de bout en bout | 27 constats, dont 1 grave (corrigée), puis 5 de plus |
| **3. Audit externe, Groupe A** | 15/12 | Un autre groupe (J4) | Issues [Br4tha/RobAir#19](https://github.com/Br4tha/RobAir/issues/19), [#20](https://github.com/Br4tha/RobAir/issues/20), [#21](https://github.com/Br4tha/RobAir/issues/21) | 3 constats nouveaux |
| **4. Audit externe, Groupe B** | 15/12 | Un autre groupe | Issues [Br4tha/RobAir#24](https://github.com/Br4tha/RobAir/issues/24), [#25](https://github.com/Br4tha/RobAir/issues/25), [#26](https://github.com/Br4tha/RobAir/issues/26) | 3 constats déjà connus, mieux compris |

Chaque constat externe a été **vérifié par l'équipe dans le code**, puis accepté, nuancé ou corrigé. Le résultat de chaque vérification est écrit en commentaire de l'issue.

Chaque audit a apporté quelque chose au précédent :

- L'audit 2 a trouvé la faille la plus grave (N-1), que l'audit 1 n'avait pas vue.
- L'audit 3 a trouvé 3 problèmes que personne n'avait vus.
- L'audit 4 a montré qu'un constat connu (F1) était plus grave que prévu.

## Notre méthode

On pense comme un attaquant, pas comme un développeur.

1. **On liste les attaquants.** Le voleur qui a le téléphone déverrouillé. Quelqu'un sur le même Wi-Fi. Un faux appareil. Un proche qui a accès au téléphone ou au Mac.
2. **On liste tout ce qui entre dans l'app.** Les QR codes. Les messages Wi-Fi. Les messages Bluetooth. Et les boutons, quand le téléphone est dans d'autres mains.
3. **On cherche les menaces avec STRIDE.** Six questions : peut-on se faire passer pour un autre ? modifier ? nier ? lire ? bloquer ? obtenir plus de droits ?
4. **On vérifie la crypto avec des tests.** 105 tests jouent les attaques. Si le test passe, l'attaque échoue.
5. **On relit la logique.** Là où les tests ne vont pas : qui a le droit de désarmer, que faire d'un message refusé. C'est là qu'étaient les failles.
6. **Pour chaque faille :** un scénario concret, une gravité, une correction minimale, et un test quand c'est possible.

Ce qu'on retient : **une crypto solide ne suffit pas si un bouton la contourne.**

## Ce qui est corrigé

### Les 4 failles

| Faille | Le problème, simplement | La correction |
|---|---|---|
| **RT-1** · élevée | Si le Mac restait éteint plus de 5 minutes pendant une alerte, la file d'alertes de l'iPhone se bloquait pour toujours. Plus rien n'arrivait au Mac. | Le Mac accepte les messages jusqu'à 72 h et les accuse, même anciens. Deux tests le prouvent. |
| **RT-2** · élevée | « Oublier la balise » coupait la surveillance sans Face ID. | Ces boutons sont grisés quand c'est armé, et exigent Face ID sinon. |
| **RT-3** · moyenne | Appuyer 3 fois sur « Annuler » ouvrait le déverrouillage de secours. | Seuls les vrais échecs de Face ID comptent. |
| **N-1** · haute | Une alerte arrivée par le relais n'était jamais vue par le Mac. Le Mac n'interrogeait le relais que s'il était déjà en alerte. | Le Mac interroge le relais toutes les 30 secondes, tout le temps. |

### Les 4 défauts de configuration

- **C-12 :** le script de fin de séance laissait des données de la Centrale sur le Mac prêté.
- **C-13 :** le script d'installation ne vérifiait pas le Team ID.
- **C-15 :** trois versions d'iOS différentes étaient indiquées dans le projet. Il n'y en a plus qu'une : 17.6.
- **R-5 :** l'identifiant de l'app était écrit en dur, et l'app du Mac manquait au projet.

## Ce que les autres groupes ont trouvé

### Groupe A : 3 constats nouveaux

| Constat | Le problème, simplement | Verdict de l'équipe |
|---|---|---|
| [#19](https://github.com/Br4tha/RobAir/issues/19) · moyenne | Une position qui arrive en retard par le relais est jetée sans laisser de trace. | **Confirmé.** On perd un point du trajet, pas la position actuelle. Il faut noter la chute dans le journal, sans assouplir l'anti-rejeu. |
| [#20](https://github.com/Br4tha/RobAir/issues/20) · moyenne | Le QR de la Balise s'affiche sans Face ID. Une photo suffit pour cloner la Balise. | **Confirmé en partie.** L'absence de Face ID est réelle. Mais la clé peut déjà être changée à la main ; ce qui manque, c'est un changement automatique. |
| [#21](https://github.com/Br4tha/RobAir/issues/21) · basse | 60 requêtes avec un faux jeton bloquent le relais pour le vrai iPhone et le vrai Mac. | **Confirmé.** Le relais compte la requête avant de vérifier le jeton. Il faut vérifier d'abord. |

### Groupe B : 3 constats connus, mieux compris

| Constat | Ce que l'audit a apporté |
|---|---|
| [#24](https://github.com/Br4tha/RobAir/issues/24) · F1 et N-2 | **F1 est plus grave que prévu.** Sans engagement préalable, un attaquant au milieu n'a rien à deviner : il génère des clés jusqu'à obtenir le même code à 6 chiffres sur les deux écrans, en quelques dizaines de secondes. Le vrai correctif est l'engagement ; passer à 8 chiffres seul ne suffit pas. Pour N-2, le créneau de secours n'est jamais libéré par une minuterie. |
| [#25](https://github.com/Br4tha/RobAir/issues/25) · C-1, C-3, C-4 | « Silence = alerte » couvre l'app fermée de force et le mode avion. Mais **pas le Mac éteint** : un Mac éteint ne peut lever aucune alerte. C'est donc une limite à assumer. |
| [#26](https://github.com/Br4tha/RobAir/issues/26) · C-9 | Pas d'intégration continue. Le plus urgent est le **scan de secrets**, puis les tests automatiques. |

Un même défaut revient à deux endroits : **compter avant de vérifier** (le relais dans la #21, le secours du Mac dans N-2). Il sera corrigé comme une règle générale, pas deux fois.

## Ce qui reste à corriger

Rien qui touche l'appairage ou la crypto n'a été changé avant la soutenance : un correctif fait à la hâte sur la crypto est plus dangereux que la faille. Le reste est planifié en lots.

| Lot | Sujet | Constats | Gravité max |
|---|---|---|---|
| **1** | Appairage et authentification | F1 (code d'appairage sans engagement), N-2 et F3 (demandes non authentifiées qui bloquent le Mac), F4 (code de secours trop court), S-3 (« Oublier cet iPhone » sans Touch ID), #20 (QR de la Balise sans Face ID) | Moyenne |
| **2** | Stockage des clés | F2 (ancien trousseau macOS), F5, F6, C-10, C-11, S-4 (clé du Mac remplacée par une clé logicielle sans alerte), S-5 (clé du journal à côté de son ancre) | Moyenne |
| **3** | Réseau, relais, Bluetooth | C-3, C-4, C-7 (identifiant Bluetooth fixe, pistage), C-8, N-3, N-4, N-5, S-1 (« Balise active » affiché à tort), S-2, #19, #21, interrogation plus rapide pendant une alerte | Moyenne |
| **4** | Outillage | C-9 (scan de secrets et tests automatiques) | Basse |
| **À placer** | Clés de chiffrement du Mac | [#11](https://github.com/Br4tha/RobAir/issues/11) : si le Mac reste éteint plus de 14 jours, sa clé en cours peut être supprimée et les alertes en attente deviennent illisibles | À évaluer |

## Ce qu'on ne peut pas corriger dans l'app

Ce sont des limites assumées, à dire avant qu'on nous les oppose.

- **L'app ne bloque pas tout l'iPhone.** iOS ne le permet à aucune app sans gestion d'entreprise (MDM).
- **App fermée de force (C-1).** iOS ne la relance jamais. Parade prévue : « silence = alerte ».
- **Mac éteint (C-4).** Il ne peut pas donner l'alerte. Le Mac doit rester allumé.
- **Balise volée avec le téléphone (C-2).** Le lien reste intact. Il faudrait un second déclencheur, comme le déplacement.
- **Relais radio Bluetooth (R-2).** Un complice retransmet le signal de la Balise. Impossible à détecter sur iPhone.
- **Mac piraté (C-5).** Il lit toutes les positions : c'est notre modèle de confiance.
- **Relais qui garde ou supprime des messages (C-6).** Il ne peut ni les lire ni les fabriquer, mais il peut les retenir.

## Ce qui est prouvé

**Par les tests automatiques (13 attaques bloquées)** : faux Mac, faux iPhone, homme du milieu sans le QR, clé piégée de faible ordre, rejeu d'un message, bit modifié, fausse alerte, Balise clonée, réponse de Balise rejouée, « désarmer » changé en « fin d'alerte », secours rejoué, journal tronqué, message piégé ou trop gros.

**Sur deux vrais iPhone et le Mac (14/12)** : en coupant le Bluetooth de la Balise, le Capteur passe en alerte, ferme son coffre, exige Face ID, et le Mac reçoit l'alerte et la position.

**Encore à tester sur appareil** : RT-1, RT-2 et RT-3, le passage par le relais, la fin d'alerte puis le réarmement.

## Ce qu'on retient

1. **Une crypto solide ne suffit pas si un bouton la contourne.** Toutes les failles étaient dans la logique.
2. **Plusieurs regards valent mieux qu'un.** Chaque audit a trouvé quelque chose que le précédent avait raté.
3. **On n'enjolive pas.** Ce qui n'est pas testé est écrit « à tester », et aucune faille n'a été inventée.

## Point d'attention

Une capture d'écran contenant le QR d'une Balise de test (donc sa clé) a été poussée sur une branche du dépôt public. La branche est supprimée, mais les fichiers restent accessibles sur GitHub par leur identifiant. C'était une Balise du simulateur. Si une vraie Balise a affiché ce QR, il faut lui faire « Générer une nouvelle clé ».
