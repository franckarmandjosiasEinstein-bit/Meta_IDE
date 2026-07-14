//seia_ide/lib/widgets/schematic_workspace.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'draggable_part.dart';
import 'wire_layer.dart';
import 'alert_banner.dart';
import '../state/schematic_state.dart';
import '../state/security_state.dart';
import '../state/orchestration_state.dart';
import '../state/ai_state.dart';

class SchematicWorkspace extends StatelessWidget {
  const SchematicWorkspace({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        // 🧠 LE CERVEAU : Panneau latéral de discussion avec l'IA
        const SizedBox(width: 350, child: _AIChatPanel()),
        const VerticalDivider(width: 1, thickness: 1, color: Colors.grey),
        // 🦾 LE CORPS : Ton espace de travail interactif existant
        const Expanded(child: _MainBoard()),
      ],
    );
  }
}

/// L'interface de discussion avec les agents IA
class _AIChatPanel extends StatefulWidget {
  const _AIChatPanel();

  @override
  State<_AIChatPanel> createState() => _AIChatPanelState();
}

class _AIChatPanelState extends State<_AIChatPanel> {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  void _sendMessage() {
    final text = _controller.text.trim();
    if (text.isEmpty) return;

    _controller.clear();
    FocusScope.of(context).unfocus();

    context.read<AIState>().generateProject(text);
  }

  void _scrollToBottom() {
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final aiState = context.watch<AIState>();

    WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToBottom());

    final isProcessing =
        aiState.currentPhase != AIPipelinePhase.idle &&
        aiState.currentPhase != AIPipelinePhase.completed &&
        aiState.currentPhase != AIPipelinePhase.error;

    return Container(
      color: const Color.fromARGB(255, 3, 3, 3),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            color: Colors.blue[800],
            width: double.infinity,
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'SEIA Copilot',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  'Llama 3.1 - Méta-Système',
                  style: TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ],
            ),
          ),

          if (isProcessing) const LinearProgressIndicator(),

          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.all(12),
              itemCount: aiState.chatLogs.length,
              itemBuilder: (context, index) {
                final log = aiState.chatLogs[index];
                final isUser = log.startsWith('👤');
                final isError = log.startsWith('❌');

                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: isUser
                        ? const Color.fromARGB(255, 1, 23, 39)
                        : (isError ? Colors.red[50] : Colors.grey[100]),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: isUser
                          ? Colors.blue[200]!
                          : (isError ? Colors.red[200]! : Colors.grey[300]!),
                    ),
                  ),
                  child: Text(
                    log,
                    style: TextStyle(
                      fontSize: 13,
                      color: isUser
                          ? Colors.blue[900]
                          : (isError ? Colors.red[900] : Colors.black87),
                      fontFamily: isUser ? null : 'Courier',
                    ),
                  ),
                );
              },
            ),
          ),

          if (aiState.currentPhase == AIPipelinePhase.completed)
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: ElevatedButton.icon(
                // 🚨 CORRIGÉ : On lie enfin l'IA au Moteur Graphique !
                onPressed: () {
                  if (aiState.generatedContract != null) {
                    context.read<SchematicState>().loadFromContract(
                      aiState.generatedContract!,
                    );
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          '✅ Architecture générée et placée sur la grille !',
                        ),
                        backgroundColor: Colors.green,
                      ),
                    );
                  }
                },
                icon: const Icon(Icons.auto_awesome),
                label: const Text('Générer le Schéma'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  foregroundColor: const Color.fromARGB(255, 32, 32, 32),
                  minimumSize: const Size.fromWidth(double.infinity),
                ),
              ),
            ),

          Padding(
            padding: const EdgeInsets.all(12.0),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    enabled: !isProcessing,
                    decoration: InputDecoration(
                      hintText: 'Ex: Je veux un ESP32 avec un DHT22...',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                    ),
                    onSubmitted: (_) => _sendMessage(),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  onPressed: isProcessing ? null : _sendMessage,
                  icon: const Icon(Icons.send),
                  color: Colors.blue[800],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// 🦾 TON ANCIEN CODE INTACT (Renommé _MainBoard)
class _MainBoard extends StatelessWidget {
  const _MainBoard();

  @override
  Widget build(BuildContext context) {
    final schematicState = Provider.of<SchematicState>(context);
    final securityState = Provider.of<SecurityState>(context);
    final orchestrationState = Provider.of<OrchestrationState>(context);

    return Column(
      children: [
        AlertBanner(alerts: securityState.alerts),
        _ToolBar(
          canCompile: securityState.canCompile(),
          onSubmit: () {
            () async {
              final success = await orchestrationState.submitChanges();
              if (context.mounted) {
                if (!success) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        '❌ Validation impossible : résolvez les alertes critiques.',
                      ),
                      backgroundColor: Colors.red,
                      duration: Duration(seconds: 3),
                    ),
                  );
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('✅ Schéma Validé !'),
                      backgroundColor: Colors.green,
                      duration: Duration(seconds: 2),
                    ),
                  );
                }
              }
            }();
          },
          onRevert: orchestrationState.revertChanges,
          onExport: () {
            final contract = orchestrationState.exportToIoTContract();
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    '✅ Contrat exporté (v${contract.contractVersion}, '
                    '${contract.hardwareNodes.length} nœud(s)).',
                  ),
                  duration: const Duration(seconds: 2),
                ),
              );
            }
          },
        ),
        Expanded(
          child: InteractiveViewer(
            minScale: 0.1,
            maxScale: 5.0,
            constrained: false,
            child: SizedBox(
              width: 3000,
              height: 3000,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: RepaintBoundary(
                      child: CustomPaint(painter: _GridPainter()),
                    ),
                  ),
                  Positioned.fill(
                    child: RepaintBoundary(
                      child: WireLayer(schematicState: schematicState),
                    ),
                  ),
                  ...schematicState.parts.map(
                    (part) => DraggablePart(
                      key: ValueKey(part.id),
                      part: part,
                      schematicState: schematicState,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _ToolBar extends StatelessWidget {
  final bool canCompile;
  final VoidCallback onSubmit;
  final VoidCallback onRevert;
  final VoidCallback onExport;

  const _ToolBar({
    required this.canCompile,
    required this.onSubmit,
    required this.onRevert,
    required this.onExport,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color.fromARGB(255, 24, 23, 23),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.check),
            onPressed: onSubmit,
            color: canCompile ? Colors.green : Colors.grey,
          ),
          IconButton(icon: const Icon(Icons.undo), onPressed: onRevert),
          IconButton(icon: const Icon(Icons.save), onPressed: onExport),
        ],
      ),
    );
  }
}

class _GridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color.fromARGB(255, 14, 13, 13)
      ..strokeWidth = 1.0;
    for (double y = 0; y < size.height; y += 20) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
    for (double x = 0; x < size.width; x += 20) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
