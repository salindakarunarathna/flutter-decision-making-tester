import 'package:flutter_decision_making/flutter_decision_making.dart';

import '../models/decision_criterion.dart';

class AhpWeightResult {
  AhpWeightResult({
    required this.weights,
    required this.duration,
    required this.consistencyRatio,
    required this.isConsistent,
  });

  final Map<DecisionCriterion, double> weights;
  final Duration duration;
  final double consistencyRatio;
  final bool isConsistent;
}

class AhpWeightService {
  // Predefined pairwise matrix tuned for KDS urgency intent.
  static const List<List<double>> _pairwiseMatrix = [
    [1, 1, 1 / 2, 3, 5, 4, 4, 1],
    [1, 1, 1 / 2, 3, 4, 3, 3, 1],
    [2, 2, 1, 4, 6, 5, 5, 2],
    [1 / 3, 1 / 3, 1 / 4, 1, 3, 2, 2, 1 / 2],
    [1 / 5, 1 / 4, 1 / 6, 1 / 3, 1, 1 / 2, 1 / 2, 1 / 4],
    [1 / 4, 1 / 3, 1 / 5, 1 / 2, 2, 1, 1, 1 / 3],
    [1 / 4, 1 / 3, 1 / 5, 1 / 2, 2, 1, 1, 1 / 3],
    [1, 1, 1 / 2, 2, 4, 3, 3, 1],
  ];

  Future<AhpWeightResult> calculateWeights() async {
    final sw = Stopwatch()..start();

    final vector = await ahpCalculateEigenVectorCriteria(
      {'matrix': _pairwiseMatrix},
    );

    const sourceName = 'criteria';
    final consistency = await ahpCheckConsistencyRatio({
      'matrix': _pairwiseMatrix,
      'priority_vector': vector,
      'source': sourceName,
    });

    sw.stop();

    const criteria = DecisionCriterion.values;
    final mapped = <DecisionCriterion, double>{};

    for (var i = 0; i < criteria.length; i++) {
      mapped[criteria[i]] = vector[i];
    }

    return AhpWeightResult(
      weights: mapped,
      duration: sw.elapsed,
      consistencyRatio: (consistency['ratio'] as num?)?.toDouble() ?? 0,
      isConsistent: consistency['is_consistent'] as bool? ?? true,
    );
  }
}
