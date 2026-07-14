1. Analyse Post-Mortem de l'Interaction

Ce qui n'a pas été parfaitement exprimé par l'utilisateur (Vous) :

    La demande initiale ("un feu tricolore") était très vaste. Vous n'aviez pas précisé les broches physiques que vous vouliez utiliser, ni les durées exactes des feux.

    Le transfert de code : Lors de la copie dans Wokwi, une altération accidentelle du code a eu lieu (perte d'un zéro sur les temporisations millis()), ce qui a faussé le comportement automatique.

Ce que l'IA (Moi) aurait dû faire pour être meilleure :

    Meilleures instructions de câblage : Je vous ai donné des instructions purement textuelles et individuelles (relier chaque LED au GND séparément). J'aurais dû vous proposer directement le concept de "GND partagé" (daisy-chaining) qui est la norme.

    Précision du rendu JSON : En tant qu'IA générant pour un simulateur (ou pour le futur moteur Flutter de rendu 2D), j'aurais dû anticiper l'orientation des composants physiques (le fameux "flip" que vous avez dû trouver tout seul).

2. Nouvelles Fiches de Bugs pour la Base RAG

Voici les fiches formatées selon votre gabarit strict, prêtes à être ingérées par le système.

## BUG-014 — Saturation des broches GND (Absence de chaînage)

    Catégorie : Matériel / Électrique

    Sévérité : Mineur (mais limitant pour l'évolutivité)

    Projet source : Test MVP - Feu Tricolore (Simulation Wokwi)

    Symptôme observé : Câblage complexe ou impossibilité de relier tous les composants à la masse, car l'Arduino Nano ne dispose que de 2 broches GND physiques.

    Diagnostic (cause racine) : Les instructions de câblage de l'IA demandaient une connexion individuelle directe de chaque composant vers le MCU, ignorant la réalité physique des montages sur breadboard.

    Solution appliquée : Chaînage des masses (daisy-chaining) : relier les cathodes des actionneurs entre elles, puis tirer un fil unique vers le GND du MCU.

    Règle de prévention pour l'IA : Lors de la génération d'un schéma impliquant plusieurs composants (comme des LEDs ou des capteurs I2C), le JSON matériel et les instructions textuelles DOIVENT stipuler un bus de masse commun (GND partagé) plutôt que des connexions MCU individuelles.

    Règle de sécurité liée : Aucune (Bonne pratique de routage).

    Tags : gnd, masse-commune, routage, daisy-chaining, breadboard

## BUG-015 — Altération silencieuse des constantes de temps

    Catégorie : Logiciel / Logique temporelle

    Sévérité : Majeur

    Projet source : Test MVP - Feu Tricolore (Simulation Wokwi)

    Symptôme observé : Le cycle automatique du système s'exécute à une fréquence indétectable visuellement (effet de clignotement ultra-rapide ou impression de LED éteinte).

    Diagnostic (cause racine) : Les constantes de temps dans la fonction millis() (ex: 3000 ms) ont été altérées (ex: 300) lors du transfert ou de la manipulation du code, rendant la machine d'état inopérante pour l'œil humain.

    Solution appliquée : Restauration des bonnes valeurs en millisecondes.

    Règle de prévention pour l'IA : Pour tout code C++ / Python impliquant des délais critiques pour l'interaction humaine, l'IA DOIT déclarer les temps sous forme de constantes globales explicites en début de fichier (ex: const unsigned long TEMPS_ROUGE = 3000;) plutôt que de placer les valeurs "en dur" dans les conditions if, afin de faciliter la relecture et d'éviter les erreurs de frappe.

    Règle de sécurité liée : Aucune.

    Tags : millis, constantes, magic-numbers, temporisation, machine-etat
