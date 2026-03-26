import 'dart:isolate';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../models/benchmark_models.dart';
import '../models/benchmark_scenario.dart';
import '../models/kitchen_order.dart';
import '../services/ahp_weight_service.dart';
import '../services/saw_ranking_service.dart';
import '../services/seeded_order_generator.dart';
import '../services/topsis_ranking_service.dart';
import 'benchmark_statistics.dart';

class BenchmarkRunner {
  BenchmarkRunner({
    SeededOrderGenerator? generator,
    AhpWeightService? ahpWeightService,
    SawRankingService? sawRankingService,
    TopsisRankingService? topsisRankingService,
  })  : _generator = generator ?? SeededOrderGenerator(),
        _ahpWeightService = ahpWeightService ?? AhpWeightService(),
        _sawRankingService = sawRankingService ?? SawRankingService(),
        _topsisRankingService = topsisRankingService ?? TopsisRankingService();

  final SeededOrderGenerator _generator;
  final AhpWeightService _ahpWeightService;
  final SawRankingService _sawRankingService;
  final TopsisRankingService _topsisRankingService;

  Future<BenchmarkRunResult> run({
    required int datasetSize,
    required int seed,
    required int iterations,
    required BenchmarkScenario scenario,
    required RankingAlgorithm algorithm,
    required ExecutionMode mode,
  }) async {
    if (mode == ExecutionMode.backgroundIsolate) {
      return _runBackground(
        datasetSize: datasetSize,
        seed: seed,
        iterations: iterations,
        scenario: scenario,
        algorithm: algorithm,
      );
    }

    return _runMain(
      datasetSize: datasetSize,
      seed: seed,
      iterations: iterations,
      scenario: scenario,
      algorithm: algorithm,
    );
  }

  Future<BenchmarkRunResult> _runMain({
    required int datasetSize,
    required int seed,
    required int iterations,
    required BenchmarkScenario scenario,
    required RankingAlgorithm algorithm,
  }) async {
    final orders =
        _generator.generate(count: datasetSize, seed: seed, scenario: scenario);

    await _execute(orders: orders, algorithm: algorithm);

    final ahpDurations = <Duration>[];
    final sawDurations = <Duration>[];
    final topsisDurations = <Duration>[];
    final totalDurations = <Duration>[];

    final sawTop = <String>[];
    final topsisTop = <String>[];
    AlgorithmComparisonResult comparison = AlgorithmComparisonResult(
      sameTop1: false,
      top5Overlap: 0,
      top10Overlap: 0,
      spearmanCorrelation: 0,
    );

    final batchSw = Stopwatch()..start();
    for (var i = 0; i < iterations; i++) {
      final result = await _execute(orders: orders, algorithm: algorithm);

      ahpDurations.add(result.ahpDuration);
      sawDurations.add(result.sawDuration);
      topsisDurations.add(result.topsisDuration);
      totalDurations.add(result.totalDuration);

      if (result.saw.isNotEmpty) {
        sawTop.add(result.saw.first.orderId);
      }
      if (result.topsis.isNotEmpty) {
        topsisTop.add(result.topsis.first.orderId);
      }
      comparison = result.comparison;
    }
    batchSw.stop();

    final stableSaw = sawTop.toSet().length <= 1;
    final stableTopsis = topsisTop.toSet().length <= 1;

    return BenchmarkRunResult(
      datasetSize: datasetSize,
      iterations: iterations,
      scenarioName: scenario.name,
      seed: seed,
      executionMode: ExecutionMode.mainIsolate,
      algorithm: algorithm,
      ahpStats: BenchmarkStatistics.fromDurations(ahpDurations),
      sawStats: BenchmarkStatistics.fromDurations(sawDurations),
      topsisStats: BenchmarkStatistics.fromDurations(topsisDurations),
      totalStats: BenchmarkStatistics.fromDurations(totalDurations),
      batchDuration: batchSw.elapsed,
      stabilityStable: stableSaw && stableTopsis,
      comparison: comparison,
    );
  }

