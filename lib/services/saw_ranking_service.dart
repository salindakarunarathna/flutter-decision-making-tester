import 'package:flutter_decision_making/flutter_decision_making.dart';

import '../models/benchmark_models.dart';
import '../models/decision_criterion.dart';
import '../models/kitchen_order.dart';
import 'decision_model_builder.dart';

class SawRankingResult {
  SawRankingResult({required this.rankings, required this.duration});

  final List<RankingRow> rankings;
  final Duration duration;
}

class SawRankingService {
  SawRankingService({FlutterDecisionMaking? decisionMaking})
      : _decisionMaking = decisionMaking ?? FlutterDecisionMaking();

  final FlutterDecisionMaking _decisionMaking;
  final DecisionModelBuilder _builder = DecisionModelBuilder();

  Future<SawRankingResult> rankOrders({
    required List<KitchenOrder> orders,
    required Map<DecisionCriterion, double> weights,
  }) async {
    final sw = Stopwatch()..start();

    final criteria = _builder.buildCriteria(weights);
    final matrix = _builder.buildMatrix(orders, criteria);

    final result = await _decisionMaking.saw.getSawResult(matrix: matrix);

    sw.stop();

    return SawRankingResult(
      rankings: result
          .map(
            (item) => RankingRow(
              orderId: item.alternative.id ?? item.alternative.name,
              rank: item.rank,
              score: item.score,
            ),
          )
          .toList(),
      duration: sw.elapsed,
    );
  }
}
