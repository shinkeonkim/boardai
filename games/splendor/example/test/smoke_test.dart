import 'package:flutter_test/flutter_test.dart';
import 'package:splendor_demo/main.dart';

void main() {
  testWidgets('Mode picker renders three options', (tester) async {
    await tester.pumpWidget(const SplendorDemoApp());
    await tester.pump();

    expect(find.text('Perception-Only'), findsOneWidget);
    expect(find.text('Decision-Only'), findsOneWidget);
    expect(find.text('Interaction-Only'), findsOneWidget);
  });
}
