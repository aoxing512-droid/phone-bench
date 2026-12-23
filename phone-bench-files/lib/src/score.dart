// lib/src/score.dart
import 'benchmark/benchmark_result.dart';

/// 评分规则:score = value / reference * 100,封顶 150。
/// reference 是“中端机参考值”,可按你自己的基准机调整。
class Score {
  static double _norm(double value, double reference, {double max = 150}) {
    if (value <= 0) return 0;
    return (value / reference * 100).clamp(0.0, max).toDouble();
  }

  static double cpuSingle(double v) => _norm(v, 200); // Mops/s
  static double cpuMulti(double v) => _norm(v, 700); // Mops/s
  static double cpuFloat(double v) => _norm(v, 2.5); // GFLOPs
  static double gpu(double v) => _norm(v, 200); // FPS
  static double memory(double v) => _norm(v, 4000); // MB/s
  static double storage(double v) => _norm(v, 600); // MB/s

  static const _weights = {
    'cpu_single': 0.20,
    'cpu_multi': 0.25,
    'cpu_float': 0.15,
    'gpu': 0.20,
    'memory': 0.10,
    'storage': 0.10,
  };

  static double total(List<BenchmarkItem> items) {
    double sum = 0;
    for (final it in items) {
      sum += (_weights[it.id] ?? 0) * it.score;
    }
    return sum;
  }
}