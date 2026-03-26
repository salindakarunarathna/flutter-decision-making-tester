enum DecisionCriterion {
  driverEta(
      id: 'driver_eta', label: 'Driver ETA', isBenefit: false, maxValue: 25),
  prepTime(
    id: 'prep_time',
    label: 'Estimated Prep Time',
    isBenefit: false,
    maxValue: 30,
  ),
  deadlineSlack(
    id: 'deadline_slack',
    label: 'Delivery Deadline Slack',
    isBenefit: false,
    maxValue: 180,
  ),
  orderAge(id: 'order_age', label: 'Order Age', isBenefit: true, maxValue: 25),
  complexity(
    id: 'complexity',
    label: 'Item Complexity',
    isBenefit: true,
    maxValue: 10,
  ),
  stationFit(
    id: 'station_fit',
    label: 'Station Load Compatibility',
    isBenefit: true,
    maxValue: 10,
  ),
  batching(
    id: 'batching',
    label: 'Batching Opportunity',
    isBenefit: true,
    maxValue: 10,
  ),
  priorityFlag(
    id: 'priority_flag',
    label: 'Priority Flag',
    isBenefit: true,
    maxValue: 10,
  );

  const DecisionCriterion({
    required this.id,
    required this.label,
    required this.isBenefit,
    required this.maxValue,
  });

  final String id;
  final String label;
  final bool isBenefit;
  final double maxValue;
}
