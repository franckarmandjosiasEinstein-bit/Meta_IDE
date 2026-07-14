import 'package:flutter/material.dart';
import '../models/contract.dart';
import '../ai/llm_client.dart';
import '../ai/agent_pipeline.dart';
import '../ai/rag_service.dart'; // 👈 NOUVEL IMPORT OBLIGATOIRE

enum AIPipelinePhase {
  idle,
  processingRAG,
  architecting,
  buildingFirmware,
  buildingMaster,
  configuringUI,
  completed,
  error,
}

class AIState extends ChangeNotifier {
  final AgentPipeline _pipeline;
  final RAGService _ragService = RAGService(); // 👈 INSTANCIATION DU RAG

  AIPipelinePhase _currentPhase = AIPipelinePhase.idle;
  IoTContract? _generatedContract;
  List<Map<String, dynamic>> _uiDashboardConfig = [];
  String? _errorMessage;
  final List<String> _chatLogs = [];

  AIState({required LLMClient llmClient})
      : _pipeline = AgentPipeline(client: llmClient);

  AIPipelinePhase get currentPhase => _currentPhase;
  IoTContract? get generatedContract => _generatedContract;
  List<Map<String, dynamic>> get uiDashboardConfig => _uiDashboardConfig;
  String? get errorMessage => _errorMessage;
  List<String> get chatLogs => List.unmodifiable(_chatLogs);

  Future<void> generateProject(String userPrompt) async {
    _currentPhase = AIPipelinePhase.processingRAG;
    _errorMessage = null;
    _chatLogs.add('👤 $userPrompt');
    notifyListeners();

    try {
      _chatLogs.add('🤖 Recherche de patterns industriels similaires dans la base RAG...');
      
      // 🧠 LECTURE DE TES FICHES DE BUGS (RAG)
      final ragContext = _ragService.retrieveContext(userPrompt);
      if (ragContext.isNotEmpty) {
        _chatLogs.add('✅ RAG : ${ragContext.length} règle(s) de sécurité/câblage trouvée(s).');
      } else {
        _chatLogs.add('⚠️ RAG : Aucun précédent trouvé. Conception from scratch.');
      }

      _currentPhase = AIPipelinePhase.architecting;
      notifyListeners();

      _chatLogs.add('🤖 Lancement de l\'Agent Architecte (Conception topologique)...');
      final topologyContract = await _pipeline.runArchitect(
        userRequirement: userPrompt,
        ragContext: ragContext, // 👈 INJECTION DES RÈGLES DANS L'IA
      );
      _chatLogs.add('✅ Topologie matérielle validée par l\'Architecte.');

      _currentPhase = AIPipelinePhase.buildingFirmware;
      notifyListeners();
      _chatLogs.add('🤖 Lancement de l\'Agent Embarqué (Génération du firmware C++)...');
      final firmwareContract = await _pipeline.runEmbeddedDeveloper(
        topologyContract,
      );
      _chatLogs.add('✅ Firmware MCU injecté avec succès.');

      _currentPhase = AIPipelinePhase.buildingMaster;
      notifyListeners();
      _chatLogs.add('🤖 Lancement de l\'Agent Master (Génération de l\'orchestration Python)...');
      final masterContract = await _pipeline.runMasterDeveloper(
        firmwareContract,
      );
      _chatLogs.add('✅ Code d\'infrastructure Master généré.');

      _currentPhase = AIPipelinePhase.configuringUI;
      notifyListeners();
      _chatLogs.add('🤖 Lancement de l\'Agent UI (Configuration des cartes de supervision)...');
      final uiConfig = await _pipeline.runUIDeveloper(masterContract);

      _generatedContract = masterContract;
      _uiDashboardConfig = uiConfig;
      _currentPhase = AIPipelinePhase.completed;
      _chatLogs.add('🎉 Architecture IoT & IA Embarquée compilée à 100% avec succès.');
    } catch (e) {
      _currentPhase = AIPipelinePhase.error;
      _errorMessage = e.toString();
      _chatLogs.add('❌ Erreur fatale : $_errorMessage');
    } finally {
      notifyListeners();
    }
  }

  void resetSession() {
    _currentPhase = AIPipelinePhase.idle;
    _generatedContract = null;
    _uiDashboardConfig.clear();
    _errorMessage = null;
    _chatLogs.clear();
    notifyListeners();
  }
}