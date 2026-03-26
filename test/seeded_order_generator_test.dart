import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_decision_making_tester/models/benchmark_scenario.dart';
import 'package:flutter_decision_making_tester/services/seeded_order_generator.dart';

void main() {
  test('seeded generator is deterministic for same seed and scenario', () {
    final generator = SeededOrderGenerator();

    final first = generator.generate(
      count: 10,
      seed: 123,
      scenario: BenchmarkScenario.balanced,
      now: DateTime(2026, 3, 25, 12),
    );
    final second = generator.generate(
      count: 10,
      seed: 123,
      scenario: BenchmarkScenario.balanced,
      now: DateTime(2026, 3, 25, 12),
    );

    expect(first.map((o) => o.toJson()).toList(),
        second.map((o) => o.toJson()).toList());
  });
}
