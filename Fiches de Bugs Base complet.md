# Fiches de Bugs — Base de Connaissance Technique (v2 — consolidée)

**Objectif de ce document.** Recenser, sous un format structuré et réutilisable, les bugs réellement rencontrés et résolus dans les projets déjà réalisés (Serre Intelligente, Plateforme Véhiculaire Industrielle, TP3, TP4, Contrôle Terminal Final, Test MVP - Feu Tricolore, Station d'Agriculture de Précision, Jeu de Mémoire Simon). Ce document sert deux usages directs :

1. **Jalon 2 (RAG) :** chaque fiche est une unité de connaissance indexable, pour que l'IA évite de reproduire ces erreurs lors de la génération de code ou de configuration.
2. **Jalon 3 / Cahier des charges Section 6 :** certaines fiches valident empiriquement des règles de sécurité déjà formalisées (ex. conflits de tension), d'autres en suggèrent de nouvelles à ajouter au moteur de règles.

C'est un document vivant : on continue à y ajouter des fiches au même format à chaque nouveau bug identifié.

> **Note de consolidation (juin 2026).** Cette version fusionne dans la base unique les fiches qui avaient été rédigées séparément pour le Projet 1 (Feu Tricolore), le Projet 2 (Station d'Agriculture) et le Projet 3 (Jeu Simon). Deux points restent à trancher avant l'ingestion RAG (Jalon 2) :
>
> 1. **Trou de numérotation BUG-011 à BUG-013.** Aucune fiche correspondante n'existe dans les documents fournis — la numérotation passe directement de BUG-010 à BUG-014. À vérifier : bugs jamais rédigés en fiche, ou fiches perdues/non retransmises ? Si c'est un oubli définitif, la numérotation peut être laissée telle quelle (un gap n'empêche pas l'indexation RAG), mais autant le savoir avant de s'y référer plus tard.
> 2. **Fiches BUG-020 à BUG-025 incomplètes.** Contrairement aux fiches 001-019, qui renseignent systématiquement les huit champs du gabarit, les fiches du Projet 3 (Jeu Simon) omettaient dans les documents sources les champs *Projet source*, *Tags*, et souvent *Solution appliquée* / *Diagnostic*. Ils ont été reconstitués ci-dessous quand ils étaient déductibles sans ambiguïté (ex. *Projet source*, *Tags*), et marqués **`(à compléter)`** quand l'information n'était tout simplement pas présente dans le document source — pour ne pas inventer de contenu technique non vérifié. À valider/compléter, la qualité du retrieval RAG dépendant directement de la richesse de ces champs.

## Gabarit (à copier pour toute nouvelle fiche)

```
## BUG-0XX — [Titre court]
- **Catégorie :** [Matériel / Logiciel / Réseau / Cryptographie / Concurrence / Déploiement]
- **Sévérité :** [Bloquant / Majeur / Mineur]
- **Projet source :** [nom du projet] — [section/figure de référence]
- **Symptôme observé :** ...
- **Diagnostic (cause racine) :** ...
- **Solution appliquée :** ...
- **Règle de prévention pour l'IA :** ...
- **Règle de sécurité liée (si applicable) :** ...
- **Tags :** mot-clé1, mot-clé2, ...
```

## Index

| ID | Titre | Catégorie | Sévérité | Projet source |
|----|-------|-----------|----------|----------------|
| BUG-001 | Sensibilité à la casse des fichiers | Logiciel | Majeur | Serre Intelligente |
| BUG-002 | Listener MQTT dupliqué | Réseau | Bloquant | Serre Intelligente |
| BUG-003 | Installation InfluxDB (clé GPG / version) | Déploiement | Majeur | Serre Intelligente |
| BUG-004 | Clé publique ECC au mauvais format (PEM vs DER) | Cryptographie | Bloquant | Serre Intelligente |
| BUG-005 | Image caméra figée (buffer OpenCV) | Logiciel | Majeur | Serre Intelligente |
| BUG-006 | Boot loop ESP32-CAM (conflit DTR/RTS) | Matériel | Bloquant | Plateforme Véhiculaire |
| BUG-007 | Collisions de Client ID MQTT | Réseau | Majeur | Plateforme Véhiculaire |
| BUG-008 | Conflit de synchronisation I2C (clock stretching) | Matériel | Bloquant | TP3 |
| BUG-009 | Conflit de niveaux logiques 5V/3.3V | Matériel | Bloquant | TP3 |
| BUG-010 | Lecture prématurée d'un fichier en écriture (race condition) | Concurrence | Majeur | TP4 |
| BUG-011 à BUG-013 | *— non utilisés / fiches introuvables —* | — | — | — |
| BUG-014 | Saturation des broches GND (Absence de chaînage) | Matériel | Mineur | Test MVP - Feu Tricolore |
| BUG-015 | Altération silencieuse des constantes de temps | Logiciel | Majeur | Test MVP - Feu Tricolore |
| BUG-016 | Arbre de décision exclusif pour alertes multiples | Logiciel | Majeur | Station d'Agriculture |
| BUG-017 | Interface muette sur l'état global (Absence d'UI State) | Logiciel | Mineur | Station d'Agriculture |
| BUG-018 | Régression fonctionnelle par omission (Perte UART) | Logiciel | Majeur | Station d'Agriculture |
| BUG-019 | Fourniture de code fragmenté (Snippet anti-pattern) | IA | Majeur | Station d'Agriculture |
| BUG-020 | Violation de la règle de Découverte | IA | Bloquant | Jeu Simon |
| BUG-021 | Absence de retour visuel sur l'état du jeu | Logiciel | Majeur | Jeu Simon |
| BUG-022 | Mute silencieux du simulateur web | Environnement | Mineur | Jeu Simon |
| BUG-023 | Faux-contact virtuel (Erreur nomenclature JSON) | Matériel | Bloquant | Jeu Simon |
| BUG-024 | Effet de « Freeze » par blocage temporel | Logiciel | Majeur | Jeu Simon |
| BUG-025 | Race condition Timer AVR (Freeze matériel) | Logiciel | Bloquant | Jeu Simon |

---

## BUG-001 — Sensibilité à la casse des noms de fichiers (Linux)
- **Catégorie :** Logiciel / Environnement
- **Sévérité :** Majeur
- **Projet source :** Serre Intelligente — Section V.A
- **Symptôme observé :** Les modifications apportées au code semblaient sans effet à l'exécution, malgré les corrections enregistrées.
- **Diagnostic (cause racine) :** Sous Linux, `Cloud.py` et `CLOUD.py` sont deux fichiers distincts. Un ancien doublon obsolète était exécuté à la place de la version corrigée.
- **Solution appliquée :** Suppression des doublons et vérification systématique du contenu réel du fichier exécuté (recherche de mots-clés dans le fichier effectivement chargé).
- **Règle de prévention pour l'IA :** Imposer une convention de nommage strictement cohérente (une seule casse) pour tous les fichiers générés d'un même projet ; ne jamais produire deux variantes de casse d'un même nom dans les livrables.
- **Règle de sécurité liée :** Aucune (qualité logicielle, pas sécurité matérielle).
- **Tags :** linux, nommage-fichiers, debogage, environnement

## BUG-002 — Conflit de configuration du broker MQTT (listener dupliqué)
- **Catégorie :** Réseau / Configuration
- **Sévérité :** Bloquant
- **Projet source :** Serre Intelligente — Section V.B
- **Symptôme observé :** Mosquitto refusait de démarrer.
- **Diagnostic (cause racine) :** Déclaration `listener 1883` dupliquée dans plusieurs fichiers de configuration du broker.
- **Solution appliquée :** Consolidation en un unique `listener` dans un seul fichier de configuration.
- **Règle de prévention pour l'IA :** Tout fichier de configuration Mosquitto généré doit contenir une seule directive `listener` par port ; vérifier l'absence de fichiers de configuration concurrents avant de livrer.
- **Règle de sécurité liée :** Aucune.
- **Tags :** mqtt, mosquitto, configuration, broker

## BUG-003 — Installation d'InfluxDB (clé GPG manquante / version incompatible)
- **Catégorie :** Déploiement
- **Sévérité :** Majeur
- **Projet source :** Serre Intelligente — Section V.C
- **Symptôme observé :** Échec d'installation via le dépôt APT, ou installation involontaire d'une version 1 incompatible avec le reste de la chaîne.
- **Diagnostic (cause racine) :** Dépôt APT mal configuré (clé GPG manquante) au moment de l'installation.
- **Solution appliquée :** Installation manuelle via l'archive binaire officielle de la version 2, copiée dans les chemins système, avec relance manuelle à chaque session (limitation assumée).
- **Règle de prévention pour l'IA :** Toujours spécifier explicitement la version cible (v2) dans les instructions d'installation InfluxDB générées, et proposer par défaut une unité `systemd` pour le démarrage automatique plutôt qu'un lancement manuel.
- **Règle de sécurité liée :** Aucune.
- **Tags :** influxdb, deploiement, apt, systemd

## BUG-004 — Clé publique ECC au mauvais format (PEM vs DER)
- **Catégorie :** Cryptographie
- **Sévérité :** Bloquant
- **Projet source :** Serre Intelligente — Section V.D
- **Symptôme observé :** Erreur de type non supporté lors du chargement de la clé publique côté maître (Raspberry Pi).
- **Diagnostic (cause racine) :** La clé publique du Cloud, publiée en MQTT avec le drapeau `retained`, était au format PEM alors que le code de chargement attendait du DER.
- **Solution appliquée :** Passage systématique au format DER, publié sur un topic MQTT dédié.
- **Règle de prévention pour l'IA :** Tout échange de clé publique ECC via MQTT entre nœuds doit utiliser le format DER de façon homogène sur l'ensemble de la chaîne (génération, publication, chargement) ; documenter explicitement le format choisi dans le code généré.
- **Règle de sécurité liée :** Cette fiche complète, sans s'y substituer, les règles de sécurité électriques de la Section 6.2 du cahier des charges — à étendre à une catégorie « cohérence cryptographique » du moteur de règles si le projet le justifie.
- **Tags :** ecc, ecies, mqtt, format-cle, der, pem

## BUG-005 — Image caméra figée (tampon interne OpenCV)
- **Catégorie :** Logiciel / Matériel (webcam)
- **Sévérité :** Majeur
- **Projet source :** Serre Intelligente — Section V.E
- **Symptôme observé :** L'image affichée restait figée, même en obstruant l'objectif de la webcam.
- **Diagnostic (cause racine) :** La webcam était ouverte une seule fois puis lue uniquement à chaque cycle (~30 s) ; le tampon interne d'OpenCV renvoyait une image obsolète au lieu d'une image fraîche.
- **Solution appliquée :** Introduction d'un thread dédié lisant la caméra en continu (~1 Hz) et réécrivant le fichier image, couplé à un affichage en iframe auto-rafraîchissant côté dashboard.
- **Règle de prévention pour l'IA :** Toute capture caméra destinée à un affichage cyclique à basse fréquence doit être implémentée avec un thread de lecture continue dédié — jamais une ouverture/lecture ponctuelle au moment du cycle.
- **Règle de sécurité liée :** Aucune.
- **Tags :** opencv, webcam, thread, buffer, dashboard

## BUG-006 — Boot loop de l'ESP32-CAM (conflit DTR/RTS)
- **Catégorie :** Matériel / Communication série
- **Sévérité :** Bloquant
- **Projet source :** Plateforme Véhiculaire Industrielle — Section 4.1 (rencontré aussi, de façon plus légère, dans TP4 Edge-to-Cloud)
- **Symptôme observé :** L'ESP32-CAM entrait dans une boucle de redémarrage infinie à la lecture du flux série depuis Python (`pyserial`).
- **Diagnostic (cause racine) :** L'ouverture du port série par Python active par défaut les broches DTR/RTS, ce qui force un reset matériel de l'ESP32 ; un problème de *brownout* au démarrage du capteur optique aggravait l'instabilité.
- **Solution appliquée :** Désactivation du détecteur de brownout dans le firmware C++ (`WRITE_PERI_REG(RTC_CNTL_BROWN_OUT_REG, 0)`) ; désactivation des signaux DTR/RTS côté Python immédiatement après ouverture du port, suivie d'un délai de 2,5 s et d'un vidage du buffer (`flushInput()`) ; synchronisation par handshake personnalisé (caractère `'C'` attendu par l'ESP).
- **Règle de prévention pour l'IA :** Tout code Python pilotant un module à base d'ESP32 via port série doit désactiver explicitement DTR/RTS après ouverture du port et inclure un délai de stabilisation avant toute lecture/écriture.
- **Règle de sécurité liée :** Aucune (fiabilité, pas sécurité électrique).
- **Tags :** esp32-cam, dtr-rts, pyserial, brownout, boot-loop

## BUG-007 — Collisions de Client ID MQTT
- **Catégorie :** Réseau / Sécurité applicative
- **Sévérité :** Majeur
- **Projet source :** Plateforme Véhiculaire Industrielle — Section 4.2
- **Symptôme observé :** Déconnexions aléatoires en cascade côté Cloud, avec erreur `InvalidTag` lors du déchiffrement des paquets.
- **Diagnostic (cause racine) :** Des processus Python fantômes tournaient en arrière-plan avec le même `Client_ID` MQTT ; le broker Mosquitto expulsait tour à tour les clients en conflit, tronquant les paquets et faisant échouer la vérification GCM.
- **Solution appliquée :** Purge des processus résiduels (`pkill -f Cloud.py`, `fuser -k /dev/ttyUSB0`) et génération d'un `Client_ID` MQTT unique de manière dynamique à chaque exécution (`random.randint()`).
- **Règle de prévention pour l'IA :** Tout script générant un client MQTT doit construire son `Client_ID` dynamiquement à l'exécution — jamais une constante en dur — pour éviter toute collision en cas de processus résiduel.
- **Règle de sécurité liée :** Aucune directement, mais la corrélation entre collision MQTT et échec d'authentification AES-GCM est à documenter dans le moteur de diagnostic des consoles de débogage (Section 8 du cahier des charges).
- **Tags :** mqtt, client-id, collision, aes-gcm, invalidtag

## BUG-008 — Conflit de synchronisation I2C (clock stretching avec capteur lent)
- **Catégorie :** Matériel / Protocole I2C
- **Sévérité :** Bloquant
- **Projet source :** TP3 — Architecture Distribuée I2C/MQTT, Section 4.1
- **Symptôme observé :** Risque de blocage de la ligne I2C si le maître interroge l'esclave plus fréquemment que le capteur ne peut répondre.
- **Diagnostic (cause racine) :** Le capteur DHT11 est limité à ~2 Hz d'échantillonnage ; une requête I2C plus fréquente force l'esclave à faire attendre le maître (*clock stretching*) pendant l'acquisition.
- **Solution appliquée :** Utilisation de variables globales en RAM sur l'Arduino : la routine d'interruption I2C (`requestEvent()`) répond instantanément avec la dernière valeur connue, sans jamais lire le capteur ni bloquer le bus pendant l'ISR.
- **Règle de prévention pour l'IA :** Toute routine I2C esclave déclenchée par le maître (`requestEvent` ou équivalent) ne doit jamais effectuer une lecture de capteur bloquante dans le gestionnaire d'interruption — toujours répondre à partir d'une valeur déjà mise en cache, rafraîchie de façon asynchrone dans la boucle principale.
- **Règle de sécurité liée :** Aucune (fiabilité protocolaire).
- **Tags :** i2c, clock-stretching, dht11, interruption, isr

## BUG-009 — Conflit de niveaux logiques 5V/3.3V (bus I2C Arduino–RPi)
- **Catégorie :** Matériel / Électrique
- **Sévérité :** Bloquant (risque de destruction matérielle)
- **Projet source :** TP3 — Architecture Distribuée I2C/MQTT, Section 4.2
- **Symptôme observé :** Risque d'endommagement irrémédiable du Raspberry Pi en cas de connexion directe du bus.
- **Diagnostic (cause racine) :** L'ATmega328P de l'Arduino opère en logique 5V, tandis que le SoC ARM du Raspberry Pi exige une logique stricte 3.3V sur ses GPIO ; une connexion SDA/SCL directe expose la RPi à une surtension.
- **Solution appliquée :** Insertion d'un convertisseur de niveau logique bidirectionnel (ou diviseur de tension) sur les lignes SDA et SCL entre les deux domaines de tension.
- **Règle de prévention pour l'IA :** **Déjà couvert par le moteur de règles du cahier des charges** (Section 6.2, code `VOLTAGE_MISMATCH`). Cette fiche constitue la validation empirique directe de cette règle : elle prouve que le cas n'est pas théorique et qu'il s'est produit dans un projet réel de l'équipe.
- **Règle de sécurité liée :** Section 6.2 — `VOLTAGE_MISMATCH` (conflit de tension entre une broche émettrice 5V et une broche réceptrice 3.3V).
- **Tags :** i2c, niveau-logique, 5v, 3v3, voltage-mismatch, securite-electrique

## BUG-010 — Lecture prématurée d'un fichier en cours d'écriture (race condition)
- **Catégorie :** Logiciel / Concurrence
- **Sévérité :** Majeur
- **Projet source :** TP4 — Edge-to-Cloud ECC/MQTT/Node-RED, Section 3
- **Symptôme observé :** Erreurs `ENOENT` côté Node-RED lors de la lecture du fichier JSON déchiffré.
- **Diagnostic (cause racine) :** Le nœud `Watch` de Node-RED détectait la création du fichier dès son ouverture par le script Python de déchiffrement, avant que celui-ci ait terminé d'écrire le contenu complet.
- **Solution appliquée :** Ajout d'un nœud de délai après la détection de création de fichier, pour laisser le temps au script Python de terminer l'écriture avant toute lecture.
- **Règle de prévention pour l'IA :** Tout pipeline générant un fichier de façon asynchrone puis le surveillant via un watcher (Node-RED ou équivalent) doit soit écrire dans un fichier temporaire puis le renommer (écriture atomique), soit insérer un délai de sécurité après détection — ne jamais lire un fichier immédiatement à sa création.
- **Règle de sécurité liée :** Aucune, mais pertinent pour la conception des consoles de débogage multi-nœuds (Section 8) qui reposent elles aussi sur la lecture de flux générés de façon asynchrone.
- **Tags :** race-condition, node-red, fichiers-asynchrones, ecriture-atomique

---

*(BUG-011 à BUG-013 : non utilisés — voir note de consolidation en tête de document.)*

---

## BUG-014 — Saturation des broches GND (Absence de chaînage)
- **Catégorie :** Matériel / Électrique
- **Sévérité :** Mineur (mais limitant pour l'évolutivité)
- **Projet source :** Test MVP - Feu Tricolore (Simulation Wokwi)
- **Symptôme observé :** Câblage complexe ou impossibilité de relier tous les composants à la masse, car l'Arduino Nano ne dispose que de 2 broches GND physiques.
- **Diagnostic (cause racine) :** Les instructions de câblage de l'IA demandaient une connexion individuelle directe de chaque composant vers le MCU, ignorant la réalité physique des montages sur breadboard.
- **Solution appliquée :** Chaînage des masses (daisy-chaining) : relier les cathodes des actionneurs entre elles, puis tirer un fil unique vers le GND du MCU.
- **Règle de prévention pour l'IA :** Lors de la génération d'un schéma impliquant plusieurs composants (comme des LEDs ou des capteurs I2C), le JSON matériel et les instructions textuelles DOIVENT stipuler un bus de masse commun (GND partagé) plutôt que des connexions MCU individuelles.
- **Règle de sécurité liée :** Aucune (Bonne pratique de routage).
- **Tags :** gnd, masse-commune, routage, daisy-chaining, breadboard

## BUG-015 — Altération silencieuse des constantes de temps
- **Catégorie :** Logiciel / Logique temporelle
- **Sévérité :** Majeur
- **Projet source :** Test MVP - Feu Tricolore (Simulation Wokwi)
- **Symptôme observé :** Le cycle automatique du système s'exécute à une fréquence indétectable visuellement (effet de clignotement ultra-rapide ou impression de LED éteinte).
- **Diagnostic (cause racine) :** Les constantes de temps dans la fonction `millis()` (ex: 3000 ms) ont été altérées (ex: 300) lors du transfert ou de la manipulation du code, rendant la machine d'état inopérante pour l'œil humain.
- **Solution appliquée :** Restauration des bonnes valeurs en millisecondes.
- **Règle de prévention pour l'IA :** Pour tout code C++ / Python impliquant des délais critiques pour l'interaction humaine, l'IA DOIT déclarer les temps sous forme de constantes globales explicites en début de fichier (ex: `const unsigned long TEMPS_ROUGE = 3000;`) plutôt que de placer les valeurs « en dur » dans les conditions `if`, afin de faciliter la relecture et d'éviter les erreurs de frappe.
- **Règle de sécurité liée :** Aucune.
- **Tags :** millis, constantes, magic-numbers, temporisation, machine-etat

## BUG-016 — Arbre de décision exclusif pour alertes multiples
- **Catégorie :** Logiciel / Logique métier
- **Sévérité :** Majeur
- **Projet source :** Station d'Agriculture de Précision (Projet 2)
- **Symptôme observé :** Une alerte sur un capteur (ex: sol très sec) masque le statut normal ou intermédiaire d'un autre capteur (ex: température). Le système affiche des alertes constantes et illisibles.
- **Diagnostic (cause racine) :** L'évaluation de multiples variables critiques a été condensée dans une seule chaîne `if / else if` avec l'opérateur logique `||` (OU). L'Arduino sort du bloc d'évaluation dès qu'une seule sous-condition est remplie, ignorant l'état global du reste du système.
- **Solution appliquée :** Séparation de l'évaluation : utiliser des variables booléennes tampons (ex: `bool alerteCritique = false;`) évaluées indépendamment pour chaque capteur, puis appliquer l'état final en fonction de l'accumulation de ces booléens.
- **Règle de prévention pour l'IA :** Lors de la conception de fonctions évaluant l'état de multiples capteurs pour piloter un système d'alerte, l'IA NE DOIT JAMAIS grouper l'évaluation de capteurs de natures différentes (ex: Température et Sol) dans un même bloc conditionnel. Elle DOIT évaluer chaque capteur séparément en modifiant un « état d'alerte global » avant de piloter les actionneurs.
- **Règle de sécurité liée :** Aucune.
- **Tags :** if-else, logique-booleenne, etat-alerte, capteurs-multiples

## BUG-017 — Interface muette sur l'état global du système (Absence d'UI State)
- **Catégorie :** Logiciel / Interface Utilisateur (UI)
- **Sévérité :** Mineur (Défaut d'ergonomie)
- **Projet source :** Station d'Agriculture de Précision (Projet 2)
- **Symptôme observé :** Les actionneurs physiques (LEDs) reflètent l'état d'alerte, mais l'interface textuelle (LCD) affiche les données brutes sans fournir le contexte de l'alarme (Normale, Avertissement, Critique) à l'utilisateur.
- **Diagnostic (cause racine) :** Le bloc logique d'évaluation pilotait directement le matériel sans mettre à jour une variable d'état globale exploitable par le bloc d'affichage.
- **Solution appliquée :** Création d'une variable globale (`etatStation`). La fonction d'évaluation met à jour cette variable au lieu de piloter uniquement le GPIO. La fonction d'affichage lit cette variable pour enrichir le texte (ajout des balises [V], [J], [R]).
- **Règle de prévention pour l'IA :** Lors de la conception de systèmes avec un afficheur local (LCD/OLED), l'IA DOIT implémenter une architecture basée sur l'état. Toute décision prise par la logique métier doit être stockée dans une variable globale accessible par la fonction de rendu d'écran.
- **Règle de sécurité liée :** Aucune.
- **Tags :** ui, lcd, machine-etat, ergonomie, variables-globales

## BUG-018 — Régression fonctionnelle par omission (Perte UART)
- **Catégorie :** Logiciel / Réseau
- **Sévérité :** Majeur (Perte de télémétrie)
- **Projet source :** Station d'Agriculture de Précision (Projet 2)
- **Symptôme observé :** Lors de la mise à jour logicielle ciblant l'écran LCD, les envois de logs vers le moniteur série (UART) de l'ordinateur ont disparu.
- **Diagnostic (cause racine) :** L'attention portée à une nouvelle fonctionnalité (IHM locale) a provoqué la suppression accidentelle d'une fonctionnalité existante requise par l'architecture globale (Télémétrie Edge-to-PC).
- **Solution appliquée :** Réintégration de la fonction `envoyerDonneesSerie()` appelée de façon asynchrone dans la boucle principale.
- **Règle de prévention pour l'IA :** Lors de la modification d'un code existant, l'IA NE DOIT JAMAIS supprimer les fonctions de télémétrie réseau ou série (`Serial.print`, `MQTT.publish`) à moins d'une demande explicite de l'utilisateur.
- **Règle de sécurité liée :** Aucune.
- **Tags :** regression, uart, telemetrie, serial-print

## BUG-019 — Fourniture de code fragmenté (Snippet anti-pattern)
- **Catégorie :** IA / Format de réponse
- **Sévérité :** Majeur (Risque de casse logicielle)
- **Projet source :** Station d'Agriculture de Précision (Projet 2)
- **Symptôme observé :** L'utilisateur est contraint de chercher manuellement où insérer des morceaux de code de remplacement, ce qui entraîne fréquemment des erreurs de syntaxe, des accolades manquantes ou des régressions fonctionnelles.
- **Diagnostic (cause racine) :** Tentative du modèle d'économiser de la longueur de génération en ne fournissant que les fonctions modifiées (« snippets ») plutôt que le fichier complet.
- **Solution appliquée :** Exigence absolue d'un rendu de code monolithique unifié.
- **Règle de prévention pour l'IA :** Lors de toute création, modification, ou correction d'un fichier source (C++, Python, etc.), l'IA a l'interdiction stricte de fournir des « morceaux de code à remplacer ». L'IA DOIT obligatoirement générer l'intégralité du code source mis à jour, de la ligne 1 à la dernière ligne, prêt à être copié-collé d'un seul bloc par l'utilisateur.
- **Règle de sécurité liée :** Intégrité logicielle.
- **Tags :** format-reponse, snippets, code-complet, copier-coller

## BUG-020 — Violation de la règle de Découverte
- **Catégorie :** IA / Comportement System Prompt
- **Sévérité :** Bloquant
- **Projet source :** Jeu de Mémoire Simon (Projet 3)
- **Symptôme observé :** L'IA a généré du code et du JSON immédiatement, imposant ses propres choix sans consulter l'utilisateur.
- **Diagnostic (cause racine) :** Le LLM a contourné la directive de questionnement par volonté de résolution rapide.
- **Solution appliquée :** `(à compléter — non renseigné dans le document source)`
- **Règle de prévention pour l'IA :** INTERDICTION STRICTE de générer du code au premier échange. L'IA DOIT poser 1 à 2 questions pour valider le matériel souhaité avant toute proposition.
- **Règle de sécurité liée :** Aucune.
- **Tags :** decouverte, dialogue-utilisateur, system-prompt, comportement-ia

## BUG-021 — Absence de retour visuel sur l'état du jeu
- **Catégorie :** Logiciel / Interface Utilisateur (UI)
- **Sévérité :** Majeur
- **Projet source :** Jeu de Mémoire Simon (Projet 3)
- **Symptôme observé :** L'utilisateur est contraint de deviner son score ou d'utiliser le moniteur série.
- **Diagnostic (cause racine) :** `(à compléter — non renseigné dans le document source)`
- **Solution appliquée :** `(à compléter — non renseigné dans le document source)`
- **Règle de prévention pour l'IA :** Pour toute interaction impliquant un score ou un suivi complexe, proposer d'office l'intégration d'un écran local (ex: LCD I2C).
- **Règle de sécurité liée :** Aucune.
- **Tags :** ui, score, feedback-visuel, lcd

## BUG-022 — Mute silencieux du simulateur web
- **Catégorie :** Environnement / Simulateur (Wokwi)
- **Sévérité :** Mineur
- **Projet source :** Jeu de Mémoire Simon (Projet 3)
- **Symptôme observé :** Le buzzer ne produit aucun son.
- **Diagnostic (cause racine) :** Blocage de l'API Web Audio par les navigateurs faute d'interaction préalable de l'utilisateur.
- **Solution appliquée :** `(à compléter — non renseigné dans le document source)`
- **Règle de prévention pour l'IA :** Prévoir un écran « Appuyez pour commencer » ou avertir l'utilisateur de cliquer sur la zone de simulation pour débloquer l'audio.
- **Règle de sécurité liée :** Aucune.
- **Tags :** wokwi, web-audio, simulateur, buzzer

## BUG-023 — Faux-contact virtuel (Erreur nomenclature JSON)
- **Catégorie :** Matériel / Simulateur (Wokwi)
- **Sévérité :** Bloquant
- **Projet source :** Jeu de Mémoire Simon (Projet 3)
- **Symptôme observé :** Composant ignoré par le simulateur sans erreur explicite.
- **Diagnostic (cause racine) :** Invention de noms de broches (`+` et `-` au lieu de `1` et `2` pour le buzzer).
- **Solution appliquée :** `(à compléter — non renseigné dans le document source)`
- **Règle de prévention pour l'IA :** INTERDICTION STRICTE d'inventer des labels de broches dans le `diagram.json`. Utiliser la nomenclature officielle de Wokwi.
- **Règle de sécurité liée :** Aucune.
- **Tags :** wokwi, diagram-json, nomenclature-broches, simulateur

## BUG-024 — Effet de « Freeze » par blocage temporel
- **Catégorie :** Logiciel / Expérience Utilisateur (UX)
- **Sévérité :** Majeur
- **Projet source :** Jeu de Mémoire Simon (Projet 3)
- **Symptôme observé :** Impression de plantage suite à une erreur du joueur (silence + inactivité longue).
- **Diagnostic (cause racine) :** `(à compléter — non renseigné dans le document source)`
- **Solution appliquée :** `(à compléter — non renseigné dans le document source)`
- **Règle de prévention pour l'IA :** Ne JAMAIS imposer un `delay()` bloquant supérieur à 1 seconde sans animation visuelle/sonore explicite. Rendre la main à l'utilisateur rapidement après un Game Over.
- **Règle de sécurité liée :** Aucune.
- **Tags :** ux, delay, freeze, game-over

## BUG-025 — Race condition Timer AVR (Freeze matériel)
- **Catégorie :** Logiciel / Cœur AVR (Bas niveau)
- **Sévérité :** Bloquant
- **Projet source :** Jeu de Mémoire Simon (Projet 3)
- **Symptôme observé :** Gel complet du microcontrôleur avec la dernière LED allumée en permanence.
- **Diagnostic (cause racine) :** Conflit d'interruption matériel dû à l'utilisation de `tone(pin, freq, duree)` suivi d'un `delay(duree)`.
- **Solution appliquée :** Remplacement par le pattern sécurisé `tone(pin, freq); delay(duree); noTone(pin);` — validé a posteriori par comparaison avec le code de référence d'Uri Shaked (architecture Arcade Simon), qui n'utilise lui non plus jamais le 3ᵉ argument de durée de `tone()`, confirmant qu'il s'agit bien d'une bonne pratique industrielle et non d'un contournement ad hoc.
- **Règle de prévention pour l'IA :** L'IA ne DOIT JAMAIS utiliser le 3ème argument de la fonction `tone()`. Elle DOIT utiliser le pattern sécurisé : `tone(pin, freq); delay(duree); noTone(pin);`.
- **Règle de sécurité liée :** Aucune (fiabilité du cœur AVR, pas sécurité électrique).
- **Tags :** tone, timer-avr, race-condition, buzzer
