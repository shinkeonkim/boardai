import 'package:flutter/material.dart';

import 'modes/decision_only_screen.dart';
import 'modes/interaction_only_screen.dart';
import 'modes/perception_only_screen.dart';

const _mode = String.fromEnvironment('MODE');

void main() {
  runApp(const SplendorDemoApp());
}

class SplendorDemoApp extends StatelessWidget {
  const SplendorDemoApp({super.key});

  @override
  Widget build(BuildContext context) {
    final Widget home;
    switch (_mode) {
      case 'perception':
        home = const PerceptionOnlyScreen();
      case 'decision':
        home = const DecisionOnlyScreen();
      case 'interaction':
        home = const InteractionOnlyScreen();
      default:
        home = const _ModePicker();
    }

    return MaterialApp(
      title: 'Splendor Demo Harness',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
        useMaterial3: true,
      ),
      home: home,
    );
  }
}

class _ModePicker extends StatelessWidget {
  const _ModePicker();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Splendor Demo Harness')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: <Widget>[
          Card(
            child: ListTile(
              leading: const Icon(Icons.camera_alt),
              title: const Text('Perception-Only'),
              subtitle: const Text('Camera preview + recognizer overlay'),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                    builder: (_) => const PerceptionOnlyScreen()),
              ),
            ),
          ),
          Card(
            child: ListTile(
              leading: const Icon(Icons.psychology),
              title: const Text('Decision-Only'),
              subtitle: const Text('AI response to scripted state scenarios'),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                    builder: (_) => const DecisionOnlyScreen()),
              ),
            ),
          ),
          Card(
            child: ListTile(
              leading: const Icon(Icons.widgets),
              title: const Text('Interaction-Only'),
              subtitle: const Text('Storybook view for widgets'),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                    builder: (_) => const InteractionOnlyScreen()),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
