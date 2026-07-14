# Fiches Composants — Base de Connaissance Matérielle

**Objectif de ce document.** Décrire, pour chaque type de MCU et de périphérique réellement utilisé, ses broches et leur type électrique/fonctionnel, au format défini par la Section 6.1 du cahier des charges v3. Cette base alimente deux mécanismes de l'application Flutter :

1. **Le moteur de règles (Section 6.2)** : pour chaque connexion `["partA:pinX", "partB:pinY", ...]` du schéma, on résout `pinX` et `pinY` via leur fiche composant respective, puis on vérifie la compatibilité de leurs types dans la matrice globale ci-dessous.
2. **Le moteur de rendu 2D (Section 6.3)** : chaque fiche sera complétée plus tard par une image annotée du composant ; pour l'instant, elle ne fournit que les identifiants de broches nécessaires au moteur de règles.

> **Décision actée dans cet échange : le schéma de câblage de l'IDE adopte le format `diagram.json` de Wokwi** (`parts[]` + `connections[]`) plutôt qu'un format `pins_used[]` maison. Le `component_id` de chaque fiche ci-dessous est donc, **quand le composant existe réellement dans Wokwi**, son `type` Wokwi exact (ex. `wokwi-arduino-nano`) — jamais une variante inventée (cf. BUG-023). Un seul composant de cette base n'est **pas** un type Wokwi : voir l'avertissement sur le Raspberry Pi plus bas.

## Correction par rapport au brouillon précédent (Gemini)

Trois choses ont été corrigées en reprenant ce brouillon :

1. **La `compatibility_matrix` était construite broche-par-broche avec des noms de broches littéraux d'autres composants** (ex. la cathode de la LED listait `["GND", "1"]`, où `"1"` est une broche du buzzer). Ce design ne passe pas à l'échelle : ajouter un nouveau composant obligerait à rouvrir et modifier toutes les fiches existantes susceptibles de s'y connecter. Le cahier des charges (Section 6.2) prévoit une matrice **par type de broche**, pas par broche littérale — c'est ce design qui est repris ici, et même poussé un peu plus loin : la matrice est extraite **une seule fois, globalement** (voir tableau ci-dessous) plutôt que dupliquée dans chaque fiche comme le fait l'exemple Listing 2 du cahier des charges. Une seule source de vérité à corriger si une règle change.
2. **Le vocabulaire de types de broches était réinventé composant par composant** (`GPIO_DIGITAL`, `INPUT_DIGITAL`, `DATA_IO`, `SWITCH`, `PASSIVE`, `GND_SINK`...) au lieu de réutiliser les 8 types déjà actés en Section 6.1. La base ci-dessous n'utilise que ce vocabulaire officiel, **plus un seul type ajouté** : `passive` (broche d'un composant passif à 2 bornes, ex. résistance), qui manquait dans la taxonomie d'origine. À valider avec toi si tu veux l'intégrer formellement à la Section 6.1.
3. **Le set de MCU était instable et le Raspberry Pi a disparu deux fois.** Le brouillon a ajouté Uno/Mega/ESP32/STM32/Pi Pico, puis le « fichier complet et définitif » suivant a silencieusement perdu Mega, ESP32, STM32 et Pi Pico sans le dire, en annonçant quand même « 11 composants indispensables ». Le Raspberry Pi — explicitement demandé deux fois — n'a jamais été livré, dans aucune des deux versions.

## Mise à jour : validation par Set/Netlist (proposition validée)

L'idée de regrouper les connexions en **Sets d'équipotentielles** (une broche de départ, toutes les broches atteignables uniquement par des fils — jamais en traversant l'intérieur d'un composant) avant de chercher les combinaisons interdites **remplace avantageusement** la limite V1 décrite plus bas : elle détecte les courts-circuits routés sur plusieurs fils (ex. via un rail de breadboard) sans jamais déclencher de fausse alerte sur un montage passant légitimement par une résistance. C'est la bonne approche — c'est littéralement le concept de *Netlist* utilisé par les outils EDA professionnels (KiCad, Altium…), correctement adapté ici. Le détail de l'implémentation (et ses propres bugs à corriger) est traité séparément ci-dessous.

## ⚠️ Le Raspberry Pi ne peut pas être un « `wokwi-` quelque chose »

