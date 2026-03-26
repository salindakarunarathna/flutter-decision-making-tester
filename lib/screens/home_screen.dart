import 'package:flutter/material.dart';

import '../benchmark/benchmark_runner.dart';
import '../benchmark/stress_simulator.dart';
import '../models/benchmark_models.dart';
import '../models/benchmark_scenario.dart';
import '../models/kitchen_order.dart';
import '../services/decision_engine.dart';
import '../services/export_service.dart';
import '../services/seeded_order_generator.dart';
import '../widgets/latency_chart.dart';
import '../widgets/ranking_table.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final SeededOrderGenerator _generator = SeededOrderGenerator();
  final DecisionEngine _decisionEngine = DecisionEngine();
  final BenchmarkRunner _benchmarkRunner = BenchmarkRunner();
  final StressSimulator _stressSimulator = StressSimulator();
  final ExportService _exportService = ExportService();

  BenchmarkScenario _scenario = BenchmarkScenario.balanced;
  int _datasetSize = 50;
  int _seed = 42;
  int _iterations = 30;
  RankingAlgorithm _algorithm = RankingAlgorithm.both;
  ExecutionMode _executionMode = ExecutionMode.mainIsolate;

  List<KitchenOrder> _orders = [];
  DecisionRunResult? _singleResult;
  List<BenchmarkRunResult> _benchmarkResults = [];
  final List<_StressLogRow> _stressLogs = [];
  String? _exportPath;
  String? _status;
  bool _isRunning = false;

  final List<int> _datasetSizes = const [10, 25, 50, 100, 250, 500];

  @override
  void initState() {
    super.initState();
    _generateDataset();
  }

  @override
  void dispose() {
    _stressSimulator.stop();
    super.dispose();
  }

  void _setStatus(String status) {
    setState(() {
      _status = status;
    });
  }

  void _generateDataset() {
    setState(() {
      _orders = _generator.generate(
        count: _datasetSize,
        seed: _seed,
        scenario: _scenario,
      );
    });
  }

  Future<void> _runSingleDecision() async {
    final sw = Stopwatch()..start();
    debugPrint(
        '[KDS] RunSingle: start scenario=${_scenario.name} size=$_datasetSize seed=$_seed algo=${_algorithm.name}');
    setState(() {
      _isRunning = true;
      _status = 'Running single decision mode...';
    });

    try {
      _generateDataset();
      final result = await _decisionEngine.run(orders: _orders);

      if (!mounted) {
        return;
      }

      setState(() {
        _singleResult = result;
        _isRunning = false;
        _status = 'Single decision complete.';
      });
      sw.stop();
      debugPrint(
          '[KDS] RunSingle: success totalMs=${sw.elapsedMilliseconds} sawMs=${result.sawDuration.inMilliseconds} topsisMs=${result.topsisDuration.inMilliseconds}');
    } catch (e) {
      if (!mounted) {
        return;
      }
      setState(() {
        _isRunning = false;
        _status = 'Single decision failed: $e';
      });
      sw.stop();
      debugPrint(
          '[KDS] RunSingle: failed afterMs=${sw.elapsedMilliseconds} error=$e');
    }
  }

  Future<void> _runBenchmark() async {
    final sw = Stopwatch()..start();
    debugPrint(
        '[KDS] Benchmark: start scenario=${_scenario.name} iterations=$_iterations algo=${_algorithm.name} mode=${_executionMode.name}');
    setState(() {
      _isRunning = true;
      _status = 'Running benchmark mode...';
      _benchmarkResults = [];
    });

    try {
      final results = <BenchmarkRunResult>[];

      for (final size in _datasetSizes) {
        debugPrint('[KDS] Benchmark: dataset start size=$size');
        final run = await _benchmarkRunner.run(
          datasetSize: size,
          seed: _seed,
          iterations: _iterations,
          scenario: _scenario,
          algorithm: _algorithm,
          mode: _executionMode,
        );
        results.add(run);
        if (!mounted) {
          return;
        }
        _setStatus('Benchmarking $size orders complete.');
        debugPrint(
            '[KDS] Benchmark: dataset done size=$size totalAvgMs=${run.totalStats.averageMs.toStringAsFixed(2)}');
      }

      if (!mounted) {
        return;
      }

      setState(() {
        _benchmarkResults = results;
        _isRunning = false;
        _status = 'Benchmark mode complete.';
      });
      sw.stop();
      debugPrint('[KDS] Benchmark: success totalMs=${sw.elapsedMilliseconds}');
    } catch (e) {
      if (!mounted) {
        return;
      }
      setState(() {
        _isRunning = false;
        _status = 'Benchmark failed: $e';
      });
      sw.stop();
      debugPrint(
          '[KDS] Benchmark: failed afterMs=${sw.elapsedMilliseconds} error=$e');
    }
  }

  Future<void> _toggleStress() async {
    if (_stressSimulator.isRunning) {
      debugPrint('[KDS] Stress: stop requested');
      _stressSimulator.stop();
      setState(() {
        _status = 'Stress test stopped.';
      });
      debugPrint('[KDS] Stress: stopped');
      return;
    }

    debugPrint(
      '[KDS] Stress: start scenario=${_scenario.name} size=$_datasetSize seed=$_seed intervalMs=1500',
    );
    _generateDataset();
    _stressLogs.clear();

    _stressSimulator.start(
      initialOrders: _orders,
      interval: const Duration(milliseconds: 1500),
      onTick: (tick) async {
        if (!mounted) {
          return;
        }

        debugPrint(
          '[KDS] Stress: tick orders=${tick.orders.length} sawMs=${tick.decision.sawDuration.inMilliseconds} topsisMs=${tick.decision.topsisDuration.inMilliseconds}',
        );

        setState(() {
          _orders = tick.orders;
          _singleResult = tick.decision;
          _stressLogs.insert(
            0,
            _StressLogRow(
              timestamp: tick.timestamp,
              sawMs: tick.decision.sawDuration.inMicroseconds / 1000,
              topsisMs: tick.decision.topsisDuration.inMicroseconds / 1000,
              topSaw: tick.decision.sawTop.isEmpty
                  ? '-'
                  : tick.decision.sawTop.first.orderId,
              topTopsis: tick.decision.topsisTop.isEmpty
                  ? '-'
                  : tick.decision.topsisTop.first.orderId,
            ),
          );
          if (_stressLogs.length > 40) {
            _stressLogs.removeLast();
          }
          _status = 'Stress test running...';
        });
      },
    );

    setState(() {
      _status = 'Stress test started.';
    });
    debugPrint('[KDS] Stress: started');
  }

  Future<void> _exportReport() async {
    if (_benchmarkResults.isEmpty) {
      _setStatus('Run benchmark mode first before export.');
      return;
    }

    final comparison = _singleResult?.comparison ??
        (_benchmarkResults.isNotEmpty
            ? _benchmarkResults.last.comparison
            : AlgorithmComparisonResult(
                sameTop1: false,
                top5Overlap: 0,
                top10Overlap: 0,
                spearmanCorrelation: 0,
              ));

    final path = await _exportService.exportBenchmarkReport(
      results: _benchmarkResults,
      scenarioName: _scenario.name,
      seed: _seed,
      datasetSize: _datasetSize,
      iterationCount: _iterations,
      comparison: comparison,
    );

    if (!mounted) {
      return;
    }

    setState(() {
      _exportPath = path;
      _status = 'Exported report to $path';
    });
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 5,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('KDS Decision Benchmark'),
          bottom: const TabBar(
            isScrollable: true,
            tabs: [
              Tab(text: 'Scenario'),
              Tab(text: 'Benchmark'),
              Tab(text: 'Stress Test'),
              Tab(text: 'Results'),
              Tab(text: 'Comparison'),
            ],
          ),
        ),
        body: Column(
          children: [
            _buildControlPanel(),
            if (_status != null)
              Container(
                width: double.infinity,
                color: Theme.of(context).colorScheme.surfaceVariant,
                padding: const EdgeInsets.all(8),
                child: Text(_status!),
              ),
            Expanded(
              child: TabBarView(
                children: [
                  _buildScenarioTab(),
                  _buildBenchmarkTab(),
                  _buildStressTab(),
                  _buildResultsTab(),
                  _buildComparisonTab(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildControlPanel() {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Wrap(
        spacing: 12,
        runSpacing: 12,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          DropdownButton<BenchmarkScenario>(
            value: _scenario,
            items: BenchmarkScenario.values
                .map(
                  (item) => DropdownMenuItem(
                    value: item,
                    child: Text(item.name),
                  ),
                )
                .toList(),
            onChanged: (value) {
              if (value == null) {
                return;
              }
              setState(() {
                _scenario = value;
              });
              _generateDataset();
            },
          ),
          DropdownButton<int>(
            value: _datasetSize,
            items: _datasetSizes
                .map(
                  (size) => DropdownMenuItem(
                    value: size,
                    child: Text('$size orders'),
                  ),
                )
                .toList(),
            onChanged: (value) {
              if (value == null) {
                return;
              }
              setState(() {
                _datasetSize = value;
              });
              _generateDataset();
            },
          ),
          SizedBox(
            width: 100,
            child: TextFormField(
              initialValue: _seed.toString(),
              decoration: const InputDecoration(labelText: 'Seed'),
              keyboardType: TextInputType.number,
              onFieldSubmitted: (value) {
                final parsed = int.tryParse(value);
                if (parsed == null) {
                  return;
                }
                setState(() {
                  _seed = parsed;
                });
                _generateDataset();
              },
            ),
          ),
          DropdownButton<int>(
            value: _iterations,
            items: const [10, 30, 100]
                .map(
                  (count) => DropdownMenuItem(
                    value: count,
                    child: Text('$count iter'),
                  ),
                )
                .toList(),
            onChanged: (value) {
              if (value == null) {
                return;
              }
              setState(() {
                _iterations = value;
              });
            },
          ),
          DropdownButton<RankingAlgorithm>(
            value: _algorithm,
            items: RankingAlgorithm.values
                .map(
                  (algo) => DropdownMenuItem(
                    value: algo,
                    child: Text(algo.name.toUpperCase()),
                  ),
                )
                .toList(),
            onChanged: (value) {
              if (value == null) {
                return;
              }
              setState(() {
                _algorithm = value;
              });
            },
          ),
          DropdownButton<ExecutionMode>(
            value: _executionMode,
            items: ExecutionMode.values
                .map(
                  (mode) => DropdownMenuItem(
                    value: mode,
                    child: Text(mode.name),
                  ),
                )
                .toList(),
            onChanged: (value) {
              if (value == null) {
                return;
              }
              setState(() {
                _executionMode = value;
              });
            },
          ),
          FilledButton(
            onPressed: _isRunning ? null : _runSingleDecision,
            child: const Text('Run Single'),
          ),
          FilledButton(
            onPressed: _isRunning ? null : _runBenchmark,
            child: const Text('Run Benchmark'),
          ),
          FilledButton(
            onPressed: _isRunning ? null : _toggleStress,
            child: Text(
                _stressSimulator.isRunning ? 'Stop Stress' : 'Start Stress'),
          ),
          FilledButton(
            onPressed: _isRunning ? null : _exportReport,
            child: const Text('Export JSON'),
          ),
        ],
      ),
    );
  }

  Widget _buildScenarioTab() {
    final slackValues = _orders.map((o) => o.deadlineSlackMinutes).toList();
    final minSlack =
        slackValues.isEmpty ? 0 : slackValues.reduce((a, b) => a < b ? a : b);
    final maxSlack =
        slackValues.isEmpty ? 0 : slackValues.reduce((a, b) => a > b ? a : b);

    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _scenario.name,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                Text(_scenario.description),
                const SizedBox(height: 16),
                Text('Dataset size: ${_orders.length}'),
                Text('Seed: $_seed'),
                Text('Slack range: $minSlack to $maxSlack minutes'),
                Text('Iterations: $_iterations'),
              ],
            ),
          ),
        ),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                columns: const [
                  DataColumn(label: Text('Order')),
                  DataColumn(label: Text('ETA')),
                  DataColumn(label: Text('Prep')),
                  DataColumn(label: Text('Slack')),
                  DataColumn(label: Text('Age')),
                  DataColumn(label: Text('Complexity')),
                ],
                rows: _orders
                    .take(15)
                    .map(
                      (order) => DataRow(cells: [
                        DataCell(Text(order.id)),
                        DataCell(Text(order.driverEtaMinutes.toString())),
                        DataCell(Text(order.prepTimeMinutes.toString())),
                        DataCell(Text(order.deadlineSlackMinutes.toString())),
                        DataCell(Text(order.orderAgeMinutes.toString())),
                        DataCell(Text(order.itemComplexityScore.toString())),
                      ]),
                    )
                    .toList(),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBenchmarkTab() {
    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        ..._benchmarkResults.map(
          (result) => Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${result.datasetSize} orders (${result.executionMode.name})',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Text(
                      'AHP avg: ${result.ahpStats.averageMs.toStringAsFixed(2)} ms'),
                  Text(
                      'SAW avg: ${result.sawStats.averageMs.toStringAsFixed(2)} ms'),
                  Text(
                      'TOPSIS avg: ${result.topsisStats.averageMs.toStringAsFixed(2)} ms'),
                  Text(
                      'Total p95: ${result.totalStats.p95Ms.toStringAsFixed(2)} ms'),
                  Text('Stable ranking: ${result.stabilityStable}'),
                ],
              ),
            ),
          ),
        ),
        LatencyChart(results: _benchmarkResults),
      ],
    );
  }

  Widget _buildStressTab() {
    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Text(
              _stressSimulator.isRunning
                  ? 'Stress mode active: dataset mutates every 1.5 seconds.'
                  : 'Stress mode idle. Press Start Stress from the control panel.',
            ),
          ),
        ),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                columns: const [
                  DataColumn(label: Text('Time')),
                  DataColumn(label: Text('SAW ms')),
                  DataColumn(label: Text('TOPSIS ms')),
                  DataColumn(label: Text('SAW #1')),
                  DataColumn(label: Text('TOPSIS #1')),
                ],
                rows: _stressLogs
                    .map(
                      (log) => DataRow(cells: [
                        DataCell(Text(log.timestamp.toIso8601String())),
                        DataCell(Text(log.sawMs.toStringAsFixed(2))),
                        DataCell(Text(log.topsisMs.toStringAsFixed(2))),
                        DataCell(Text(log.topSaw)),
                        DataCell(Text(log.topTopsis)),
                      ]),
                    )
                    .toList(),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildResultsTab() {
    final result = _singleResult;

    if (result == null) {
      return const Center(
        child: Text('Run single decision mode to populate results.'),
      );
    }

    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Wrap(
              spacing: 16,
              runSpacing: 8,
              children: [
                Text('AHP: ${result.ahpDuration.inMicroseconds / 1000} ms'),
                Text('SAW: ${result.sawDuration.inMicroseconds / 1000} ms'),
                Text(
                    'TOPSIS: ${result.topsisDuration.inMicroseconds / 1000} ms'),
                Text('Total: ${result.totalDuration.inMicroseconds / 1000} ms'),
                Text(
                  'Consistency ratio: '
                  '${result.criteriaConsistencyRatio?.toStringAsFixed(4) ?? '-'}',
                ),
              ],
            ),
          ),
        ),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'AHP Criteria Weights',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                ...result.criteriaWeights.entries.map(
                  (entry) => Text(
                    '${entry.key}: ${(entry.value * 100).toStringAsFixed(2)}%',
                  ),
                ),
              ],
            ),
          ),
        ),
        RankingTable(title: 'SAW Top 10', rows: result.sawTop),
        RankingTable(title: 'TOPSIS Top 10', rows: result.topsisTop),
      ],
    );
  }

  Widget _buildComparisonTab() {
    final result = _singleResult;

    final comparison = result?.comparison;

    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'SAW vs TOPSIS Comparison',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Text('Same #1 order: ${comparison?.sameTop1 ?? false}'),
                Text('Top-5 overlap: ${comparison?.top5Overlap ?? 0}'),
                Text('Top-10 overlap: ${comparison?.top10Overlap ?? 0}'),
                Text(
                  'Spearman correlation: '
                  '${comparison?.spearmanCorrelation.toStringAsFixed(4) ?? '0'}',
                ),
                const SizedBox(height: 12),
                const Text('Practical notes:'),
                ...(result?.notes ?? const <String>[]).map(
                  (note) => Text('- $note'),
                ),
                if (_exportPath != null) ...[
                  const SizedBox(height: 12),
                  Text('Last export: $_exportPath'),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _StressLogRow {
  _StressLogRow({
    required this.timestamp,
    required this.sawMs,
    required this.topsisMs,
    required this.topSaw,
    required this.topTopsis,
  });

  final DateTime timestamp;
  final double sawMs;
  final double topsisMs;
  final String topSaw;
  final String topTopsis;
}
