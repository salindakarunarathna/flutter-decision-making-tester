enum BenchmarkScenario {
  balanced(
    name: 'Balanced normal load',
    description: 'Baseline order mix with no heavy skew.',
    seedOffset: 0,
  ),
  rushHour(
    name: 'Rush hour urgent load',
    description: 'Many orders have short slack and high urgency.',
    seedOffset: 1000,
  ),
  driverHeavy(
    name: 'Driver-heavy ETA skew',
    description: 'Driver ETA dominates urgency behavior.',
    seedOffset: 2000,
  ),
  kitchenBottleneck(
    name: 'Kitchen bottleneck',
    description: 'High complexity orders and low station fit.',
    seedOffset: 3000,
  );

  const BenchmarkScenario({
    required this.name,
    required this.description,
    required this.seedOffset,
  });

  final String name;
  final String description;
  final int seedOffset;
}
