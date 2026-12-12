# Questions probables du jury : fiche de révision de l'architecte sécurité

> Pour Samuel, soutenance du 15/12/2026. Complète [fiche-oral.md](fiche-oral.md) sans la dupliquer. Sources : J1 (STRIDE, MASVS), J2 (protocoles, choix crypto, écarts §3, relais §11, tests §14), audit red team J3.
> Chaque réponse est faite pour être dite à voix haute. « Piège » = relance probable du jury.
> Ce qui n'est pas documenté est marqué « à vérifier dans le code ».

## État à connaître par coeur avant d'entrer

- **105 tests RobAirKit** passent sur macOS (vrai CryptoKit) et sous Linux (swift-crypto). Le J2 §14 parle encore de 103 tests et de « à relancer sur Mac » : c'est dépassé.
- **Relais Internet aveugle : gardé** comme extension P2. Repli si le Mac est injoignable : file locale chiffrée, 100 entrées max, 72 h.
- **Écart 4 tranché** (le J2 §3 le présente encore comme question ouverte) : télémétrie acceptée jusqu'à **72 h dans le passé**, **300 s max dans le futur**. `seq` strictement croissant bloque le rejeu. Un message authentique hors fenêtre est **acquitté mais non affiché**.
- **Red team J3** : RT-1 file de télémétrie bloquée, RT-2 « Oublier balise/centrale » sans Face ID, RT-3 « Annuler » comptait comme un échec Face ID.
- Le rapport `docs/audit-red-team-J3.md` est sur la branche `origin/fix/audit-red-team`. Je n'ai pas pu le lire depuis cet environnement : les détails des failles ci-dessous viennent du brief. **À relire le rapport avant l'oral** (gravité, correctif, état).

---

## 1. Choix crypto et primitives

**Q1. Pourquoi ECDSA P-256 et pas Ed25519 ?**
La Secure Enclave ne sait faire que du P-256 pour les clés d'identité. Ed25519 n'y existe pas, et RSA est lourd et absent de la Secure Enclave. Une clé non exportable vaut mieux qu'une courbe plus élégante.
*Piège : « Et X25519 alors ? »* Il sert aux clés éphémères, qui vivent en mémoire et n'ont pas besoin de la Secure Enclave.

**Q2. Pourquoi AES-256-GCM et pas ChaCha20-Poly1305 ?**
Les deux sont corrects. AES est accéléré matériellement sur les puces Apple, et GCM chiffre et authentifie en une opération. ECB fuit des motifs, CBC seul n'a pas d'intégrité et expose au *padding oracle*.
*Piège : « Que se passe-t-il si le nonce se répète ? »* Avec GCM, c'est catastrophique. Chez nous le nonce est un préfixe de sens (4 octets) plus `seq` (8 octets), avec une clé par sens et `seq` strictement croissant.

**Q3. Pourquoi HKDF ? On ne peut pas utiliser le secret ECDH directement ?**
Le secret ECDH n'est pas uniforme, et il donnerait une seule clé pour les deux sens. HKDF-SHA256 avec le hash de transcription H comme sel donne deux clés AES-256 distinctes (`k_i→m`, `k_m→i`), liées à cette session précise.

**Q4. Vous « n'inventez pas votre crypto », mais vous avez un protocole maison ?**
Toutes les primitives sont celles de CryptoKit. L'assemblage suit des schémas publiés : SIGMA / TLS 1.3 pour le handshake, RFC 9180 pour HPKE. Le risque restant est l'erreur d'assemblage, et on le couvre par 105 tests d'attaque.
*Piège : « Un test a-t-il vraiment trouvé quelque chose ? »* Oui : `testLowOrderEphemeralIsRejected`. Une clé X25519 de faible ordre donnait un secret partagé nul, et la bibliothèque ne la refusait pas. On vérifie maintenant explicitement (RFC 7748 §6.1).

**Q5. Pourquoi HMAC-SHA256 pour la balise et l'appairage ?**
Ces deux cas ont un secret partagé symétrique. Un hash sans clé se recalcule, MD5 et SHA-1 sont cassés. On compare avec `isValidAuthenticationCode`, en temps constant.
*Piège : « Vous comparez toujours en temps constant ? »* Non, voir « Questions qui fâchent » (`ackSecret`).

