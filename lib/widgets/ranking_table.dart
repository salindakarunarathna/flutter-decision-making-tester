import 'package:flutter/material.dart';

import '../models/benchmark_models.dart';

class RankingTable extends StatelessWidget {
  const RankingTable({
    super.key,
    required this.title,
    required this.rows,
  });

  final String title;
  final List<RankingRow> rows;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            if (rows.isEmpty)
              const Text('No ranking data')
            else
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: DataTable(
                  columns: const [
                    DataColumn(label: Text('Rank')),
                    DataColumn(label: Text('Order ID')),
                    DataColumn(label: Text('Score')),
                  ],
                  rows: rows
                      .map(
                        (r) => DataRow(cells: [
                          DataCell(Text(r.rank.toString())),
                          DataCell(Text(r.orderId)),
                          DataCell(Text(r.score.toStringAsFixed(4))),
                        ]),
                      )
                      .toList(),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
