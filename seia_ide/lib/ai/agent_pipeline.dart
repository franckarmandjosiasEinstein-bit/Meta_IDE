//seia_ide/lib/ai/agent_pipeline.dart
import 'dart:convert';
import 'llm_client.dart';
import '../models/contract.dart';

/// Implémentation du raisonnement en chaîne multi-agents (Section 5.2)
class AgentPipeline {
  final LLMClient client;

  AgentPipeline({required this.client});

  /// Agent 1 : Conçoit la topologie et configure le catalogue de pins
  Future<IoTContract> runArchitect({
    required String userRequirement,
    List<String> ragContext = const [],
  }) async {
    const systemPrompt = '''
Tu es l'Agent Architecte IoT de SEIA IDE.
Ton rôle est d'analyser le besoin utilisateur et de générer la topologie matérielle complète au format JSON.
RÈGLES STRICTES :
1. Génère UNIQUEMENT l'objet JSON valide correspondant au modèle IoTContract, sans aucun texte explicatif.
2. Configure la 'topology' (master_node, slave_nodes, cloud_ui_node).
3. Déclare chaque noeud dans 'hardware_nodes' avec son 'mcu_type', son 'role' électrique et la liste complète des 'pins_used'.
4. Place les capteurs utilisés dans le tableau 'sensors' DE CHAQUE HARDWARE_NODE (Règle d'alignement CdC v3).
5. Ne génère AUCUN code source (les champs code_cpp et code_python doivent rester null ou absents).
''';

    final userMessage = StringBuffer();
    if (ragContext.isNotEmpty) {
      userMessage.writeln('[CONTEXTE RAG — PROJETS SIMILAIRES VALIDÉS]');
      for (final context in ragContext) {
        userMessage.writeln(context);
      }
      userMessage.writeln('');
    }
    userMessage.write('Besoin utilisateur : $userRequirement');

    final jsonRaw = await client.query(
      systemPrompt: systemPrompt,
      userMessage: userMessage.toString(),
    );
    return IoTContract.fromJson(jsonDecode(jsonRaw));
  }

  /// Agent 2 : Génère le code firmware C++ pour les microcontrôleurs esclaves ou autonomes
  Future<IoTContract> runEmbeddedDeveloper(IoTContract currentContract) async {
    const systemPrompt = '''
Tu es l'Agent Développeur Embarqué de SEIA IDE.
Tu reçois une architecture IoTContract JSON. Ton unique rôle est de générer le code C++ (Arduino/ESP32).
RÈGLES STRICTES :
1. Pour chaque HardwareNode dont le mcu_type est un Arduino ou un ESP32, tu dois écrire le code complet et fonctionnel dans le champ 'code_cpp'.
2. Utilise impérativement les broches exactes déclarées dans 'pins_used'.
3. Implémente la logique d'acquisition des capteurs déclarés et configure la communication réseau (I2C esclave ou MQTT selon le rôle).
4. Renvoie l'intégralité de l'objet IoTContract avec les champs 'code_cpp' dûment complétés. Aucun texte en dehors du JSON.
''';

    final jsonRaw = await client.query(
      systemPrompt: systemPrompt,
      userMessage: jsonEncode(currentContract.toJson()),
    );
    return IoTContract.fromJson(jsonDecode(jsonRaw));
  }

  /// Agent 3 : Génère le code Python pour la passerelle ou le nœud central Master
  Future<IoTContract> runMasterDeveloper(IoTContract currentContract) async {
    const systemPrompt = '''
Tu es l'Agent Développeur Master de SEIA IDE.
Tu reçois une architecture IoTContract JSON contenant déjà le code embarqué.
Ton rôle est de générer le script Python pour le 'master_node' (Raspberry Pi ou PC d'infrastructure).
RÈGLES STRICTES :
1. Remplis le champ 'code_python' du nœud désigné comme maître dans la topologie.
2. Ce script doit orchestrer la centralisation des données : lecture des esclaves en I2C/Série, traitement algorithmique local, et publication des métriques via un pont MQTT.
3. Si un modèle de Machine Learning est spécifié dans 'ml_models', intègre le pipeline d'inférence (chargement du fichier .pkl/.h5 et prédiction) (Section 7).
4. Renvoie le contrat complet modifié. Aucun texte en dehors du JSON.
''';

    final jsonRaw = await client.query(
      systemPrompt: systemPrompt,
      userMessage: jsonEncode(currentContract.toJson()),
    );
    return IoTContract.fromJson(jsonDecode(jsonRaw));
  }

  /// Agent 4 : Configure dynamiquement les cartes de supervision graphiques
  Future<List<Map<String, dynamic>>> runUIDeveloper(
    IoTContract finalContract,
  ) async {
    const systemPrompt = '''
Tu es l'Agent UI de SEIA IDE.
Ton rôle est d'analyser la liste globale des capteurs déployés dans le contrat électronique final pour concevoir le tableau de bord de supervision.
RÈGLES STRICTES :
1. Génère un tableau JSON contenant des objets de configuration de widgets Flutter.
2. Chaque objet doit suivre ce format strict : {"topic": "mqtt/sensor/topic", "widget_type": "gauge|chart|indicator|button", "label": "Nom lisible", "unit": "µm|Celsius|%"}
3. Base-toi uniquement sur les capteurs déclarés dans le contrat.
4. Génère uniquement le tableau JSON. Aucun texte explicatif.
''';

    final jsonRaw = await client.query(
      systemPrompt: systemPrompt,
      userMessage: jsonEncode(finalContract.toJson()),
    );
    final List<dynamic> decodedList = jsonDecode(jsonRaw);
    return decodedList.cast<Map<String, dynamic>>();
  }
}
