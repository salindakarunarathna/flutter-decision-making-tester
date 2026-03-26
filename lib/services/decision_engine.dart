import '../benchmark/benchmark_statistics.dart';
import '../models/benchmark_models.dart';
import '../models/kitchen_order.dart';
import 'ahp_weight_service.dart';
import 'saw_ranking_service.dart';
import 'topsis_ranking_service.dart';

class DecisionEngine {
  DecisionEngine({
    AhpWeightService? ahpWeightService,
    SawRankingService? sawRankingService,
    TopsisRankingService? topsisRankingService,
  })  : _ahpWeightService = ahpWeightService ?? AhpWeightService(),
        _sawRankingService = sawRankingService ?? SawRankingService(),
        _topsisRankingService = topsisRankingService ?? TopsisRankingService();

  final AhpWeightService _ahpWeightService;
  final SawRankingService _sawRankingService;
  final TopsisRankingService _topsisRankingService;

  Future<DecisionRunResult> run({required List<KitchenOrder> orders}) async {
    final total = Stopwatch()..start();

    final ahp = await _ahpWeightService.calculateWeights();
    final saw = await _sawRankingService.rankOrders(
      orders: orders,
      weights: ahp.weights,
    );
    final topsis = await _topsisRankingService.rankOrders(
      orders: orders,
      weights: ahp.weights,
    );

    total.stop();

    final comparison = BenchmarkStatistics.compareRankings(
      saw: saw.rankings,
      topsis: topsis.rankings,
    );

    final notes = <String>[
      if (saw.duration <= topsis.duration)
        'SAW was faster in this run.'
      else
        'TOPSIS was faster in this run.',
      if (comparison.sameTop1)
        'Top-ranked order matches between SAW and TOPSIS.'
      else
        'Top-ranked order differs between SAW and TOPSIS.',
      if (comparison.top10Overlap < 6)
        'TOPSIS produced a meaningfully different top-10 set.'
      else
        'TOPSIS and SAW top-10 results are broadly similar.',
    ];

    return DecisionRunResult(
      orders: orders,
      criteriaWeights: {
        for (final item in ahp.weights.entries) item.key.label: item.value,
      },
      criteriaConsistencyRatio: ahp.consistencyRatio,
      sawTop: saw.rankings.take(10).toList(),
      topsisTop: topsis.rankings.take(10).toList(),
      ahpDuration: ahp.duration,
      sawDuration: saw.duration,
      topsisDuration: topsis.duration,
      totalDuration: total.elapsed,
      comparison: comparison,
      notes: notes,
    );
  }
}
