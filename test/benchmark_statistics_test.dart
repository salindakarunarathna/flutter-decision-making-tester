import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_decision_making_tester/benchmark/benchmark_statistics.dart';
import 'package:flutter_decision_making_tester/models/benchmark_models.dart';

void main() {
  test('duration stats calculates expected average and percentiles', () {
    final stats = BenchmarkStatistics.fromDurations([
      const Duration(milliseconds: 10),
      const Duration(milliseconds: 20),
      const Duration(milliseconds: 30),
      const Duration(milliseconds: 40),
      const Duration(milliseconds: 50),
    ]);

    expect(stats.averageMs, closeTo(30, 0.001));
    expect(stats.minMs, closeTo(10, 0.001));
    expect(stats.maxMs, closeTo(50, 0.001));
    expect(stats.p50Ms, closeTo(30, 0.001));
    expect(stats.p95Ms, closeTo(48, 0.001));
  });

  test('comparison metrics compute overlap and top-1 agreement', () {
    final saw = [
      RankingRow(orderId: 'A', rank: 1, score: 0.9),
      RankingRow(orderId: 'B', rank: 2, score: 0.8),
      RankingRow(orderId: 'C', rank: 3, score: 0.7),
      RankingRow(orderId: 'D', rank: 4, score: 0.6),
      RankingRow(orderId: 'E', rank: 5, score: 0.5),
    ];

    final topsis = [
      RankingRow(orderId: 'A', rank: 1, score: 0.91),
      RankingRow(orderId: 'C', rank: 2, score: 0.82),
      RankingRow(orderId: 'B', rank: 3, score: 0.8),
      RankingRow(orderId: 'E', rank: 4, score: 0.62),
      RankingRow(orderId: 'D', rank: 5, score: 0.6),
    ];

    final comparison = BenchmarkStatistics.compareRankings(
      saw: saw,
      topsis: topsis,
    );

    expect(comparison.sameTop1, isTrue);
    expect(comparison.top5Overlap, 5);
    expect(comparison.top10Overlap, 5);
    expect(comparison.spearmanCorrelation, greaterThan(0));
  });
}