**Q6. D'où vient l'aléa ?**
De `SymmetricKey(size:)`, le générateur du système, pas de `random()` ni de l'horloge. Tout passe par une seule fonction, `SecureRandom.bytes` (Bytes.swift), avec la règle écrite en commentaire : « seule source d'aléa du projet ». Elle sert pour K_balise (32 octets), l'id de balise (16), le défi balise (16), le défi Mac et le défi de secours (32), les nonces du handshake et du renouvellement (32), le jeton d'appairage (32), l'`ackSecret` (16) et la clé du coffre (32). Les paires de clés (X25519, P-256) sont générées par CryptoKit ou la Secure Enclave. Seule exception : la clé du journal Mac (MacStores.swift:194) appelle `SymmetricKey(size: .bits256)` directement, c'est le même générateur.

## 2. Session et appairage

**Q7. Expliquez le handshake en 30 secondes.**
ClientHello avec une clé X25519 éphémère et un nonce, puis ServerHello signé par K_id_Mac, puis ClientFinish signé par K_id_iPhone. Chaque signature couvre H = SHA-256 de toute la transcription, avec une étiquette différente pour le client et le serveur. Les clés de session sortent d'un HKDF.
*Piège : « Quelqu'un peut renvoyer votre signature en miroir ? »* Non, les étiquettes client et serveur sont distinctes.

**Q8. Comment bloquez-vous l'homme du milieu ?**
À l'appairage : un QR code contient la clé publique du Mac, et une empreinte de 6 chiffres sur **toutes** les clés publiques est comparée par l'humain sur les deux écrans. Ensuite chaque côté épingle la clé de l'autre, donc un faux Mac ou un faux iPhone échoue au handshake.

**Q9. Que protège le jeton du QR d'appairage ?**
Il prouve « j'ai vu l'écran » : 32 octets, usage unique, 5 min, 3 essais. L'iPhone envoie un HMAC de ses clés publiques sous ce jeton, et le Mac le vérifie en temps constant avant de consommer le jeton.

**Q10. Face ID est impossible en arrière-plan. Comment gérez-vous la session ?**
La session s'ouvre au premier plan, avec un seul Face ID. Le renouvellement toutes les 15 min se fait **dans** la session (nouvel X25519 authentifié par la session en cours), sans Face ID, et la forward secrecy est conservée. La télémétrie n'a pas besoin de session (HPKE).

**Q11. Pourquoi une « session opérateur » de 30 min sur le Mac ?**
Sans elle, chaque reconnexion d'un iPhone exigerait quelqu'un au clavier. Un Touch ID ouvre une fenêtre de 30 min pour les handshakes. Hors fenêtre, les sessions sont refusées (fail-safe) et journalisées. Confirmation d'appairage, secours et rotation de K_enc redemandent toujours Touch ID.
*Piège : « Donc un attaquant qui s'assoit devant le Mac pendant 30 min ? »* Il peut ouvrir des sessions pour un iPhone déjà appairé, mais pas appairer, ni signer un secours.

**Q12. Quelle est la règle de réception des messages de session ?**
Refus si `seq ≤` dernier accepté ou si l'horodatage s'écarte de plus de ±30 s. Le dernier `seq` n'avance qu'**après** un déchiffrement réussi, sinon une trame forgée avec un `seq` énorme bloquerait la session. 4 Ko max rejetés avant allocation, décodage strict (`StrictJSON`), erreur = rejet silencieux plus entrée au journal.

## 3. Balise BLE et HMAC

**Q13. Comment la balise prouve-t-elle sa présence ?**
Toutes les 10 s, le capteur envoie un défi aléatoire et la balise répond `HMAC(K_balise, "robair-beacon-proof-v1" ‖ défi)`. Le préfixe est une séparation de domaine. Un clone qui copie l'UUID ne connaît pas K_balise, donc sa preuve est invalide et l'alerte part.

**Q14. Quand déclarez-vous une rupture ?**
Sur déconnexion BLE, ou réponse HMAC invalide ou absente sous 2 s, ou aucune preuve valide depuis 15 s, ou RSSI moyen sur 5 s sous −85 dBm pendant plus de 3 s. On ne sort de cet état qu'au-dessus de −75 dBm (hystérésis). Le retour de la balise ne lève **pas** l'alerte.

**Q15. Et le relais BLE (un complice retransmet la radio) ?**
Non détectable : il faudrait mesurer le temps de vol. On limite avec un délai de réponse court et le seuil RSSI. C'est une limite assumée (J2 §15).

**Q16. Comment la clé K_balise est-elle échangée ?**
La balise tire 32 octets au hasard plus un UUID de service et les affiche en QR, à la demande, 60 s au plus. Le capteur scanne. Le QR contient un secret, donc on ne le montre qu'au capteur. « Générer une nouvelle clé » invalide l'ancien appairage. K_balise est ensuite dans le Keychain des deux iPhone (`AfterFirstUnlockThisDeviceOnly`).
*Piège : « Pourquoi pas de Face ID sur K_balise ? »* La détection doit marcher sans interaction, y compris en arrière-plan.

