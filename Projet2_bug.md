Rapport de Validation — Projet 2 : Station d'Agriculture de Précision
1. Analyse Post-Mortem de l'Architecture

Le Projet 2 a permis de valider avec succès le passage d'un script séquentiel simple à une véritable architecture de nœud IoT Edge (Topologie C). L'architecture matérielle et logicielle a prouvé sa résilience face à des contraintes industrielles réelles :

    Multitâche Coopératif (Non-bloquant) : Remplacement intégral des fonctions delay() par une machine d'état asynchrone utilisant millis(). Cela garantit que la lecture des capteurs, la mise à jour de l'écran LCD et la télémétrie UART s'exécutent de manière indépendante sans se bloquer mutuellement.

    Séparation des Préoccupations (Separation of Concerns) : Le code est strictement divisé en trois pôles : l'Acquisition (lecture capteurs), l'Évaluation (logique métier et relais), et la Restitution (UI sur LCD et Télémétrie sur PC).

    Partage d'État Global (State Management) : Création d'une variable globale (etatStation) qui sert de point de vérité unique. Les capteurs définissent cet état, et les interfaces (LCD, UART, LEDs) se contentent de le lire pour s'actualiser, évitant ainsi les contradictions.

2. Fiches de Bugs — Base de Connaissance Technique

Ces fiches sont formatées pour être ingérées par la base RAG de l'application et éviter la reproduction des erreurs rencontrées lors du prototypage.
## BUG-016 — Arbre de décision exclusif pour alertes multiples

    Catégorie : Logiciel / Logique métier

    Sévérité : Majeur

    Projet source : Projet 2 (Station d'agriculture)

    Symptôme observé : Une alerte sur un capteur (ex: sol très sec) masque le statut normal ou intermédiaire d'un autre capteur (ex: température). Le système affiche des alertes constantes et illisibles.

    Diagnostic (cause racine) : L'évaluation de multiples variables critiques a été condensée dans une seule chaîne if / else if avec l'opérateur logique || (OU). L'Arduino sort du bloc d'évaluation dès qu'une seule sous-condition est remplie, ignorant l'état global du reste du système.

    Solution appliquée : Séparation de l'évaluation : utiliser des variables booléennes tampons (ex: bool alerteCritique = false;) évaluées indépendamment pour chaque capteur, puis appliquer l'état final en fonction de l'accumulation de ces booléens.

    Règle de prévention pour l'IA : Lors de la conception de fonctions évaluant l'état de multiples capteurs pour piloter un système d'alerte, l'IA NE DOIT JAMAIS grouper l'évaluation de capteurs de natures différentes (ex: Température et Sol) dans un même bloc conditionnel. Elle DOIT évaluer chaque capteur séparément en modifiant un "état d'alerte global" avant de piloter les actionneurs.

    Règle de sécurité liée : Aucune.

    Tags : if-else, logique-booleenne, etat-alerte, capteurs-multiples

## BUG-017 — Interface muette sur l'état global du système (Absence d'UI State)

    Catégorie : Logiciel / Interface Utilisateur (UI)

    Sévérité : Mineur (Défaut d'ergonomie)

    Projet source : Projet 2 (Station d'agriculture)

    Symptôme observé : Les actionneurs physiques (LEDs) reflètent l'état d'alerte, mais l'interface textuelle (LCD) affiche les données brutes sans fournir le contexte de l'alarme (Normale, Avertissement, Critique) à l'utilisateur.

    Diagnostic (cause racine) : Le bloc logique d'évaluation pilotait directement le matériel sans mettre à jour une variable d'état globale exploitable par le bloc d'affichage.

    Solution appliquée : Création d'une variable globale (etatStation). La fonction d'évaluation met à jour cette variable au lieu de piloter uniquement le GPIO. La fonction d'affichage lit cette variable pour enrichir le texte (ajout des balises [V], [J], [R]).

    Règle de prévention pour l'IA : Lors de la conception de systèmes avec un afficheur local (LCD/OLED), l'IA DOIT implémenter une architecture basée sur l'état. Toute décision prise par la logique métier doit être stockée dans une variable globale accessible par la fonction de rendu d'écran.

    Règle de sécurité liée : Aucune.

    Tags : ui, lcd, machine-etat, ergonomie, variables-globales

## BUG-018 — Régression fonctionnelle par omission (Perte UART)

    Catégorie : Logiciel / Réseau

    Sévérité : Majeur (Perte de télémétrie)

    Projet source : Projet 2 (Station d'agriculture)

    Symptôme observé : Lors de la mise à jour logicielle ciblant l'écran LCD, les envois de logs vers le moniteur série (UART) de l'ordinateur ont disparu.

    Diagnostic (cause racine) : L'attention portée à une nouvelle fonctionnalité (IHM locale) a provoqué la suppression accidentelle d'une fonctionnalité existante requise par l'architecture globale (Télémétrie Edge-to-PC).

    Solution appliquée : Réintégration de la fonction envoyerDonneesSerie() appelée de façon asynchrone dans la boucle principale.

    Règle de prévention pour l'IA : Lors de la modification d'un code existant, l'IA NE DOIT JAMAIS supprimer les fonctions de télémétrie réseau ou série (Serial.print, MQTT.publish) à moins d'une demande explicite de l'utilisateur.

    Règle de sécurité liée : Aucune.

    Tags : regression, uart, telemetrie, serial-print

## BUG-019 — Fourniture de code fragmenté (Snippet anti-pattern)

    Catégorie : IA / Format de réponse

    Sévérité : Majeur (Risque de casse logicielle)

    Projet source : Projet 2 (Station d'agriculture)

    Symptôme observé : L'utilisateur est contraint de chercher manuellement où insérer des morceaux de code de remplacement, ce qui entraîne fréquemment des erreurs de syntaxe, des accolades manquantes ou des régressions fonctionnelles.

    Diagnostic (cause racine) : Tentative du modèle d'économiser de la longueur de génération en ne fournissant que les fonctions modifiées ("snippets") plutôt que le fichier complet.

    Solution appliquée : Exigence absolue d'un rendu de code monolithique unifié.

    Règle de prévention pour l'IA : Lors de toute création, modification, ou correction d'un fichier source (C++, Python, etc.), l'IA a l'interdiction stricte de fournir des "morceaux de code à remplacer". L'IA DOIT obligatoirement générer l'intégralité du code source mis à jour, de la ligne 1 à la dernière ligne, prêt à être copié-collé d'un seul bloc par l'utilisateur.

    Règle de sécurité liée : Intégrité logicielle.

    Tags : format-reponse, snippets, code-complet, copier-coller
