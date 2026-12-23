// lib/src/benchmark/benchmark_result.dart
class BenchmarkItem {
  final String id;
  final String name;
  final String unit;
  final double value;
  final double score;

  const BenchmarkItem({
    required this.id,
    required this.name,
    required this.unit,
    required this.value,
    required this.score,
  });
}

class BenchmarkReport {
  final DateTime time;
  final String deviceName;
  final List<BenchmarkItem> items;
  final double totalScore;

  const BenchmarkReport({
    required this.time,
    required this.deviceName,
    required this.items,
    required this.totalScore,
  });
}