Wokwi simule des microcontrôleurs (Arduino, ESP32, ATtiny, **Pi Pico**…), pas un ordinateur Linux complet. Le « Raspberry Pi Pico » que Wokwi liste dans son catalogue est une puce RP2040 — un microcontrôleur, sans rapport avec le Raspberry Pi 4 utilisé dans tes topologies B/C (un SBC qui fait tourner Python sous Linux, agrégateur I2C + pont MQTT). Il n'existe aucun type Wokwi pour un vrai Raspberry Pi avec son header 40 broches.

Conséquence directe sur la décision « schéma = format Wokwi » : ça reste le bon choix pour tout nœud Arduino/ESP, mais **le nœud Raspberry Pi ne pourra jamais être collé tel quel dans Wokwi pour test** — ce n'était de toute façon pas testable autrement (aucun de nos 3 projets simulés n'a utilisé de RPi). La fiche ci-dessous existe pour que le moteur de règles puisse quand même valider le câblage I2C RPi↔Arduino (notamment le risque 5V/3.3V déjà documenté en BUG-009), mais son `component_id` ne porte volontairement **pas** le préfixe `wokwi-`, pour ne pas faire croire au moteur de rendu qu'il peut générer un `diagram.json` collable dans Wokwi pour ce nœud.

## Taxonomie des types de broches (Section 6.1, étendue)

