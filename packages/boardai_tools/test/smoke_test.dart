import 'package:boardai_tools/boardai_tools.dart';
import 'package:test/test.dart';

void main() {
  test('buildRunner exposes boardai command', () {
    final runner = buildRunner();

    expect(runner.executableName, 'boardai');
  });
}
