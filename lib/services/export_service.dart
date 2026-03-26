import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import '../models/benchmark_models.dart';
import 'device_info_service.dart';

class ExportService {
  ExportService({DeviceInfoService? deviceInfoService})
      : _deviceInfoService = deviceInfoService ?? DeviceInfoService();

  final DeviceInfoService _deviceInfoService;

  Future<String> exportBenchmarkReport({
    required List<BenchmarkRunResult> results,
    required String scenarioName,
    required int seed,
    required int datasetSize,
    required int iterationCount,
    required AlgorithmComparisonResult comparison,
  }) async {
    final info = await _deviceInfoService.capture();

    final payload = {
      'deviceInfo': info.toJson(),
      'scenarioName': scenarioName,
      'seed': seed,
      'datasetSize': datasetSize,
      'iterationCount': iterationCount,
      'timestamp': DateTime.now().toIso8601String(),
      'results': results.map((e) => e.toJson()).toList(),
      'rankingComparisonSummary': comparison.toJson(),
    };

    final dir = await getApplicationDocumentsDirectory();
    final file = File(
      '${dir.path}/kds_benchmark_${DateTime.now().millisecondsSinceEpoch}.json',
    );

    await file.writeAsString(
      const JsonEncoder.withIndent('  ').convert(payload),
    );

    return file.path;
  }
}