## 4. Télémétrie HPKE et anti-rejeu

**Q17. Pourquoi HPKE et pas la session ?**
La télémétrie part quand le téléphone est verrouillé, parfois en arrière-plan ou via le relais : pas de session possible. HPKE (RFC 9180, `Curve25519_HKDF_SHA256`, `HKDF_SHA256`, `AES_GCM_256`) chiffre pour la clé publique K_enc du Mac sans handshake.

**Q18. Pourquoi signer puis chiffrer ?**
Le relais ne peut ni lire (HPKE) ni fabriquer (signature K_tel). Quelqu'un qui connaît la clé publique du Mac peut chiffrer, mais sans K_tel le Mac refuse le message (`testForgedTelemetryIsRejected`).

**Q19. Quelle forward secrecy pour la télémétrie ?**
Limitée : K_enc_Mac tourne chaque semaine, et les anciennes clés sont gardées 14 jours. Une compromission de K_enc expose donc au plus la période concernée. C'est le compromis accepté au J1.

**Q20. Expliquez la fenêtre de 72 h et le rôle de `seq` (écart 4).**
Au départ la fenêtre était de 300 s, ce qui aurait refusé une position restée en file quand le relais est injoignable. On accepte maintenant jusqu'à 72 h dans le passé (durée de vie du relais), et 300 s max dans le futur. Le rejeu est bloqué par `seq` strictement croissant, pas par l'horloge.
*Piège : « Une fenêtre de 72 h, ce n'est pas un rejeu possible ? »* Non : un message déjà vu a un `seq` déjà vu, donc il est refusé. La fenêtre ne protège pas du rejeu, elle sert à écarter les messages absurdes.

**Q21. Que devient un message authentique hors fenêtre ?**
Il est **acquitté** (sinon il bloquerait la file de l'iPhone, c'est la faille RT-1) mais **non affiché**. Le journal en garde la trace.

**Q22. Pourquoi un `ackSecret` ?**
Sans lui, un attaquant réseau pourrait forger un accusé et faire vider la file de l'iPhone. L'`ackSecret` est un aléa caché dans le message chiffré : seul le Mac a pu le lire.

**Q23. Que voit le relais ?**
Du chiffré, une taille (4 Ko max), une heure. Pas de journal de contenu ni d'IP. Jetons d'écriture et de lecture distincts et stockés hachés, 100 messages par boîte, 72 h, 60 requêtes/min, TLS 1.3 avec pin SHA-256 de la clé publique P-256.
*Piège : « Pourquoi garder un relais, le prof n'en voulait pas ? »* Le prof parlait d'un relais **entre les rôles** (séparation des responsabilités), pas du serveur. Le serveur est une extension P2 : le socle n'en dépend pas, et il ne touche jamais la confidentialité.

## 5. Stockage, Secure Enclave, Face ID

**Q24. Pourquoi deux clés sur l'iPhone, K_id et K_tel ?**
K_id (`biometryCurrentSet`, Face ID) signe tout ce qui est sensible. K_tel (`AfterFirstUnlockThisDeviceOnly`, sans biométrie) ne signe que la télémétrie, car le voleur tient le téléphone et Face ID est impossible. Le Mac refuse K_tel pour toute autre action.
*Piège : « Voler K_tel, ça donne quoi ? »* Elle est dans la Secure Enclave, non exportable. Au pire, un appareil volé peut signer de la télémétrie.

**Q25. Que se passe-t-il si on ajoute un visage dans Face ID ?**
`biometryCurrentSet` invalide K_id_iPhone et K_vault. Il faut réappairer. C'est voulu : un voleur qui enrôle son visage ne récupère rien.

