/// Moteur RAG (Retrieval-Augmented Generation) - Mémoire Industrielle
class RAGService {
  // Base de données locale issue de "Fiches de Bugs Base complet.md"
  final List<Map<String, String>> _knowledgeBase = [
    {
      "keywords": "i2c, raspberry, pi, arduino, uno, nano, sda, scl",
      "context":
          "RÈGLE DE SÉCURITÉ (BUG-009) : Un conflit de niveaux logiques (Voltage Mismatch) existe entre l'Arduino (5V) et le Raspberry Pi (3.3V STRICT). Un convertisseur de niveau logique est OBLIGATOIRE sur les lignes SDA/SCL.",
    },
    {
      "keywords": "masse, gnd, ground, plusieurs, composants",
      "context":
          "RÈGLE DE CÂBLAGE (BUG-014) : Saturation des broches GND. Lors de la génération d'un schéma avec plusieurs composants, il faut stipuler un bus de masse commun (daisy-chaining) plutôt que des connexions individuelles vers le MCU.",
    },
    {
      "keywords": "buzzer, son, alarme, tone",
      "context":
          "RÈGLE LOGICIELLE (BUG-025) : Race condition Timer AVR. Pour le buzzer, ne JAMAIS utiliser tone(pin, freq, duree). Utiliser le pattern sécurisé : tone(pin, freq); delay(duree); noTone(pin);. Broches du buzzer wokwi : '1' (GND) et '2' (Signal).",
    },
    {
      "keywords": "lcd, ecran, affichage, 1602",
      "context":
          "RÈGLE MATÉRIELLE (Fiche LCD) : Pour le wokwi-lcd1602 en I2C, l'attribut `\"attrs\": {\"pins\": \"i2c\"}` est OBLIGATOIRE sur la part dans le JSON, sinon le simulateur affichera le brochage parallèle.",
    },
    {
      "keywords": "ldr, lumiere, photoresistance",
      "context":
          "RÈGLE MATÉRIELLE (Fiche LDR) : Le composant wokwi-photoresistor-sensor nécessite un pont diviseur. Une résistance de 10 kΩ doit être placée entre la sortie analogique (AO) et le GND pour une lecture fiable.",
    },
  ];

  /// Recherche les règles industrielles pertinentes selon la requête utilisateur
  List<String> retrieveContext(String query) {
    final q = query.toLowerCase();
    final results = <String>[];

    for (final entry in _knowledgeBase) {
      final keywords = entry["keywords"]!.split(", ");
      if (keywords.any((k) => q.contains(k))) {
        results.add(entry["context"]!);
      }
    }

    return results;
  }
}
