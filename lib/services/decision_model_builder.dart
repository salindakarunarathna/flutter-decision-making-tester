import 'package:flutter_decision_making/flutter_decision_making.dart';

import '../models/decision_criterion.dart';
import '../models/kitchen_order.dart';

class DecisionModelBuilder {
  List<WeightedDecisionCriteria> buildCriteria(
    Map<DecisionCriterion, double> weights,
  ) {
    return DecisionCriterion.values.map((criterion) {
      return WeightedDecisionCriteria(
        id: criterion.id,
        name: criterion.label,
        isBenefit: criterion.isBenefit,
        // Reused by both SAW and TOPSIS so both algorithms rank with identical AHP priorities.
        weightPercent: (weights[criterion] ?? 0) * 100,
        maxValue: criterion.maxValue,
      );
    }).toList();
  }

  List<WeightedDecisionAlternative> buildAlternatives(
      List<KitchenOrder> orders) {
    return orders
        .map(
          (order) => WeightedDecisionAlternative(id: order.id, name: order.id),
        )
        .toList();
  }

  List<WeightedDecisionMatrix> buildMatrix(
    List<KitchenOrder> orders,
    List<WeightedDecisionCriteria> criteria,
  ) {
    return orders.map((order) {
      final ratings = criteria.map((criterion) {
        return WeightedDecisionRating(
          criteria: criterion,
          value: _criterionValue(order, criterion.id ?? ''),
        );
      }).toList();

      return WeightedDecisionMatrix(
        id: order.id,
        alternative: WeightedDecisionAlternative(id: order.id, name: order.id),
        ratings: ratings,
      );
    }).toList();
  }

  double _criterionValue(KitchenOrder order, String criterionId) {
    switch (criterionId) {
      case 'driver_eta':
        return order.driverEtaMinutes.toDouble();
      case 'prep_time':
        return order.prepTimeMinutes.toDouble();
      case 'deadline_slack':
        // SAW normalization for cost criteria requires strictly positive values.
        return (order.deadlineSlackMinutes + 90).clamp(1, 180).toDouble();
      case 'order_age':
        return order.orderAgeMinutes.toDouble();
      case 'complexity':
        return order.itemComplexityScore.toDouble();
      case 'station_fit':
        return order.stationLoadFitScore.toDouble();
      case 'batching':
        return order.batchingScore.toDouble();
      case 'priority_flag':
        return order.priorityFlagScore.toDouble();
      default:
        return 0;
    }
  }
}
