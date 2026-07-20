import 'package:args/command_runner.dart';

CommandRunner<int> buildRunner() {
  return CommandRunner<int>(
    'boardai',
    'BoardAI developer tools (simulators, replay, benches).',
  );
}
