import 'package:flutter/material.dart';

import '../models/benchmark_models.dart';

class LatencyChart extends StatelessWidget {
  const LatencyChart({super.key, required this.results});

  final List<BenchmarkRunResult> results;

  @override
  Widget build(BuildContext context) {
    if (results.isEmpty) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Text('No benchmark results yet.'),
        ),
      );
    }

    final maxLatency = results
        .map((e) => e.totalStats.averageMs)
        .reduce((a, b) => a > b ? a : b);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Average Latency by Dataset Size (ms)',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            ...results.map((result) {
              final ratio = maxLatency == 0
                  ? 0.0
                  : result.totalStats.averageMs / maxLatency;

              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  children: [
                    SizedBox(
                      width: 72,
                      child: Text('${result.datasetSize} orders'),
                    ),
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: LinearProgressIndicator(
                          value: ratio,
                          minHeight: 12,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    SizedBox(
                      width: 90,
                      child: Text(
                        '${result.totalStats.averageMs.toStringAsFixed(2)} ms',
                        textAlign: TextAlign.end,
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}
