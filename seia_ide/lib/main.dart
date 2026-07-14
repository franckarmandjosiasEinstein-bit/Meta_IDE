//seia_ide/lib/main.dart
//===== lib/main.dart =====
// FIXES: B-01 — Clé API retirée du code source (utiliser --dart-define)
// flutter run --dart-define=GROQ_API_KEY=gsk_VOTRE_CLE

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'state/schematic_state.dart';
import 'state/committed_state.dart';
import 'state/security_state.dart';
import 'state/orchestration_state.dart';
import 'widgets/schematic_workspace.dart';
import 'data/hardware_catalog.dart';
import 'ai/llm_client.dart';
import 'state/ai_state.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await HardwareCatalog().initialize();
  runApp(const SEIAApp());
}

class SEIAApp extends StatelessWidget {
  const SEIAApp({super.key});

  @override
  Widget build(BuildContext context) {
    // B-01 FIX: Clé chargée via dart-define, jamais dans le code source.
    // Lancer avec : flutter run --dart-define=GROQ_API_KEY=gsk_...
    const apiKey = String.fromEnvironment(
      'GROQ_API_KEY',
      defaultValue: '',
    );

    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => SchematicState()),
        ChangeNotifierProvider(create: (_) => CommittedState()),
        ChangeNotifierProvider(create: (_) => SecurityState()),
        ChangeNotifierProvider(
          create: (_) => AIState(llmClient: LLMClient(apiKey: apiKey)),
        ),
        ChangeNotifierProvider<OrchestrationState>(
          create: (context) => OrchestrationState(
            schematicState: context.read<SchematicState>(),
            committedState: context.read<CommittedState>(),
            securityState: context.read<SecurityState>(),
          ),
        ),
      ],
      child: MaterialApp(
        title: 'SEIA IDE - Industrial Grade',
        theme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(
            seedColor: Colors.blue,
            brightness: Brightness.light,
          ),
        ),
        debugShowCheckedModeBanner: false,
        home: const HomePage(),
      ),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadDemoProject());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('SEIA IDE - Industrial Grade'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadDemoProject,
            tooltip: 'Charger le projet de démonstration',
          ),
          IconButton(
            icon: const Icon(Icons.help),
            onPressed: () {},
            tooltip: 'Aide',
          ),
        ],
      ),
      body: const SchematicWorkspace(),
    );
  }

  void _loadDemoProject() {
    context.read<SchematicState>().loadWokwiProject(_getDemoWokwiJson());
  }

  Map<String, dynamic> _getDemoWokwiJson() {
    return {
      "version": 1,
      "author": "Uri Shaked",
      "editor": "wokwi",
      "parts": [
        {"type": "wokwi-arduino-uno", "id": "uno", "top": 185, "left": 71, "attrs": {}},
        {"type": "wokwi-buzzer", "id": "buzzer", "top": 220, "left": 380, "rotate": 90, "attrs": {"volume": "0.2"}},
        {"type": "wokwi-pushbutton", "id": "btn1", "top": 70, "left": 0, "rotate": 90, "attrs": {"color": "red", "key": "1"}},
        {"type": "wokwi-pushbutton", "id": "btn2", "top": 70, "left": 50, "rotate": 90, "attrs": {"color": "orange", "key": "2"}},
        {"type": "wokwi-pushbutton", "id": "btn3", "top": 70, "left": 100, "rotate": 90, "attrs": {"color": "yellow", "key": "3"}},
        {"type": "wokwi-pushbutton", "id": "btn4", "top": 70, "left": 150, "rotate": 90, "attrs": {"color": "green", "key": "4"}},
        {"type": "wokwi-pushbutton", "id": "btn5", "top": 70, "left": 200, "rotate": 90, "attrs": {"color": "cyan", "key": "5"}},
        {"type": "wokwi-pushbutton", "id": "btn6", "top": 70, "left": 250, "rotate": 90, "attrs": {"color": "blue", "key": "6"}},
        {"type": "wokwi-pushbutton", "id": "btn7", "top": 70, "left": 300, "rotate": 90, "attrs": {"color": "purple", "key": "7"}},
        {"type": "wokwi-pushbutton", "id": "btn8", "top": 70, "left": 350, "rotate": 90, "attrs": {"color": "red", "key": "8"}},
      ],
      "connections": [
        ["uno:GND.1", "buzzer:1", "black", ["v-16", "*", "h-18"]],
        ["uno:8", "buzzer:2", "gold", ["v-24", "*", "h-10"]],
        ["uno:12", "btn1:1.r", "red", ["v-24", "h0"]],
        ["uno:GND.1", "btn1:2.r", "black", ["v-16", "h0"]],
        ["uno:11", "btn2:1.r", "orange", ["v-32", "h0"]],
        ["uno:GND.1", "btn2:2.r", "black", ["v-16", "h0"]],
        ["uno:10", "btn3:1.r", "yellow", ["v-38", "h0"]],
        ["uno:GND.1", "btn3:2.r", "black", ["v-16", "h0"]],
        ["uno:9", "btn4:1.r", "green", ["v-46", "h20"]],
        ["uno:GND.1", "btn4:2.r", "black", ["v-16", "h0"]],
        ["uno:7", "btn5:1.r", "cyan", ["v-56", "h0"]],
        ["uno:GND.1", "btn5:2.r", "black", ["v-16", "h0"]],
        ["uno:6", "btn6:1.r", "blue", ["v-48", "h0"]],
        ["uno:GND.1", "btn6:2.r", "black", ["v-16", "h0"]],
        ["uno:5", "btn7:1.r", "purple", ["v-40", "h0"]],
        ["uno:GND.1", "btn7:2.r", "black", ["v-16", "h0"]],
        ["uno:4", "btn8:1.r", "red", ["v-32", "h0"]],
        ["uno:GND.1", "btn8:2.r", "black", ["v-16", "h0"]],
      ],
    };
  }
}
