// lib/src/benchmark/benchmark_runner.dart
import '../score.dart';
import 'benchmark_result.dart';
import 'cpu_bench.dart';
import 'gpu_bench.dart';
import 'memory_bench.dart';
import 'storage_bench.dart';

class BenchmarkStep {
  final String title;
  final double progress;
  final String? status;
  final BenchmarkItem? item;

  const BenchmarkStep({
    required this.title,
    required this.progress,
    this.status,
    this.item,
  });
}

class BenchmarkRunner {
  final void Function(BenchmarkStep) onStep;

  BenchmarkRunner(this.onStep);

  Future<BenchmarkReport> run({String deviceName = '本机'}) async {
    final items = <BenchmarkItem>[];
    const totalSteps = 6;
    int done = 0;

    void start(String title, String status) {
      onStep(BenchmarkStep(
        title: title,
        progress: done / totalSteps,
        status: status,
      ));
    }

    void finish(String title, BenchmarkItem item) {
      items.add(item);
      done++;
      onStep(BenchmarkStep(
        title: title,
        progress: done / totalSteps,
        item: item,
      ));
    }

    // 1. CPU 单核
    start('CPU 单核', '正在测试 CPU 单核性能…');
    final single = await CpuBench.singleCoreInt();
    finish(
      'CPU 单核',
      BenchmarkItem(
        id: 'cpu_single',
        name: 'CPU 单核(整数)',
        unit: 'Mops/s',
        value: single,
        score: Score.cpuSingle(single),
      ),
    );

    // 2. CPU 多核
    start('CPU 多核', '正在测试 CPU 多核性能…');
    final multi = await CpuBench.multiCoreInt();
    finish(
      'CPU 多核',
      BenchmarkItem(
        id: 'cpu_multi',
        name: 'CPU 多核(整数)',
        unit: 'Mops/s',
        value: multi,
        score: Score.cpuMulti(multi),
      ),
    );

    // 3. CPU 浮点
    start('CPU 浮点', '正在测试浮点运算性能…');
    final fp = await CpuBench.floatPoint();
    finish(
      'CPU 浮点',
      BenchmarkItem(
        id: 'cpu_float',
        name: 'CPU 浮点(矩阵乘)',
        unit: 'GFLOPs',
        value: fp,
        score: Score.cpuFloat(fp),
      ),
    );

    // 4. GPU
    start('GPU', '正在测试 GPU 渲染性能…');
    final gpu = await GpuBench.run();
    finish(
      'GPU',
      BenchmarkItem(
        id: 'gpu',
        name: 'GPU 渲染性能',
        unit: 'FPS',
        value: gpu,
        score: Score.gpu(gpu),
      ),
    );

    // 5. 内存
    start('内存', '正在测试内存带宽…');
    final mem = await MemoryBench.bandwidth();
    finish(
      '内存',
      BenchmarkItem(
        id: 'memory',
        name: '内存带宽',
        unit: 'MB/s',
        value: mem,
        score: Score.memory(mem),
      ),
    );

    // 6. 存储
    start('存储', '正在测试存储读写速度…');
    final st = await StorageBench.writeRead();
    finish(
      '存储',
      BenchmarkItem(
        id: 'storage',
        name: '存储读写(平均)',
        unit: 'MB/s',
        value: st,
        score: Score.storage(st),
      ),
    );

    return BenchmarkReport(
      time: DateTime.now(),
      deviceName: deviceName,
      items: items,
      totalScore: Score.total(items),
    );
  }
}