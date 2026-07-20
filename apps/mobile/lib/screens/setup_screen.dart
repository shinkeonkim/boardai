import 'package:boardai_contracts/boardai_contracts.dart';
import 'package:flutter/material.dart';
import 'package:splendor/splendor.dart';

class SetupScreen extends StatefulWidget {
  const SetupScreen({required this.plugin, super.key});

  final SplendorPlugin plugin;

  @override
  State<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends State<SetupScreen> {
  int _seatCount = 3;
  final Map<int, _SeatConfig> _seats = <int, _SeatConfig>{};

  @override
  void initState() {
    super.initState();
    _rebuildSeats();
  }

  void _rebuildSeats() {
    _seats
      ..clear()
      ..addAll(<int, _SeatConfig>{
        for (var i = 0; i < _seatCount; i++)
          i: _SeatConfig(
            label: _seatLabel(i),
            kind: i == 0 ? playerHuman : playerAi,
            personality: 'balanced',
            difficulty: 'easy',
          ),
      });
  }

  String _seatLabel(int i) => switch (i) {
        0 => 'N (당신)',
        1 => 'E',
        2 => 'S',
        _ => 'W',
      };

  SessionConfig _buildConfig() => SessionConfig(
        gameId: widget.plugin.manifest.id,
        gameVersion: widget.plugin.manifest.version,
        seed: DateTime.now().millisecondsSinceEpoch % (1 << 30),
        seats: <SeatAssignment>[
          for (var i = 0; i < _seatCount; i++)
            SeatAssignment(
              seat: _seatLetter(i),
              kind: _seats[i]!.kind,
              personality:
                  _seats[i]!.kind == playerAi ? _seats[i]!.personality : null,
              difficulty:
                  _seats[i]!.kind == playerAi ? _seats[i]!.difficulty : null,
              displayName: _seats[i]!.label,
            ),
        ],
      );

  String _seatLetter(int i) => const <String>['N', 'E', 'S', 'W'][i];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
          title: Text('${widget.plugin.manifest.localizedName('ko')} 새 세션')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: <Widget>[
          Text(
              '인원 (${widget.plugin.manifest.minPlayers}~${widget.plugin.manifest.maxPlayers})',
              style: Theme.of(context).textTheme.titleMedium),
          Slider(
            value: _seatCount.toDouble(),
            min: widget.plugin.manifest.minPlayers.toDouble(),
            max: widget.plugin.manifest.maxPlayers.toDouble(),
            divisions: widget.plugin.manifest.maxPlayers -
                widget.plugin.manifest.minPlayers,
            label: '$_seatCount',
            onChanged: (v) => setState(() {
              _seatCount = v.round();
              _rebuildSeats();
            }),
          ),
          const Divider(),
          for (var i = 0; i < _seatCount; i++)
            _SeatRow(
              config: _seats[i]!,
              onChanged: (c) => setState(() => _seats[i] = c),
            ),
          const SizedBox(height: 24),
          FilledButton.icon(
            icon: const Icon(Icons.play_arrow),
            label: const Text('세션 시작'),
            onPressed: () => Navigator.of(context).pop(_buildConfig()),
          ),
        ],
      ),
    );
  }
}

class _SeatConfig {
  const _SeatConfig({
    required this.label,
    required this.kind,
    required this.personality,
    required this.difficulty,
  });

  final String label;
  final String kind;
  final String personality;
  final String difficulty;

  _SeatConfig copyWith(
          {String? kind, String? personality, String? difficulty}) =>
      _SeatConfig(
        label: label,
        kind: kind ?? this.kind,
        personality: personality ?? this.personality,
        difficulty: difficulty ?? this.difficulty,
      );
}

class _SeatRow extends StatelessWidget {
  const _SeatRow({required this.config, required this.onChanged});

  final _SeatConfig config;
  final ValueChanged<_SeatConfig> onChanged;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(config.label, style: Theme.of(context).textTheme.titleSmall),
            SegmentedButton<String>(
              segments: const <ButtonSegment<String>>[
                ButtonSegment(
                    value: playerHuman,
                    label: Text('사람'),
                    icon: Icon(Icons.person)),
                ButtonSegment(
                    value: playerAi,
                    label: Text('AI'),
                    icon: Icon(Icons.smart_toy)),
              ],
              selected: <String>{config.kind},
              onSelectionChanged: (s) =>
                  onChanged(config.copyWith(kind: s.first)),
            ),
            if (config.kind == playerAi) ...<Widget>[
              const SizedBox(height: 8),
              _DropdownRow(
                label: '성격',
                value: config.personality,
                options: const <String>['aggressive', 'balanced', 'economic'],
                onChanged: (v) => onChanged(config.copyWith(personality: v)),
              ),
              _DropdownRow(
                label: '난이도',
                value: config.difficulty,
                options: const <String>['easy', 'medium', 'hard'],
                onChanged: (v) => onChanged(config.copyWith(difficulty: v)),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _DropdownRow extends StatelessWidget {
  const _DropdownRow({
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
  });

  final String label;
  final String value;
  final List<String> options;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        SizedBox(width: 60, child: Text(label)),
        Expanded(
          child: DropdownButton<String>(
            isExpanded: true,
            value: value,
            items: <DropdownMenuItem<String>>[
              for (final opt in options)
                DropdownMenuItem<String>(value: opt, child: Text(opt)),
            ],
            onChanged: (v) {
              if (v != null) onChanged(v);
            },
          ),
        ),
      ],
    );
  }
}
