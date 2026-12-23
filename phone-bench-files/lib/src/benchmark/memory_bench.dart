// lib/src/benchmark/memory_bench.dart
import 'dart:typed_data';

class MemoryBench {
  /// 内存读写带宽,单位 MB/s
  static Future<double> bandwidth({int sizeMB = 64, int rounds = 4}) async {
    final words = sizeMB * 1024 * 1024 ~/ 4;
    final buf = Int32List(words);

    // 预热,触发页分配
    for (int i = 0; i < words; i++) {
      buf[i] = i;
    }

    final sw = Stopwatch()..start();
    int acc = 0;
    for (int r = 0; r < rounds; r++) {
      for (int i = 0; i < words; i++) {
        buf[i] = i ^ r;
      }
      for (int i = 0; i < words; i++) {
        acc += buf[i];
      }
    }
    sw.stop();
    if (acc == 0x7FFFFFFF) print(acc);

    final bytes = words * 4 * 2 * rounds;
    return bytes / sw.elapsedMicroseconds; // bytes/us == MB/s
  }
}