class KitchenOrder {
  KitchenOrder({
    required this.id,
    required this.createdAt,
    required this.driverEtaMinutes,
    required this.prepTimeMinutes,
    required this.promisedDeliveryInMinutes,
    required this.orderAgeMinutes,
    required this.itemComplexityScore,
    required this.stationLoadFitScore,
    required this.batchingScore,
    required this.priorityFlagScore,
    required this.deadlineSlackMinutes,
  });

  final String id;
  final DateTime createdAt;
  final int driverEtaMinutes;
  final int prepTimeMinutes;
  final int promisedDeliveryInMinutes;
  final int orderAgeMinutes;
  final int itemComplexityScore;
  final int stationLoadFitScore;
  final int batchingScore;
  final int priorityFlagScore;
  final int deadlineSlackMinutes;

  KitchenOrder copyWith({
    String? id,
    DateTime? createdAt,
    int? driverEtaMinutes,
    int? prepTimeMinutes,
    int? promisedDeliveryInMinutes,
    int? orderAgeMinutes,
    int? itemComplexityScore,
    int? stationLoadFitScore,
    int? batchingScore,
    int? priorityFlagScore,
    int? deadlineSlackMinutes,
  }) {
    return KitchenOrder(
      id: id ?? this.id,
      createdAt: createdAt ?? this.createdAt,
      driverEtaMinutes: driverEtaMinutes ?? this.driverEtaMinutes,
      prepTimeMinutes: prepTimeMinutes ?? this.prepTimeMinutes,
      promisedDeliveryInMinutes:
          promisedDeliveryInMinutes ?? this.promisedDeliveryInMinutes,
      orderAgeMinutes: orderAgeMinutes ?? this.orderAgeMinutes,
      itemComplexityScore: itemComplexityScore ?? this.itemComplexityScore,
      stationLoadFitScore: stationLoadFitScore ?? this.stationLoadFitScore,
      batchingScore: batchingScore ?? this.batchingScore,
      priorityFlagScore: priorityFlagScore ?? this.priorityFlagScore,
      deadlineSlackMinutes: deadlineSlackMinutes ?? this.deadlineSlackMinutes,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'createdAt': createdAt.toIso8601String(),
      'driverEtaMinutes': driverEtaMinutes,
      'prepTimeMinutes': prepTimeMinutes,
      'promisedDeliveryInMinutes': promisedDeliveryInMinutes,
      'orderAgeMinutes': orderAgeMinutes,
      'itemComplexityScore': itemComplexityScore,
      'stationLoadFitScore': stationLoadFitScore,
      'batchingScore': batchingScore,
      'priorityFlagScore': priorityFlagScore,
      'deadlineSlackMinutes': deadlineSlackMinutes,
    };
  }
}
