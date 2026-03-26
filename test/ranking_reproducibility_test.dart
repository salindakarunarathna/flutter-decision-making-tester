import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_decision_making_tester/models/benchmark_scenario.dart';
import 'package:flutter_decision_making_tester/services/ahp_weight_service.dart';
import 'package:flutter_decision_making_tester/services/saw_ranking_service.dart';
import 'package:flutter_decision_making_tester/services/seeded_order_generator.dart';
import 'package:flutter_decision_making_tester/services/topsis_ranking_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('SAW ranking is reproducible for same seeded input', () async {
    final generator = SeededOrderGenerator();
    final ahp = AhpWeightService();
    final saw = SawRankingService();

    final orders = generator.generate(
      count: 25,
      seed: 888,
      scenario: BenchmarkScenario.balanced,
      now: DateTime(2026, 3, 25, 12),
    );

    final weights = (await ahp.calculateWeights()).weights;

    final first = await saw.rankOrders(orders: orders, weights: weights);
    final second = await saw.rankOrders(orders: orders, weights: weights);

    expect(
      first.rankings.map((e) => e.orderId).toList(),
      second.rankings.map((e) => e.orderId).toList(),
    );
  });

  test('TOPSIS ranking is reproducible for same seeded input', () async {
    final generator = SeededOrderGenerator();
    final ahp = AhpWeightService();
    final topsis = TopsisRankingService();

    final orders = generator.generate(
      count: 25,
      seed: 888,
      scenario: BenchmarkScenario.balanced,
      now: DateTime(2026, 3, 25, 12),
    );

    final weights = (await ahp.calculateWeights()).weights;

    final first = await topsis.rankOrders(orders: orders, weights: weights);
    final second = await topsis.rankOrders(orders: orders, weights: weights);

    expect(
      first.rankings.map((e) => e.orderId).toList(),
      second.rankings.map((e) => e.orderId).toList(),
    );
  });
}
