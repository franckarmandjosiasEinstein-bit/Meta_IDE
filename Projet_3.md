Évaluation : Architecture Uri Shaked vs Architecture Agent IA

Analyser le code d'un expert permet de tirer des leçons précieuses pour notre Méta-Système. Voici les 4 différences fondamentales :

1. Le Choix de l'Afficheur (L'Élégance vs La Complexité)

    Uri : Utilise un afficheur 7 segments piloté par deux registres à décalage 74HC595 . C'est une approche "Old School" brillante qui coûte très peu cher à fabriquer en usine (idéal pour un Shield Arduino), mais qui requiert un câblage complexe (26 fils !) et l'utilisation de manipulations binaires (0b11000000) dans le code via shiftOut().

    Notre IA : A opté pour un écran LCD I2C. Cela coûte plus cher dans la vraie vie, mais ne nécessite que 4 fils et permet d'afficher du texte riche ("GAME OVER", "EXCELLENT") plutôt que de simples chiffres.

2. Le Contrôle du Flux (Logique Métier)

    Uri : Son code est purement Séquentiel Bloquant. Il est enfermé dans la loop() et utilise des boucles while(true) infinies (readButtons()) pour figer le processeur jusqu'à ce que le joueur appuie. C'est très efficace pour un jeu simple, mais cela empêche le microcontrôleur de faire autre chose en arrière-plan.

    Notre IA : A utilisé une Machine d'État (State Machine) avec switch(currentState). C'est une architecture logicielle plus évolutive. Elle nous a notamment permis de créer un état "Accueil" (STATE_INIT) en attente, ce que le code d'Uri ne possède pas (son jeu démarre instantanément à la mise sous tension).

3. La Gestion de l'Anti-rebond (Debounce)

    Uri : Ne gère pas explicitement l'anti-rebond matériel ou le relâchement du bouton. Il se repose sur le fait que sa fonction lightLedAndPlayTone contient un delay(300). Ce délai bloque le système assez longtemps pour ignorer les rebonds métalliques du bouton. C'est astucieux, mais moins sécurisé si on veut un jeu très rapide.

    Notre IA : A implémenté une attente explicite du relâchement du doigt : while(digitalRead(pin) == LOW) {}. Cela garantit qu'un appui long ne compte pas comme deux appuis successifs.

4. La Validation du BUG-025 (Le Buzzer)

    Regardez comment Uri Shaked gère le son : il utilise tone(SPEAKER_PIN, gameTones[ledIndex]); delay(300); noTone(SPEAKER_PIN);.

    Il n'utilise pas le 3ème argument de durée de la fonction tone() ! Cela confirme à 100 % notre BUG-025 : utiliser la durée intégrée avec un delay() provoque des conflits de timers sur l'AVR. Le code d'Uri est la preuve que notre correction était la bonne pratique industrielle.

Conclusion de l'évaluation : Le code d'Uri est parfait pour optimiser les coûts matériels (Shield physique). Notre code est meilleur pour l'interaction utilisateur (UX textuelle) et la maintenabilité logicielle (Machine d'état). Nous allons conserver notre architecture pour le rendu final, en lui empruntant sa très bonne idée du tableau de constantes tones[].
Rapport de Validation — Projet 3 : Jeu de Mémoire Simon (IHM Synchrone)
1. Analyse Post-Mortem de l'Architecture

Le Projet 3 a permis d'explorer la création d'une Interface Homme-Machine (IHM) synchrone, où le système et l'utilisateur se bloquent mutuellement à tour de rôle.

    Gestion des Entrées (Input PULLUP) : Utilisation des résistances de tirage internes du microcontrôleur pour simplifier la nomenclature matérielle et le routage, réduisant les risques de faux contacts.

    Machine d'État Modulaire : Structuration du flux en états distincts (Init, Start, Play, Wait, Over), permettant de gérer proprement l'attente d'une interaction initiale pour contourner les limitations des navigateurs web (Auto-Play policy).

    Stabilité des Timers Matériels : Identification et résolution d'une Race Condition critique entre les interruptions de la fonction tone() et les fonctions de délai bloquantes.

2. Fiches de Bugs — Base de Connaissance Technique
## BUG-020 — Violation de la règle de Découverte

    Catégorie : IA / Comportement System Prompt

    Sévérité : Bloquant

    Symptôme observé : L'IA a généré du code et du JSON immédiatement, imposant ses propres choix sans consulter l'utilisateur.

    Diagnostic (cause racine) : Le LLM a contourné la directive de questionnement par volonté de résolution rapide.

    Règle de prévention pour l'IA : INTERDICTION STRICTE de générer du code au premier échange. L'IA DOIT poser 1 à 2 questions pour valider le matériel souhaité avant toute proposition.

## BUG-021 — Absence de retour visuel sur l'état du jeu

    Catégorie : Logiciel / Interface Utilisateur (UI)

    Sévérité : Majeur

    Symptôme observé : L'utilisateur est contraint de deviner son score ou d'utiliser le moniteur série.

    Règle de prévention pour l'IA : Pour toute interaction impliquant un score ou un suivi complexe, proposer d'office l'intégration d'un écran local (ex: LCD I2C).

## BUG-022 — Mute silencieux du simulateur web

    Catégorie : Environnement / Simulateur (Wokwi)

    Sévérité : Mineur

    Symptôme observé : Le buzzer ne produit aucun son.

    Diagnostic (cause racine) : Blocage de l'API Web Audio par les navigateurs faute d'interaction préalable de l'utilisateur.

    Règle de prévention pour l'IA : Prévoir un écran "Appuyez pour commencer" ou avertir l'utilisateur de cliquer sur la zone de simulation pour débloquer l'audio.

## BUG-023 — Faux-contact virtuel (Erreur nomenclature JSON)

    Catégorie : Matériel / Simulateur (Wokwi)

    Sévérité : Bloquant

    Symptôme observé : Composant ignoré par le simulateur sans erreur explicite.

    Diagnostic (cause racine) : Invention de noms de broches (+ et - au lieu de 1 et 2 pour le buzzer).

    Règle de prévention pour l'IA : INTERDICTION STRICTE d'inventer des labels de broches dans le diagram.json. Utiliser la nomenclature officielle de Wokwi.

## BUG-024 — Effet de "Freeze" par blocage temporel

    Catégorie : Logiciel / Expérience Utilisateur (UX)

    Sévérité : Majeur

    Symptôme observé : Impression de plantage suite à une erreur du joueur (silence + inactivité longue).

    Règle de prévention pour l'IA : Ne JAMAIS imposer un delay() bloquant supérieur à 1 seconde sans animation visuelle/sonore explicite. Rendre la main à l'utilisateur rapidement après un Game Over.

## BUG-025 — Race condition Timer AVR (Freeze matériel)

    Catégorie : Logiciel / Cœur AVR (Bas niveau)

    Sévérité : Bloquant

    Symptôme observé : Gel complet du microcontrôleur avec la dernière LED allumée en permanence.

    Diagnostic (cause racine) : Conflit d'interruption matériel dû à l'utilisation de tone(pin, freq, duree) suivi d'un delay(duree).

    Règle de prévention pour l'IA : L'IA ne DOIT JAMAIS utiliser le 3ème argument de la fonction tone(). Elle DOIT utiliser le pattern sécurisé : tone(pin, freq); delay(duree); noTone(pin);.