| Type | Description |
|------|-------------|
| `power_5v` / `power_3v3` | Alimentation 5V ou 3.3V |
| `gnd` | Masse |
| `digital_io` | E/S numérique (MCU, ou broche numérique d'un capteur/actionneur) |
| `analog_in` | Signal analogique (entrée ADC du MCU, ou broche de sortie analogique d'un capteur) |
| `pwm_out` | Sortie PWM |
| `i2c_sda` / `i2c_scl` | Bus I2C |
| `uart_tx` / `uart_rx` | Liaison série |
| `spi_mosi` / `spi_miso` / `spi_sclk` / `spi_cs` *(ajoutés)* | Bus SPI (ex. RFID RC522) |
| `i2c_sda_id` / `i2c_scl_id` *(ajoutés)* | Bus I2C réservé à l'EEPROM d'identification des HATs (Raspberry Pi uniquement) — ne doit jamais être confondu avec le bus `i2c_sda`/`i2c_scl` général |
| `passive` *(ajouté)* | Borne d'un composant passif à 2 bornes (résistance) — ne porte pas de sens directionnel propre |
| `not_connected` | Broche neutre — toute connexion déclenche une alerte |

## Matrice de compatibilité globale (source unique)

Le moteur de règles vérifie, pour chaque connexion `A:pinX — B:pinY`, que le type de `pinX` figure dans la liste ci-dessous pour le type de `pinY` (et réciproquement, la matrice est symétrique sauf pour l'UART).

```json
{
  "power_5v":      ["power_5v", "passive"],
  "power_3v3":      ["power_3v3", "passive"],
  "gnd":            ["gnd", "passive"],
  "digital_io":     ["digital_io", "pwm_out", "passive"],
  "analog_in":      ["analog_in", "passive"],
  "pwm_out":        ["pwm_out", "digital_io", "passive"],
  "i2c_sda":        ["i2c_sda"],
  "i2c_scl":        ["i2c_scl"],
  "i2c_sda_id":     ["i2c_sda_id"],
  "i2c_scl_id":     ["i2c_scl_id"],
  "uart_tx":        ["uart_rx"],
  "uart_rx":        ["uart_tx"],
  "spi_mosi":       ["spi_mosi"],
  "spi_miso":       ["spi_miso"],
  "spi_sclk":       ["spi_sclk"],
  "spi_cs":         ["spi_cs"],
  "passive":        ["power_5v", "power_3v3", "gnd", "digital_io", "analog_in", "pwm_out", "passive"],
  "not_connected":  []
}
```

**Note (UART) :** contrairement aux autres paires, `uart_tx` n'est compatible qu'avec `uart_rx` (croisement TX↔RX), pas avec lui-même — le cahier des charges ne le précisait pas explicitement, c'est une clarification apportée ici.

**Note (SPI) :** contrairement à l'UART, le SPI n'est PAS croisé dans cette base : les modules périphériques (ex. RC522) labellisent leur propre broche "MOSI"/"MISO"/"SCK"/"CS" en miroir direct du maître, donc `spi_mosi` se relie à `spi_mosi`, etc. — comme l'I2C, pas comme l'UART.

**Note (I2C ID) :** `i2c_sda_id`/`i2c_scl_id` (broches dédiées à l'EEPROM d'identification des HATs sur le Raspberry Pi) sont volontairement incompatibles avec `i2c_sda`/`i2c_scl` standards dans la matrice — toute tentative de les utiliser comme bus I2C général doit être bloquée.

**Limite V1, désormais levée :** la version précédente de cette fiche notait qu'une vérification *par paire de broches* ne détecterait pas un court-circuit 5V→GND routé sur plusieurs fils. La validation par **Set/Netlist** (composantes connexes du graphe de connexions, sans jamais traverser l'intérieur d'un composant) résout ce point — voir la note plus haut. La matrice ci-dessus reste la source unique consultée par cette validation pour chaque paire de types présents dans un même Set.

## Gabarit (à copier pour toute nouvelle fiche)

```json
{
  "component_id": "wokwi-xxx",
  "category": "MCU | Capteur | Actionneur | Affichage | Composant passif",
  "operating_voltage": "5V | 3.3V",
  "max_current_per_pin_mA": 0,
  "source": "Testé empiriquement (Projet X) | Documentation officielle Wokwi | Brochage standard fabricant — non testé",
  "pins": [
    { "id": "...", "label": "...", "type": "..." }
  ],
  "notes": "..."
}
```

## Index

| component_id | Catégorie | Source |
|---|---|---|
| `wokwi-arduino-nano` | MCU | Testé empiriquement (Projets 1, 2, 3) |
| `wokwi-arduino-uno` | MCU | Documentation officielle Wokwi |
| `wokwi-esp32-devkit-v1` | MCU | Documentation Wokwi + exemples communautaires |
| `raspberry_pi_4` *(non-Wokwi)* | MCU | Brochage standard fabricant — non testé dans Wokwi |
| `wokwi-led` | Actionneur | Testé empiriquement (Projets 1, 2, 3) |
| `wokwi-resistor` | Composant passif | Testé empiriquement (Projets 1, 2, 3) |
| `wokwi-pushbutton` | Capteur (entrée) | Testé empiriquement (Projet 3) + Documentation Wokwi |
| `wokwi-buzzer` | Actionneur | Testé empiriquement (Projet 3, post-BUG-023) |
| `wokwi-dht22` | Capteur | Testé empiriquement (Projet 2) |
| `wokwi-lcd1602` | Affichage | Testé empiriquement (Projets 2, 3) |
| `wokwi-photoresistor-sensor` | Capteur | Testé empiriquement (Projet 2) |
| `wokwi-potentiometer` | Capteur (simulation) | Testé empiriquement (Projet 2) |
| `wokwi-relay-module` | Actionneur | Testé empiriquement (Projet 2) |

---

## `wokwi-arduino-nano`
```json
{
  "component_id": "wokwi-arduino-nano",
  "category": "MCU",
  "operating_voltage": "5V",
  "max_current_per_pin_mA": 20,
  "source": "Testé empiriquement dans les Projets 1 (Feu Tricolore), 2 (Station Agricole) et 3 (Simon)",
  "pins": [
    { "id": "GND.1", "label": "GND", "type": "gnd" },
    { "id": "GND.2", "label": "GND", "type": "gnd" },
    { "id": "GND.3", "label": "GND", "type": "gnd", "notes": "Présent par cohérence avec le modèle Uno (3 broches GND) — non sollicité directement dans nos tests." },
    { "id": "5V", "label": "5V", "type": "power_5v" },
    { "id": "3V3", "label": "3V3", "type": "power_3v3", "notes": "Non utilisé dans nos tests à ce jour." },
    { "id": "A0", "label": "A0", "type": "analog_in" },
    { "id": "A1", "label": "A1", "type": "analog_in" },
    { "id": "A4", "label": "A4/SDA", "type": "i2c_sda" },
    { "id": "A5", "label": "A5/SCL", "type": "i2c_scl" },
    { "id": "2", "label": "D2", "type": "digital_io" },
    { "id": "3", "label": "D3", "type": "digital_io", "notes": "PWM disponible sur le matériel réel." },
    { "id": "4", "label": "D4", "type": "digital_io" },
    { "id": "5", "label": "D5", "type": "digital_io" },
    { "id": "6", "label": "D6", "type": "digital_io", "notes": "PWM disponible sur le matériel réel." },
    { "id": "7", "label": "D7", "type": "digital_io" },
    { "id": "8", "label": "D8", "type": "digital_io" },
    { "id": "9", "label": "D9", "type": "digital_io", "notes": "PWM disponible sur le matériel réel." },
    { "id": "10", "label": "D10", "type": "digital_io", "notes": "PWM disponible sur le matériel réel." }
  ],
  "notes": "D11 à D13, A2/A3, A6/A7, VIN et AREF existent sur la carte réelle mais n'ont pas été sollicités dans nos 3 projets — à ajouter ici dès leur premier usage réel plutôt que par anticipation."
}
```

## `wokwi-arduino-uno`
```json
{
  "component_id": "wokwi-arduino-uno",
  "category": "MCU",
  "operating_voltage": "5V",
  "max_current_per_pin_mA": 20,
  "source": "Documentation officielle Wokwi (docs.wokwi.com/parts/wokwi-arduino-uno) — non encore testé dans un de nos projets simulés",
  "pins": [
    { "id": "GND.1", "label": "GND", "type": "gnd", "notes": "Située en haut de la carte, près de la broche 13." },
    { "id": "GND.2", "label": "GND", "type": "gnd" },
    { "id": "GND.3", "label": "GND", "type": "gnd" },
    { "id": "5V", "label": "5V", "type": "power_5v" },
    { "id": "VIN", "label": "VIN", "type": "power_5v", "notes": "Documenté comme connecté à la même alimentation positive que 5V." },
    { "id": "A4", "label": "A4/SDA", "type": "i2c_sda" },
    { "id": "A5", "label": "A5/SCL", "type": "i2c_scl" },
    { "id": "3", "label": "D3", "type": "digital_io", "notes": "PWM." },
    { "id": "5", "label": "D5", "type": "digital_io", "notes": "PWM." },
    { "id": "6", "label": "D6", "type": "digital_io", "notes": "PWM." },
    { "id": "9", "label": "D9", "type": "digital_io", "notes": "PWM." },
    { "id": "10", "label": "D10", "type": "digital_io", "notes": "PWM." },
    { "id": "11", "label": "D11", "type": "digital_io", "notes": "PWM." },
    { "id": "13", "label": "D13", "type": "digital_io", "notes": "Reliée à la LED \"L\" embarquée (LED_BUILTIN)." }
  ],
  "notes": "D'après la documentation Wokwi, les broches 3.3V, IOREF, AREF et RESET de l'Uno réel ne sont PAS disponibles dans la simulation Wokwi — à ne jamais proposer dans un câblage généré pour ce composant."
}
```

## `wokwi-esp32-devkit-v1`
```json
{
  "component_id": "wokwi-esp32-devkit-v1",
  "category": "MCU",
  "operating_voltage": "3.3V",
  "max_current_per_pin_mA": 12,
  "source": "Documentation Wokwi + exemples de projets communautaires (docs.wokwi.com/guides/esp32, projets wokwi.com) — non encore testé dans un de nos projets",
  "pins": [
    { "id": "GND.1", "label": "GND", "type": "gnd" },
    { "id": "GND.2", "label": "GND", "type": "gnd" },
    { "id": "GND.3", "label": "GND", "type": "gnd" },
    { "id": "3V3", "label": "3V3", "type": "power_3v3" },
    { "id": "5V", "label": "5V", "type": "power_5v", "notes": "Alimentation brute via USB, en amont du régulateur 3.3V — ne pas utiliser comme référence logique." },
    { "id": "21", "label": "GPIO21/SDA", "type": "i2c_sda", "notes": "SDA par défaut, confirmé sur deux exemples indépendants (I2C(scl=22,sda=21))." },
    { "id": "22", "label": "GPIO22/SCL", "type": "i2c_scl", "notes": "SCL par défaut." },
    { "id": "4", "label": "GPIO4", "type": "digital_io" },
    { "id": "5", "label": "GPIO5", "type": "digital_io" },
    { "id": "18", "label": "GPIO18", "type": "digital_io" },
    { "id": "19", "label": "GPIO19", "type": "digital_io" },
    { "id": "34", "label": "GPIO34", "type": "analog_in", "notes": "Entrée uniquement (ADC1) — ne peut PAS être utilisée en sortie. Confirmé par deux sources indépendantes (capteur ultrason ECHO, broche d'entrée)." }
  ],
  "notes": "Liste volontairement partielle (sur 38 broches au total) — ce composant n'a pas encore été simulé dans un de nos projets. À vérifier/compléter dans Wokwi avant tout premier déploiement réel sur ce composant, en particulier les broches GPIO0/2/5/12/15 qui ont des contraintes de boot strapping sur le matériel réel et ne doivent pas être proposées sans précaution par l'IA."
}
```

## `raspberry_pi_4` ⚠️ composant non-Wokwi
```json
{
  "component_id": "raspberry_pi_4",
  "category": "MCU",
  "operating_voltage": "3.3V",
  "max_current_per_pin_mA": 16,
  "source": "Brochage standard du header 40 broches (identique sur RPi 3/4/Zero) — composant absent du catalogue Wokwi, donc jamais testé en simulation. Resynchronisé sur le SVG fourni le 24/06, qui détaille les 40 broches.",
  "pins": [
    { "id": "P1", "label": "3.3V", "type": "power_3v3" },
    { "id": "P2", "label": "5V", "type": "power_5v" },
    { "id": "P3", "label": "GPIO2/SDA1", "type": "i2c_sda" },
    { "id": "P4", "label": "5V", "type": "power_5v" },
    { "id": "P5", "label": "GPIO3/SCL1", "type": "i2c_scl" },
    { "id": "P6", "label": "GND", "type": "gnd" },
    { "id": "P7", "label": "GPIO4/GPCLK0", "type": "digital_io" },
    { "id": "P8", "label": "GPIO14/TXD", "type": "uart_tx" },
    { "id": "P9", "label": "GND", "type": "gnd" },
    { "id": "P10", "label": "GPIO15/RXD", "type": "uart_rx" },
    { "id": "P11", "label": "GPIO17", "type": "digital_io" },
    { "id": "P12", "label": "GPIO18/PWM0", "type": "digital_io" },
    { "id": "P13", "label": "GPIO27", "type": "digital_io" },
    { "id": "P14", "label": "GND", "type": "gnd" },
    { "id": "P15", "label": "GPIO22", "type": "digital_io" },
    { "id": "P16", "label": "GPIO23", "type": "digital_io" },
    { "id": "P17", "label": "3.3V", "type": "power_3v3" },
    { "id": "P18", "label": "GPIO24", "type": "digital_io" },
    { "id": "P19", "label": "GPIO10/MOSI", "type": "spi_mosi" },
    { "id": "P20", "label": "GND", "type": "gnd" },
    { "id": "P21", "label": "GPIO9/MISO", "type": "spi_miso" },
    { "id": "P22", "label": "GPIO25", "type": "digital_io" },
    { "id": "P23", "label": "GPIO11/SCLK", "type": "spi_sclk" },
    { "id": "P24", "label": "GPIO8/CE0", "type": "spi_cs" },
    { "id": "P25", "label": "GND", "type": "gnd" },
    { "id": "P26", "label": "GPIO7/CE1", "type": "spi_cs" },
    { "id": "P27", "label": "ID_SD", "type": "i2c_sda_id", "notes": "Réservée à l'EEPROM des HATs. Ne pas utiliser pour l'I2C général." },
    { "id": "P28", "label": "ID_SC", "type": "i2c_scl_id", "notes": "Réservée à l'EEPROM des HATs. Ne pas utiliser pour l'I2C général." },
    { "id": "P29", "label": "GPIO5", "type": "digital_io" },
    { "id": "P30", "label": "GND", "type": "gnd" },
    { "id": "P31", "label": "GPIO6", "type": "digital_io" },
    { "id": "P32", "label": "GPIO12/PWM0", "type": "digital_io" },
    { "id": "P33", "label": "GPIO13/PWM1", "type": "digital_io" },
    { "id": "P34", "label": "GND", "type": "gnd" },
    { "id": "P35", "label": "GPIO19/PWM1", "type": "digital_io" },
    { "id": "P36", "label": "GPIO16", "type": "digital_io" },
    { "id": "P37", "label": "GPIO26", "type": "digital_io" },
    { "id": "P38", "label": "GPIO20", "type": "digital_io" },
    { "id": "P39", "label": "GND", "type": "gnd" },
    { "id": "P40", "label": "GPIO21", "type": "digital_io" }
  ],
  "notes": "AVERTISSEMENT CRITIQUE : tous les GPIO du Raspberry Pi sont en logique 3.3V STRICTE et NE SONT PAS tolérants au 5V — relier directement une sortie 5V d'un Arduino (Uno/Nano) viole la règle VOLTAGE_MISMATCH (Section 6.2) et endommage la carte de façon irréversible. C'est exactement le scénario déjà documenté en BUG-009 de la base de bugs — un convertisseur de niveau logique est obligatoire sur tout bus I2C Arduino↔RPi. Ce composant ne pouvant pas être un 'part' Wokwi, son schéma de câblage devra être représenté séparément du sous-diagramme Wokwi des nœuds Arduino/ESP dans le contrat JSON final (topologie B/C)."
}
```

## `wokwi-led`
```json
{
  "component_id": "wokwi-led",
  "category": "Actionneur",
  "operating_voltage": "N/A (passif vis-à-vis de la tension, dépend du MCU)",
  "source": "Testé empiriquement dans les Projets 1, 2 et 3",
  "pins": [
    { "id": "A", "label": "Anode (+)", "type": "digital_io" },
    { "id": "C", "label": "Cathode (-)", "type": "gnd" }
  ],
  "notes": "Doit systématiquement être câblée avec une résistance série en amont de l'anode (cf. BUG-012) — ce n'est pas vérifié par la matrice de compatibilité elle-même (limite V1), à imposer par une règle de génération séparée côté IA."
}
```

## `wokwi-resistor`
```json
{
  "component_id": "wokwi-resistor",
  "category": "Composant passif",
  "operating_voltage": "N/A",
  "source": "Testé empiriquement dans les Projets 1, 2 et 3",
  "pins": [
    { "id": "1", "label": "Borne 1", "type": "passive" },
    { "id": "2", "label": "Borne 2", "type": "passive" }
  ],
  "notes": "Valeur par défaut imposée pour la protection LED : 220 Ω (cf. BUG-012 — 22 Ω a détruit virtuellement le montage). Composant non polarisé, les deux bornes sont interchangeables."
}
```

## `wokwi-pushbutton`
```json
{
  "component_id": "wokwi-pushbutton",
  "category": "Capteur (entrée)",
  "operating_voltage": "N/A",
  "source": "Testé empiriquement (Projet 3) + confirmé par la documentation officielle Wokwi (docs.wokwi.com/parts/wokwi-pushbutton)",
  "pins": [
    { "id": "1.l", "label": "Contact 1, côté gauche", "type": "passive" },
    { "id": "1.r", "label": "Contact 1, côté droit", "type": "passive" },
    { "id": "2.l", "label": "Contact 2, côté gauche", "type": "passive" },
    { "id": "2.r", "label": "Contact 2, côté droit", "type": "passive" }
  ],
  "notes": "Les broches 1.l et 1.r sont toujours connectées entre elles (même chose pour 2.l/2.r), même bouton relâché — ce sont les CONTACTS 1 et 2 qui sont ouverts/fermés par l'appui. Pattern validé dans nos tests : un contact vers un digital_io du MCU configuré en INPUT_PULLUP, l'autre contact vers GND."
}
```

## `wokwi-buzzer`
```json
{
  "component_id": "wokwi-buzzer",
  "category": "Actionneur",
  "operating_voltage": "N/A",
  "source": "Testé empiriquement (Projet 3) — labels corrigés après BUG-023",
  "pins": [
    { "id": "1", "label": "Négatif", "type": "gnd" },
    { "id": "2", "label": "Positif", "type": "digital_io" }
  ],
  "notes": "RAPPEL BUG-023 : les broches sont nommées \"1\" et \"2\", jamais \"+\"/\"-\". RAPPEL BUG-025 : ne jamais utiliser tone(pin, freq, duree) suivi d'un delay(duree) — utiliser tone(pin, freq); delay(duree); noTone(pin);."
}
```

## `wokwi-dht22`
```json
{
  "component_id": "wokwi-dht22",
  "category": "Capteur",
  "operating_voltage": "5V ou 3.3V",
  "source": "Testé empiriquement (Projet 2)",
  "pins": [
    { "id": "VCC", "label": "VCC", "type": "power_5v" },
    { "id": "SDA", "label": "SDA", "type": "digital_io", "notes": "ATTENTION : nommée \"SDA\" par le composant Wokwi, mais ce N'EST PAS un bus I2C — c'est une unique broche de données en protocole propriétaire 1 fil. Ne jamais la relier à un vrai bus I2C partagé (A4/A5)." },
    { "id": "GND", "label": "GND", "type": "gnd" }
  ],
  "notes": "Échantillonnage limité à ~0.5 Hz (1 lecture toutes les 2 secondes minimum) — cf. logique déjà appliquée en Projet 2 (TEMPS_RAFRAICHISSEMENT_CAPTEURS = 2000 ms)."
}
```

## `wokwi-lcd1602`
```json
{
  "component_id": "wokwi-lcd1602",
  "category": "Affichage",
  "operating_voltage": "5V",
  "source": "Testé empiriquement (Projets 2 et 3)",
  "pins": [
    { "id": "GND", "label": "GND", "type": "gnd" },
    { "id": "VCC", "label": "VCC", "type": "power_5v" },
    { "id": "SDA", "label": "SDA", "type": "i2c_sda" },
    { "id": "SCL", "label": "SCL", "type": "i2c_scl" }
  ],
  "notes": "IMPORTANT pour le générateur de diagram.json : ces 4 broches I2C ne sont exposées que si l'attribut `\"attrs\": {\"pins\": \"i2c\"}` est présent sur la part. Sans cet attribut, le composant Wokwi expose son brochage parallèle standard (RS, EN, D4-D7, etc.) — une omission de cet attribut est un piège silencieux à ajouter en règle de génération pour l'IA, dans le même esprit que BUG-023."
}
```

## `wokwi-photoresistor-sensor`
```json
{
  "component_id": "wokwi-photoresistor-sensor",
  "category": "Capteur",
  "operating_voltage": "5V ou 3.3V",
  "source": "Testé empiriquement (Projet 2)",
  "pins": [
    { "id": "VCC", "label": "VCC", "type": "power_5v" },
    { "id": "GND", "label": "GND", "type": "gnd" },
    { "id": "AO", "label": "Sortie analogique", "type": "analog_in" }
  ],
  "notes": "Utilisée avec un pont diviseur (résistance 10 kΩ entre AO et GND) dans le Projet 2 — sans cette résistance, la lecture analogique n'est pas fiable."
}
```

## `wokwi-potentiometer`
```json
{
  "component_id": "wokwi-potentiometer",
  "category": "Capteur (simulation)",
  "operating_voltage": "5V ou 3.3V",
  "source": "Testé empiriquement (Projet 2)",
  "pins": [
    { "id": "VCC", "label": "VCC", "type": "power_5v" },
    { "id": "GND", "label": "GND", "type": "gnd" },
    { "id": "SIG", "label": "Curseur (sortie analogique)", "type": "analog_in" }
  ],
  "notes": "Dans le Projet 2, utilisé en remplacement d'une vraie sonde d'humidité du sol absente du matériel disponible (\"je vais mettre un potentiomètre pour le simuler\") — composant hors du dictionnaire officiel des 10 capteurs retenus (Section 3), à garder à l'esprit si l'IA doit distinguer un capteur réel d'un stand-in de simulation."
}
```

## `wokwi-relay-module`
```json
{
  "component_id": "wokwi-relay-module",
  "category": "Actionneur",
  "operating_voltage": "5V",
  "source": "Testé empiriquement (Projet 2)",
  "pins": [
    { "id": "VCC", "label": "VCC", "type": "power_5v" },
    { "id": "GND", "label": "GND", "type": "gnd" },
    { "id": "IN", "label": "Commande", "type": "digital_io" }
  ],
  "notes": "Piloté en logique directe dans nos tests (HIGH = relais activé) — à confirmer au cas par cas si un module relais réel utilisé physiquement est actif-bas (IN à LOW pour activer), ce qui est fréquent sur certains modules bon marché."
}
```
