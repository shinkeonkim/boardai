class McTsBudget {
  const McTsBudget({
    required this.maxIterations,
    required this.deadline,
    this.cPuct = 1.4,
    this.rolloutRandomness = 0.1,
  });

  final int maxIterations;
  final Duration deadline;
  final double cPuct;
  final double rolloutRandomness;
}
