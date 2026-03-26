# flutter_decision_making_tester

Flutter benchmarking app to evaluate `flutter_decision_making` for Kitchen Display System (KDS) order prioritization use cases.

## What this app evaluates

- Deterministic, repeatable order ranking behavior across seeds and scenarios
- AHP criteria weighting for KDS urgency factors
- SAW vs TOPSIS ranking behavior on the same input and same AHP weights
- Latency across dataset sizes: 10, 25, 50, 100, 250, 500
- Main isolate vs background isolate execution profile
- Stress behavior under streaming order mutations

## Algorithms used

- AHP: derives criteria weights from a predefined pairwise comparison matrix
- SAW: ranks orders from weighted criteria matrix
- TOPSIS: ranks the same orders from the same weighted model

The AHP matrix is tuned so delivery slack and driver ETA are strongest, prep time and priority flag are high, order age/batching/station fit are moderate, and complexity is low-to-medium.

## KDS criteria modeled

- Driver ETA (cost)
- Estimated Prep Time (cost)
- Delivery Deadline Slack (cost)
- Order Age (benefit)
- Item Complexity (benefit)
- Station Load Compatibility (benefit)
- Batching Opportunity (benefit)
- Priority Flag (benefit)

## Project structure

- `lib/models/`
- `lib/services/`
- `lib/benchmark/`
- `lib/screens/`
- `lib/widgets/`

## Run locally

1. Install Flutter SDK and platform toolchains.
2. Install dependencies:

```bash
flutter pub get
```

3. Run app (device/emulator/desktop):

```bash
flutter run
```

## How benchmark mode works

- Uses deterministic seeded generator and built-in scenarios:
	- Balanced normal load
	- Rush hour urgent load
	- Driver-heavy ETA skew
	- Kitchen bottleneck
- Warm-up run before metrics capture
- Executes 10, 30, or 100 iterations
- Captures timing stats per stage:
	- AHP duration
	- SAW duration
	- TOPSIS duration
	- Total pipeline duration
- Computes `avg/min/max/p50/p95`
- Computes rank comparison metrics:
	- same #1
	- top-5 overlap
	- top-10 overlap
	- Spearman rank correlation

## Tabs and modes

- Scenario: seed dataset summary and sample rows
- Benchmark: repeated runs and latency cards/chart
- Stress Test: mutation loop every ~1.5s with rolling latency log
- Results: single-run top 10, criteria weights, timing
- Comparison: SAW vs TOPSIS agreement and notes

## Compare across devices

1. Keep the same seed, scenario, dataset sizes, and iteration count.
2. Run benchmark in main isolate mode and export JSON.
3. Run benchmark in background isolate mode and export JSON.
4. Repeat on each target device class (low/mid/high-end).
5. Compare `totalStats.p95Ms`, `stabilityStable`, and SAW/TOPSIS overlap/correlation.

## Compare SAW vs TOPSIS

- Run single mode to inspect top-10 lists directly.
- Use comparison tab for overlap and correlation.
- Use benchmark mode for timing and stability trends across sizes.

## JSON export

Exports to app documents directory and includes:

- device info
- OS/platform
- app/package version
- scenario, seed, dataset size, iterations
- ahp/saw/topsis/total timing stats
- ranking comparison summary
- timestamp

## Caveats

- This app is for benchmarking and evaluation, not production kitchen UX.
- Ranking quality depends on criteria semantics and AHP pairwise judgments.
- Deterministic synthetic data is useful for comparison, but should be validated against real operational traces.
- Decision output should be treated as decision support, not autonomous kitchen control.

## Tests

Run tests:

```bash
flutter test
```

Included sample tests:

- deterministic seed generation
- SAW ranking reproducibility
- TOPSIS ranking reproducibility
- benchmark stats calculations
- ranking comparison calculations