  Future<BenchmarkRunResult> _runBackground({
    required int datasetSize,
    required int seed,
    required int iterations,
    required BenchmarkScenario scenario,
    required RankingAlgorithm algorithm,
  }) async {
    final token = RootIsolateToken.instance;
    if (token == null) {
      debugPrint(
        '[KDS] Benchmark: background isolate unavailable (no token), falling back to main isolate',
      );
      return _runMain(
        datasetSize: datasetSize,
        seed: seed,
        iterations: iterations,
        scenario: scenario,
        algorithm: algorithm,
      );
    }

    try {
      final response = await Isolate.run<Map<String, dynamic>>(() async {
        BackgroundIsolateBinaryMessenger.ensureInitialized(token);
        WidgetsFlutterBinding.ensureInitialized();
        return _backgroundWorker({
          'datasetSize': datasetSize,
          'seed': seed,
          'iterations': iterations,
          'scenario': scenario.index,
          'algorithm': algorithm.index,
        });
      });

      return BenchmarkRunResult(
        datasetSize: datasetSize,
        iterations: iterations,
        scenarioName: scenario.name,
        seed: seed,
        executionMode: ExecutionMode.backgroundIsolate,
        algorithm: algorithm,
        ahpStats: _statsFromMap(response['ahp'] as Map<String, dynamic>),
        sawStats: _statsFromMap(response['saw'] as Map<String, dynamic>),
        topsisStats: _statsFromMap(response['topsis'] as Map<String, dynamic>),
        totalStats: _statsFromMap(response['total'] as Map<String, dynamic>),
        batchDuration: Duration(
          milliseconds: response['batchDurationMs'] as int? ?? 0,
        ),
        stabilityStable: response['stable'] as bool? ?? false,
        comparison: AlgorithmComparisonResult(
          sameTop1: response['sameTop1'] as bool? ?? false,
          top5Overlap: response['top5Overlap'] as int? ?? 0,
          top10Overlap: response['top10Overlap'] as int? ?? 0,
          spearmanCorrelation:
              (response['spearmanCorrelation'] as num?)?.toDouble() ?? 0,
        ),
      );
    } catch (error) {
      if (!_isBindingInitializationError(error)) {
        rethrow;
      }

      debugPrint(
        '[KDS] Benchmark: background isolate binding error, falling back to main isolate. error=$error',
      );
      return _runMain(
        datasetSize: datasetSize,
        seed: seed,
        iterations: iterations,
        scenario: scenario,
        algorithm: algorithm,
      );
    }
  }

  bool _isBindingInitializationError(Object error) {
    final message = error.toString();
    return message.contains('Binding has not yet been initialized') ||
        message.contains('WidgetsBinding');
  }

  DurationStats _statsFromMap(Map<String, dynamic> map) {
    return DurationStats(
      averageMs: (map['averageMs'] as num?)?.toDouble() ?? 0,
      minMs: (map['minMs'] as num?)?.toDouble() ?? 0,
      maxMs: (map['maxMs'] as num?)?.toDouble() ?? 0,
      p50Ms: (map['p50Ms'] as num?)?.toDouble() ?? 0,
      p95Ms: (map['p95Ms'] as num?)?.toDouble() ?? 0,
    );
  }

  Future<_ExecutionResult> _execute({
    required List<KitchenOrder> orders,
    required RankingAlgorithm algorithm,
  }) async {
    final totalSw = Stopwatch()..start();
    final ahp = await _ahpWeightService.calculateWeights();

    Duration sawDuration = Duration.zero;
    Duration topsisDuration = Duration.zero;
    List<RankingRow> sawRanking = [];
    List<RankingRow> topsisRanking = [];

    if (algorithm == RankingAlgorithm.saw ||
        algorithm == RankingAlgorithm.both) {
      final saw = await _sawRankingService.rankOrders(
        orders: orders,
        weights: ahp.weights,
      );
      sawDuration = saw.duration;
      sawRanking = saw.rankings;
    }

    if (algorithm == RankingAlgorithm.topsis ||
        algorithm == RankingAlgorithm.both) {
      final topsis = await _topsisRankingService.rankOrders(
        orders: orders,
        weights: ahp.weights,
      );
      topsisDuration = topsis.duration;
      topsisRanking = topsis.rankings;
    }

    totalSw.stop();

    final comparison = (sawRanking.isNotEmpty && topsisRanking.isNotEmpty)
        ? BenchmarkStatistics.compareRankings(
            saw: sawRanking, topsis: topsisRanking)
        : AlgorithmComparisonResult(
            sameTop1: false,
            top5Overlap: 0,
            top10Overlap: 0,
            spearmanCorrelation: 0,
          );

    return _ExecutionResult(
      ahpDuration: ahp.duration,
      sawDuration: sawDuration,
      topsisDuration: topsisDuration,
      totalDuration: totalSw.elapsed,
      saw: sawRanking,
      topsis: topsisRanking,
      comparison: comparison,
    );
  }
}

