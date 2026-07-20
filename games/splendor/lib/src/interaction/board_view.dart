import 'package:flutter/material.dart';

import '../contract/splendor_state.dart';

class SplendorBoardView extends StatelessWidget {
  const SplendorBoardView({required this.state, super.key});

  final SplendorState state;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.all(8),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text('Splendor', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            Text('Round: ${state.round}'),
            Text('Active seat: ${state.activeSeat}'),
            Text('Seats: ${state.seats.join(", ")}'),
          ],
        ),
      ),
    );
  }
}
