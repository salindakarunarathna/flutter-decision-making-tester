import 'dart:math';

import '../models/benchmark_scenario.dart';
import '../models/kitchen_order.dart';

class SeededOrderGenerator {
  List<KitchenOrder> generate({
    required int count,
    required int seed,
    required BenchmarkScenario scenario,
    DateTime? now,
  }) {
    final random = Random(seed + scenario.seedOffset);
    final currentTime = now ?? DateTime.now();

    return List.generate(count, (index) {
      final orderId = 'ORD-${index + 1}';
      final age = _orderAge(random, scenario);
      final createdAt = currentTime.subtract(Duration(minutes: age));

      final driverEta = _driverEta(random, scenario);
      final prep = _prepTime(random, scenario);
      final promised = _promisedDelivery(random, scenario);
      final complexity = _complexity(random, scenario);
      final stationFit = _stationFit(random, scenario);
      final batching = random.nextInt(11);
      final priority = _priorityFlag(random, scenario);

      final slack = promised - age - prep - driverEta;

      return KitchenOrder(
        id: orderId,
        createdAt: createdAt,
        driverEtaMinutes: driverEta,
        prepTimeMinutes: prep,
        promisedDeliveryInMinutes: promised,
        orderAgeMinutes: age,
        itemComplexityScore: complexity,
        stationLoadFitScore: stationFit,
        batchingScore: batching,
        priorityFlagScore: priority,
        deadlineSlackMinutes: slack,
      );
    });
  }

  int _driverEta(Random random, BenchmarkScenario scenario) {
    switch (scenario) {
      case BenchmarkScenario.driverHeavy:
        return random.nextInt(24) + 2;
      case BenchmarkScenario.rushHour:
        return random.nextInt(16) + 2;
      default:
        return random.nextInt(24) + 2;
    }
  }

  int _prepTime(Random random, BenchmarkScenario scenario) {
    switch (scenario) {
      case BenchmarkScenario.kitchenBottleneck:
        return random.nextInt(20) + 10;
      default:
        return random.nextInt(28) + 3;
    }
  }

  int _promisedDelivery(Random random, BenchmarkScenario scenario) {
    switch (scenario) {
      case BenchmarkScenario.rushHour:
        return random.nextInt(20) + 15;
      default:
        return random.nextInt(46) + 15;
    }
  }

  int _orderAge(Random random, BenchmarkScenario scenario) {
    switch (scenario) {
      case BenchmarkScenario.rushHour:
        return random.nextInt(26);
      default:
        return random.nextInt(26);
    }
  }

  int _complexity(Random random, BenchmarkScenario scenario) {
    switch (scenario) {
      case BenchmarkScenario.kitchenBottleneck:
        return random.nextInt(5) + 6;
      default:
        return random.nextInt(10) + 1;
    }
  }

  int _stationFit(Random random, BenchmarkScenario scenario) {
    switch (scenario) {
      case BenchmarkScenario.kitchenBottleneck:
        return random.nextInt(5) + 1;
      default:
        return random.nextInt(10) + 1;
    }
  }

  int _priorityFlag(Random random, BenchmarkScenario scenario) {
    final roll = random.nextDouble();
    if (scenario == BenchmarkScenario.rushHour && roll > 0.85) {
      return 10;
    }
    if (roll > 0.95) {
      return 10;
    }
    if (roll > 0.8) {
      return 5;
    }
    return 0;
  }
}
