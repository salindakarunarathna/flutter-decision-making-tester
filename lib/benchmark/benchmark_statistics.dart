import 'dart:math';

import '../models/benchmark_models.dart';

class BenchmarkStatistics {
  static DurationStats fromDurations(List<Duration> values) {
    if (values.isEmpty) {
      return DurationStats(
        averageMs: 0,
        minMs: 0,
        maxMs: 0,
        p50Ms: 0,
        p95Ms: 0,
      );
    }

    final msValues = values.map((d) => d.inMicroseconds / 1000.0).toList()
      ..sort();
    final average = msValues.reduce((a, b) => a + b) / msValues.length;

    return DurationStats(
      averageMs: average,
      minMs: msValues.first,
      maxMs: msValues.last,
      p50Ms: _percentile(msValues, 0.5),
      p95Ms: _percentile(msValues, 0.95),
    );
  }

  static double _percentile(List<double> sorted, double p) {
    if (sorted.isEmpty) {
      return 0;
    }
    if (sorted.length == 1) {
      return sorted.first;
    }

    final index = p * (sorted.length - 1);
    final lower = index.floor();
    final upper = index.ceil();

    if (lower == upper) {
      return sorted[lower];
    }

    final t = index - lower;
    return sorted[lower] * (1 - t) + sorted[upper] * t;
  }

  static AlgorithmComparisonResult compareRankings({
    required List<RankingRow> saw,
    required List<RankingRow> topsis,
  }) {
    final sawTop5 = saw.take(5).map((e) => e.orderId).toSet();
    final sawTop10 = saw.take(10).map((e) => e.orderId).toSet();
    final topsisTop5 = topsis.take(5).map((e) => e.orderId).toSet();
    final topsisTop10 = topsis.take(10).map((e) => e.orderId).toSet();

    final overlap5 = sawTop5.intersection(topsisTop5).length;
    final overlap10 = sawTop10.intersection(topsisTop10).length;

    return AlgorithmComparisonResult(
      sameTop1: saw.isNotEmpty &&
          topsis.isNotEmpty &&
          saw.first.orderId == topsis.first.orderId,
      top5Overlap: overlap5,
      top10Overlap: overlap10,
      spearmanCorrelation: _spearman(saw, topsis),
    );
  }

  static double _spearman(List<RankingRow> left, List<RankingRow> right) {
    final leftRank = {for (final item in left) item.orderId: item.rank};
    final rightRank = {for (final item in right) item.orderId: item.rank};

    final common = leftRank.keys.where(rightRank.containsKey).toList();
    final n = common.length;

    if (n < 2) {
      return 0;
    }

    double sumDiffSquared = 0;
    for (final id in common) {
      final diff = (leftRank[id]! - rightRank[id]!).toDouble();
      sumDiffSquared += pow(diff, 2) as double;
    }

    return 1 - ((6 * sumDiffSquared) / (n * (pow(n, 2) - 1)));
  }
}
