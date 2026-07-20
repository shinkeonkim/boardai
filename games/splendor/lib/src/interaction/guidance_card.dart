import 'package:flutter/material.dart';

import '../contract/splendor_move.dart';

class SplendorGuidanceCard extends StatelessWidget {
  const SplendorGuidanceCard(
      {required this.move, required this.onDone, super.key});

  final SplendorMove move;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.all(8),
      color: Theme.of(context).colorScheme.secondaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              'AI turn: ${move.kind.name}',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text(move.toJson().toString()),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton(
                onPressed: onDone,
                child: const Text('Done'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