class _ExecutionResult {
  _ExecutionResult({
    required this.ahpDuration,
    required this.sawDuration,
    required this.topsisDuration,
    required this.totalDuration,
    required this.saw,
    required this.topsis,
    required this.comparison,
  });

  final Duration ahpDuration;
  final Duration sawDuration;
  final Duration topsisDuration;
  final Duration totalDuration;
  final List<RankingRow> saw;
  final List<RankingRow> topsis;
  final AlgorithmComparisonResult comparison;
}

Future<Map<String, dynamic>> _backgroundWorker(
    Map<String, dynamic> payload) async {
  final datasetSize = payload['datasetSize'] as int;
  final seed = payload['seed'] as int;
  final iterations = payload['iterations'] as int;
  final scenario = BenchmarkScenario.values[payload['scenario'] as int];
  final algorithm = RankingAlgorithm.values[payload['algorithm'] as int];

  final generator = SeededOrderGenerator();
  final ahpService = AhpWeightService();
  final sawService = SawRankingService();
  final topsisService = TopsisRankingService();

  final orders =
      generator.generate(count: datasetSize, seed: seed, scenario: scenario);

  Future<Map<String, dynamic>> executeOnce() async {
    final total = Stopwatch()..start();
    final ahp = await ahpService.calculateWeights();

    Duration sawDuration = Duration.zero;
    Duration topsisDuration = Duration.zero;
    List<RankingRow> sawRanking = [];
    List<RankingRow> topsisRanking = [];

    if (algorithm == RankingAlgorithm.saw ||
        algorithm == RankingAlgorithm.both) {
      final saw =
          await sawService.rankOrders(orders: orders, weights: ahp.weights);
      sawDuration = saw.duration;
      sawRanking = saw.rankings;
    }

    if (algorithm == RankingAlgorithm.topsis ||
        algorithm == RankingAlgorithm.both) {
      final topsis = await topsisService.rankOrders(
        orders: orders,
        weights: ahp.weights,
      );
      topsisDuration = topsis.duration;
      topsisRanking = topsis.rankings;
    }

    total.stop();

    return {
      'ahp': ahp.duration,
      'saw': sawDuration,
      'topsis': topsisDuration,
      'total': total.elapsed,
      'sawTop': sawRanking.isNotEmpty ? sawRanking.first.orderId : null,
      'topsisTop':
          topsisRanking.isNotEmpty ? topsisRanking.first.orderId : null,
      'comparison': (sawRanking.isNotEmpty && topsisRanking.isNotEmpty)
          ? BenchmarkStatistics.compareRankings(
              saw: sawRanking,
              topsis: topsisRanking,
            )
          : null,
    };
  }

  await executeOnce();

  final ahpDurations = <Duration>[];
  final sawDurations = <Duration>[];
  final topsisDurations = <Duration>[];
  final totalDurations = <Duration>[];

  final sawTop = <String>[];
  final topsisTop = <String>[];
  AlgorithmComparisonResult? comparison;

  final batch = Stopwatch()..start();
  for (var i = 0; i < iterations; i++) {
    final r = await executeOnce();
    ahpDurations.add(r['ahp'] as Duration);
    sawDurations.add(r['saw'] as Duration);
    topsisDurations.add(r['topsis'] as Duration);
    totalDurations.add(r['total'] as Duration);

    if (r['sawTop'] is String) {
      sawTop.add(r['sawTop'] as String);
    }
    if (r['topsisTop'] is String) {
      topsisTop.add(r['topsisTop'] as String);
    }
    comparison = r['comparison'] as AlgorithmComparisonResult?;
  }
  batch.stop();

  final ahpStats = BenchmarkStatistics.fromDurations(ahpDurations);
  final sawStats = BenchmarkStatistics.fromDurations(sawDurations);
  final topsisStats = BenchmarkStatistics.fromDurations(topsisDurations);
  final totalStats = BenchmarkStatistics.fromDurations(totalDurations);

  return {
    'ahp': ahpStats.toJson(),
    'saw': sawStats.toJson(),
    'topsis': topsisStats.toJson(),
    'total': totalStats.toJson(),
    'batchDurationMs': batch.elapsedMilliseconds,
    'stable': sawTop.toSet().length <= 1 && topsisTop.toSet().length <= 1,
    'sameTop1': comparison?.sameTop1 ?? false,
    'top5Overlap': comparison?.top5Overlap ?? 0,
    'top10Overlap': comparison?.top10Overlap ?? 0,
    'spearmanCorrelation': comparison?.spearmanCorrelation ?? 0,
  };
}
