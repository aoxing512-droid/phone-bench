// lib/src/benchmark/gpu_bench.dart
import 'dart:ui' as ui;

class GpuBench {
  /// 离屏渲染尺寸 size x size 的 shader 画面,frames 次取平均 FPS
  static Future<double> run({int size = 256, int frames = 12}) async {
    final program = await ui.FragmentProgram.fromAsset('shaders/gpu_bench.frag');
    final shader = program.fragmentShader()
      ..setFloat(0, size.toDouble())
      ..setFloat(1, size.toDouble())
      ..setFloat(2, 1.0);

    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder);
    final paint = ui.Paint()..shader = shader;
    canvas.drawRect(
      ui.Rect.fromLTWH(0, 0, size.toDouble(), size.toDouble()),
      paint,
    );
    final picture = recorder.endRecording();

    // 预热,触发 shader 编译与管线初始化
    final warm = await picture.toImage(size, size);
    warm.dispose();

    final sw = Stopwatch()..start();
    for (int i = 0; i < frames; i++) {
      final img = await picture.toImage(size, size);
      img.dispose();
    }
    sw.stop();

    return frames * 1e6 / sw.elapsedMicroseconds;
  }
}