**Q26. Comment est protégé le Mac ?**
K_id_Mac dans la Secure Enclave du Mac, avec repli Keychain + Touch ID avec un compte développeur gratuit (l'interface indique lequel est utilisé ; à vérifier au J3). K_enc_Mac est signée par K_id_Mac, et le QR d'appairage permet à l'iPhone de le vérifier.

**Q27. Le journal est-il vraiment infalsifiable ?**
Il est détecté, pas impossible à modifier. Chaque entrée porte le hash de la précédente et une signature ECDSA (K_journal). Le fichier est chiffré en AES-GCM, et une ancre (nombre d'entrées et dernier hash) est gardée à part dans le Keychain pour repérer la suppression des **dernières** entrées. 5 tests couvrent modification, suppression, réordonnancement et troncature.
*Piège : « Qui garde la clé qui signe ? »* Le Mac lui-même (K_journal, Keychain). Un attaquant qui a la clé et l'ancre peut reforger : limite à connaître.

## 6. Modèle de menace STRIDE et limites

**Q28. Donnez une contre-mesure par lettre de STRIDE.**
S : défi HMAC de la balise et clés épinglées. T : AEAD plus signatures, journal chaîné et signé. R : signatures Secure Enclave jointes au journal. I : HPKE, forward secrecy de session, logs `.private`. D : fail-safe (le brouillage déclenche l'alerte). E : le coffre exige K_vault, donc Face ID, donc fermer l'écran d'alerte n'ouvre rien.

**Q29. Quelles limites assumez-vous ?**
Relais BLE, minuteries suspendues par iOS en arrière-plan (la détection repose alors sur la déconnexion), téléphone éteint par le voleur (l'alerte part dès la rupture), effacement mémoire en Swift fait au mieux, métadonnées visibles du relais (IP, heure).

**Q30. Pourquoi le fail-safe plutôt que le confort ?**
En cas de doute (erreur, anomalie, état incohérent), on passe en alerte et on verrouille. Un faux positif coûte un Face ID, un faux négatif coûte les données. L'état armé ou en alerte est aussi persisté dans le Keychain, avec un chien de garde de 20 s : tuer l'app ne désarme pas.

## 7. Red team et failles

**Q31. Quelles failles le red team a-t-il trouvées ?**
Trois, par Manaia (chef de projet, red team), toutes corrigées dans la PR #9 :
- RT-1 (élevée) : après une coupure du Mac de plus de 5 min, l'alerte en file était refusée « trop vieille » sans accusé, et bloquait toutes les positions suivantes pour toujours. La fonction principale tombait sans action de l'attaquant.
- RT-2 (élevée) : armé, « Oublier la balise » appelait `disarmImmediately()` sans Face ID, « Oublier la centrale » aussi (simple confirmation). Contournement complet du Face ID de « Désarmer » (STRIDE E, MASVS-AUTH).
- RT-3 (moyenne) : « Annuler » dans la boîte Face ID comptait comme un échec. 3 appuis suffisaient à faire apparaître le déverrouillage de secours.

**Q32. Comment avez-vous corrigé RT-1 ?**
Côté Mac, avec l'écart 4 : fenêtre de 72 h dans le passé, 300 s dans le futur, `seq` contre le rejeu, et message authentique hors fenêtre acquitté mais non affiché. La file ne reste plus coincée sur un message que le Mac refuserait toujours. Le Mac affiche la date réelle (« émise le …, différée »), et l'iPhone retire lui-même les messages de plus de 72 h (défense en profondeur). Tests : `testStaleMessageDoesNotBlockTheQueue`, `testDeferredTelemetryWindowIsAsymmetric`.
*Piège : « Pourquoi ce n'est pas une faille de rejeu ? »* Voir Q20.

**Q33. RT-2 et RT-3, quelle logique ?**
RT-2 : toute modification de la configuration de protection exige d'être désarmé et un Face ID frais (`authorizeConfigurationChange`). Les boutons sont grisés quand c'est armé, et le contrôle est aussi fait dans le modèle : on ne fait pas confiance à l'interface seule. RT-3 : seuls `authenticationFailed` (visage refusé) et `biometryLockout` comptent. Annuler, une interruption ou le passage en arrière-plan ne comptent plus, et « Saisir le code » est masqué : biométrie seule.
*Piège : « Le secours restait protégé, alors RT-3 c'était grave ? »* Oui, moyen : le secours exige le Touch ID de l'opérateur Mac, mais la porte ne devait s'ouvrir qu'après de vrais échecs, sinon on ouvre la voie à l'ingénierie sociale (« c'est moi, accepte »).

**Q33 bis. Quels risques résiduels le red team a laissé ouverts ?**
R-1 : la balise annonce toujours le même UUID de service, donc traçable (piste : UUID tournant `HMAC(K_balise, quart d'heure)`). R-2 : relais radio, indétectable sans distance bounding, limite assumée (délai 2 s + seuil RSSI). R-3 : sur le même Wi-Fi, saturer les 4 connexions ou usurper le nom Bonjour, mais disponibilité seulement, tout est signé. R-4 : sur macOS, repli possible sur l'ancien Keychain si l'entitlement manque, à vérifier au premier lancement.

**Q34. Qu'est-ce que le red team n'a pas pu tester ?**
Les apps n'ont pas encore été testées sur appareil réel : les 105 tests couvrent RobAirKit, pas les écrans ni le BLE réel. Voir plus bas.

## 8. Usage de l'IA

**Q35. Qu'avez-vous fait de l'IA, et qui décide ?**
L'IA propose, l'équipe décide. Chaque prompt est dans `JOURNAL_IA.md`, avec ce qu'on a gardé ou corrigé. Le J2 §3 liste 14 écarts au J1 relevés en formalisant, soumis à validation. Les commits ne portent aucune attribution à l'IA.
*Piège : « Comment savez-vous que le code crypto est juste ? »* Relecture obligatoire par l'architecte (CODEOWNERS), 2 approbations, et tests d'attaque. Un test a trouvé un vrai bug (Q4).

---

## Questions qui fâchent (faiblesses ouvertes)

Principe : le dire avant qu'on nous le demande, expliquer le risque réel, dire ce qu'on ferait ensuite. Ne rien minimiser.

**F1. « Votre crypto est dans les apps, pas dans le package qui est testé. »**
Vrai : `VaultStore` et `MacStores` font encore de la crypto dans les apps. Le but du package RobAirKit (105 tests) était de tout centraliser. Réponse : le coeur des protocoles est testé, ces deux stockages ne le sont pas aussi bien. Prochaine étape : les déplacer dans RobAirKit et les tester. Le risque est une erreur de stockage, pas une faille de protocole.

**F2. « Vous disiez comparer en temps constant. »**
`ackSecret` est comparé avec `==` et non en temps constant. Risque réel faible : c'est un aléa à usage unique, comparé par l'iPhone après réception depuis le Mac, donc la fenêtre d'un attaquant qui mesure le temps est très étroite. Mais c'est incohérent avec notre règle, et le correctif est simple (`isValidAuthenticationCode` ou comparaison constante).

**F3. « `ackSecret` en clair dans la file, c'est un secret ? »**
Le JSON de la file contient l'`ackSecret` en clair. La file est protégée par `CompleteUnlessOpen` (exception justifiée du J1 §3.1), mais le secret n'est pas chiffré à part. Impact : qui lit la file sur l'iPhone peut forger un accusé et vider la file. Ce n'est pas la confidentialité des positions, qui restent chiffrées HPKE. Correctif à prévoir : chiffrer ou dériver l'`ackSecret`.

**F4. « `mac_id` et `epoch` ne sont pas signés dans la télémétrie. »**
Vrai : ils sont hors de la signature K_tel. `mac_id` entre toutefois dans l'info HPKE (étiquette ‖ iphone_id ‖ mac_id), ce qui lie le chiffrement. `epoch` est authentifié autrement : il est dans l'AAD AES-GCM de l'enveloppe (`v ‖ iphone_id ‖ epoch`, Telemetry.swift:97-101). Si on le modifie en route, le Mac prend une autre clé privée ou ne trouve pas d'époque, et le déchiffrement échoue (`authenticationFailed`). Un attaquant ne peut pas rechiffrer la charge signée, puisqu'il ne la voit jamais en clair. Le seul qui pourrait la rechiffrer vers un autre Mac est le Mac destinataire lui-même : risque très faible. À présenter comme une dette connue et corrigeable en ajoutant ces champs à la signature, sans changer les primitives.

**F5. « Vos apps ont-elles tourné sur un vrai iPhone ? »**
Pas encore sur appareil. Les 105 tests passent sur macOS et Linux, la Secure Enclave, Face ID, le BLE réel et le GPS en arrière-plan ne sont pas validés sur matériel. Dire clairement : c'est le risque numéro un avant la démo. Expiration des profils à 7 jours : réinstaller la veille.

**F6. « Le J2 dit 103 tests et l'écart 4 ouvert, votre doc est incohérente. »**
Oui, le J2 est en retard sur les décisions (105 tests, écart 4 tranché, relais gardé). À mettre à jour avant l'oral, ou à annoncer.

**F7. « Le relais voit l'IP et l'heure, c'est une fuite. »**
Vrai, c'est un risque résiduel accepté (J1 §4, ligne I Relais). Le contenu reste chiffré et signé, aucune IP n'est journalisée, la durée de vie est de 72 h. Le relais n'est pas dans le socle.

**F8. « Le journal est sur le Mac qui est peut-être compromis. »**
Oui. Le journal détecte la falsification, il ne la rend pas impossible, et il ne protège pas contre un attaquant qui a K_journal et l'ancre. La preuve non répudiable vient des signatures Secure Enclave jointes, pas du fichier lui-même.
