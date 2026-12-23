// lib/src/benchmark/storage_bench.dart
import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';

class StorageBench {
  /// 顺序写/读 64MB 文件,返回平均速度 MB/s
  static Future<double> writeRead({int sizeMB = 64}) async {
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/phone_bench.tmp');

    final data = Uint8List(sizeMB * 1024 * 1024);
    for (int i = 0; i < data.length; i += 4096) {
      data[i] = i & 0xFF;
    }

    // 写
    final sw = Stopwatch()..start();
    final raf = await file.open(mode: FileMode.write);
    await raf.writeFrom(data);
    await raf.flush();
    await raf.close();
    sw.stop();
    final writeSec = sw.elapsedMicroseconds / 1e6;

    // 读
    sw.reset();
    await file.readAsBytes();
    sw.stop();
    final readSec = sw.elapsedMicroseconds / 1e6;

    await file.delete();

    final writeMBps = sizeMB / writeSec;
    final readMBps = sizeMB / readSec;
    return (writeMBps + readMBps) / 2;
  }
}