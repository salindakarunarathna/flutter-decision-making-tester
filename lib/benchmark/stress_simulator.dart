import 'dart:async';
import 'dart:math';

import '../models/benchmark_models.dart';
import '../models/kitchen_order.dart';
import '../services/decision_engine.dart';

class StressTickResult {
  StressTickResult({
    required this.orders,
    required this.decision,
    required this.timestamp,
  });

  final List<KitchenOrder> orders;
  final DecisionRunResult decision;
  final DateTime timestamp;
}

class StressSimulator {
  StressSimulator({DecisionEngine? decisionEngine, int? randomSeed})
      : _decisionEngine = decisionEngine ?? DecisionEngine(),
        _random = Random(randomSeed ?? 42);

  final DecisionEngine _decisionEngine;
  final Random _random;

  Timer? _timer;
  List<KitchenOrder> _orders = [];

  void start({
    required List<KitchenOrder> initialOrders,
    required Duration interval,
    required Future<void> Function(StressTickResult) onTick,
  }) {
    stop();
    _orders = List.of(initialOrders);

    _timer = Timer.periodic(interval, (_) async {
      _orders = _mutate(_orders);
      final decision = await _decisionEngine.run(orders: _orders);
      await onTick(
        StressTickResult(
          orders: _orders,
          decision: decision,
          timestamp: DateTime.now(),
        ),
      );
    });
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
  }

  bool get isRunning => _timer?.isActive ?? false;

  List<KitchenOrder> _mutate(List<KitchenOrder> current) {
    final updated = List<KitchenOrder>.of(current);

    for (var i = 0; i < 3 && updated.isNotEmpty; i++) {
      final index = _random.nextInt(updated.length);
      final order = updated[index];
      final type = _random.nextInt(4);

      switch (type) {
        case 0:
          final etaDelta = _random.nextInt(5) - 2;
          final nextEta = (order.driverEtaMinutes + etaDelta).clamp(2, 25);
          updated[index] = order.copyWith(
            driverEtaMinutes: nextEta,
            deadlineSlackMinutes: _recomputeSlack(order, driverEta: nextEta),
          );
          break;
        case 1:
          final prepDelta = _random.nextInt(5) - 2;
          final nextPrep = (order.prepTimeMinutes + prepDelta).clamp(3, 30);
          updated[index] = order.copyWith(
            prepTimeMinutes: nextPrep,
            deadlineSlackMinutes: _recomputeSlack(order, prepTime: nextPrep),
          );
          break;
        case 2:
          if (updated.length > 5) {
            updated.removeAt(index);
          }
          break;
        case 3:
          updated.add(_newOrder(updated.length + 1));
          break;
      }
    }

    return updated;
  }

  int _recomputeSlack(
    KitchenOrder order, {
    int? prepTime,
    int? driverEta,
  }) {
    return order.promisedDeliveryInMinutes -
        order.orderAgeMinutes -
        (prepTime ?? order.prepTimeMinutes) -
        (driverEta ?? order.driverEtaMinutes);
  }

  KitchenOrder _newOrder(int index) {
    final age = _random.nextInt(10);
    final prep = _random.nextInt(15) + 5;
    final eta = _random.nextInt(16) + 2;
    final promised = _random.nextInt(40) + 20;

    return KitchenOrder(
      id: 'NEW-$index-${DateTime.now().millisecondsSinceEpoch}',
      createdAt: DateTime.now().subtract(Duration(minutes: age)),
      driverEtaMinutes: eta,
      prepTimeMinutes: prep,
      promisedDeliveryInMinutes: promised,
      orderAgeMinutes: age,
      itemComplexityScore: _random.nextInt(10) + 1,
      stationLoadFitScore: _random.nextInt(10) + 1,
      batchingScore: _random.nextInt(11),
      priorityFlagScore: _random.nextDouble() > 0.85 ? 10 : 0,
      deadlineSlackMinutes: promised - age - prep - eta,
    );
  }
}
