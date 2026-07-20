import 'package:boardai_contracts/boardai_contracts.dart';
import 'package:flutter/material.dart';
import 'package:splendor/splendor.dart';

class InteractionOnlyScreen extends StatelessWidget {
  const InteractionOnlyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    const rules = SplendorRules();
    final state = rules.initial(const SessionConfig(
      gameId: 'splendor',
      gameVersion: '0.1.0',
      seats: [
        SeatAssignment(seat: 'N', kind: playerHuman),
        SeatAssignment(
            seat: 'E',
            kind: playerAi,
            personality: 'balanced',
            difficulty: 'medium'),
      ],
    ));

    return Scaffold(
      appBar: AppBar(title: const Text('Interaction-Only')),
      body: ListView(
        children: <Widget>[
          SplendorBoardView(state: state),
          SplendorGuidanceCard(
            move: const SplendorMove.take2(TokenColor.white),
            onDone: () {},
          ),
        ],
      ),
    );
  }
}
