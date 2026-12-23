// lib/src/benchmark/cpu_bench.dart
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

/// 整数/位运算负载,返回结果防止被 JIT 优化掉。
int _intWork(int n) {
  int x = 0x1234567;
  for (int i = 0; i < n; i++) {
    x = (x * 1664525 + 1013904223) & 0x7FFFFFFF;
    x ^= x >> 13;
    x = (x * 5 + 1) & 0x7FFFFFFF;
  }
  return x;
}

/// 朴素矩阵乘法,测浮点吞吐。
double _matmul(int n) {
  final a = Float64List(n * n);
  final b = Float64List(n * n);
  final c = Float64List(n * n);
  for (int i = 0; i < n * n; i++) {
    a[i] = (i % 97) / 97.0;
    b[i] = (i % 89) / 89.0;
  }
  for (int i = 0; i < n; i++) {
    final ib = i * n;
    for (int k = 0; k < n; k++) {
      final aik = a[ib + k];
      final kb = k * n;
      for (int j = 0; j < n; j++) {
        c[ib + j] += aik * b[kb + j];
      }
    }
  }
  double s = 0;
  for (int i = 0; i < n * n; i++) {
    s += c[i];
  }
  return s;
}

class CpuBench {
  /// 单核整数吞吐,单位 Mops/s
  static Future<double> singleCoreInt({int iterations = 40000000}) async {
    _intWork(iterations ~/ 20); // 预热
    final sw = Stopwatch()..start();
    final r = _intWork(iterations);
    sw.stop();
    if (r == 0x7FFFFFFF) print(r);
    return iterations / sw.elapsedMicroseconds;
  }

  /// 多核并行整数吞吐,单位 Mops/s
  static Future<double> multiCoreInt({int totalIterations = 80000000}) async {
    final cores = Platform.numberOfProcessors.clamp(1, 8).toInt();
    final per = totalIterations ~/ cores;
    _intWork(per ~/ 20); // 预热

    final sw = Stopwatch()..start();
    final results = await Future.wait([
      for (int i = 0; i < cores; i++) Isolate.run(() => _intWork(per)),
    ]);
    sw.stop();
    if (results.isEmpty) return 0;
    return totalIterations / sw.elapsedMicroseconds;
  }

  /// 浮点吞吐,单位 GFLOPs
  static Future<double> floatPoint({int n = 150, int repeats = 3}) async {
    _matmul(60); // 预热
    final sw = Stopwatch()..start();
    double s = 0;
    for (int i = 0; i < repeats; i++) {
      s += _matmul(n);
    }
    sw.stop();
    if (s == -1e300) print(s);
    final flops = 2.0 * n * n * n * repeats;
    return flops / sw.elapsedMicroseconds / 1000.0;
  }
}