import 'kitchen_order.dart';

enum RankingAlgorithm { saw, topsis, both }

enum ExecutionMode { mainIsolate, backgroundIsolate }

class RankingRow {
  RankingRow({required this.orderId, required this.rank, required this.score});

  final String orderId;
  final int rank;
  final double score;

  Map<String, dynamic> toJson() {
    return {'orderId': orderId, 'rank': rank, 'score': score};
  }
}

class DurationStats {
  DurationStats({
    required this.averageMs,
    required this.minMs,
    required this.maxMs,
    required this.p50Ms,
    required this.p95Ms,
  });

  final double averageMs;
  final double minMs;
  final double maxMs;
  final double p50Ms;
  final double p95Ms;

  Map<String, dynamic> toJson() {
    return {
      'averageMs': averageMs,
      'minMs': minMs,
      'maxMs': maxMs,
      'p50Ms': p50Ms,
      'p95Ms': p95Ms,
    };
  }
}

class AlgorithmComparisonResult {
  AlgorithmComparisonResult({
    required this.sameTop1,
    required this.top5Overlap,
    required this.top10Overlap,
    required this.spearmanCorrelation,
  });

  final bool sameTop1;
  final int top5Overlap;
  final int top10Overlap;
  final double spearmanCorrelation;

  Map<String, dynamic> toJson() {
    return {
      'sameTop1': sameTop1,
      'top5Overlap': top5Overlap,
      'top10Overlap': top10Overlap,
      'spearmanCorrelation': spearmanCorrelation,
    };
  }
}

class DecisionRunResult {
  DecisionRunResult({
    required this.orders,
    required this.criteriaWeights,
    required this.criteriaConsistencyRatio,
    required this.sawTop,
    required this.topsisTop,
    required this.ahpDuration,
    required this.sawDuration,
    required this.topsisDuration,
    required this.totalDuration,
    required this.comparison,
    this.notes = const [],
  });

  final List<KitchenOrder> orders;
  final Map<String, double> criteriaWeights;
  final double? criteriaConsistencyRatio;
  final List<RankingRow> sawTop;
  final List<RankingRow> topsisTop;
  final Duration ahpDuration;
  final Duration sawDuration;
  final Duration topsisDuration;
  final Duration totalDuration;
  final AlgorithmComparisonResult comparison;
  final List<String> notes;
}

class BenchmarkRunResult {
  BenchmarkRunResult({
    required this.datasetSize,
    required this.iterations,
    required this.scenarioName,
    required this.seed,
    required this.executionMode,
    required this.algorithm,
    required this.ahpStats,
    required this.sawStats,
    required this.topsisStats,
    required this.totalStats,
    required this.batchDuration,
    required this.stabilityStable,
    required this.comparison,
  });

  final int datasetSize;
  final int iterations;
  final String scenarioName;
  final int seed;
  final ExecutionMode executionMode;
  final RankingAlgorithm algorithm;
  final DurationStats ahpStats;
  final DurationStats sawStats;
  final DurationStats topsisStats;
  final DurationStats totalStats;
  final Duration batchDuration;
  final bool stabilityStable;
  final AlgorithmComparisonResult comparison;

  Map<String, dynamic> toJson() {
    return {
      'datasetSize': datasetSize,
      'iterations': iterations,
      'scenarioName': scenarioName,
      'seed': seed,
      'executionMode': executionMode.name,
      'algorithm': algorithm.name,
      'ahpStats': ahpStats.toJson(),
      'sawStats': sawStats.toJson(),
      'topsisStats': topsisStats.toJson(),
      'totalStats': totalStats.toJson(),
      'batchDurationMs': batchDuration.inMilliseconds,
      'stabilityStable': stabilityStable,
      'comparison': comparison.toJson(),
    };
  }
}
