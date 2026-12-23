// lib/src/ui/home_page.dart
import 'dart:convert';
import 'dart:io';

import 'package:battery_plus/battery_plus.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../benchmark/benchmark_result.dart';
import '../benchmark/benchmark_runner.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final List<BenchmarkItem> _items = [];
  double _progress = 0;
  String _status = '点击开始,一键检测整机性能';
  bool _running = false;
  double? _total;

  String _deviceName = '正在读取设备信息…';
  String _deviceDetail = '';

  @override
  void initState() {
    super.initState();
    _loadDevice();
  }

  Future<void> _loadDevice() async {
    String name = '未知设备';
    String detail = '';

    try {
      final info = DeviceInfoPlugin();
      if (Platform.isAndroid) {
        final a = await info.androidInfo;
        name = '${a.manufacturer} ${a.model}';
        detail =
            'Android ${a.version.release} · API ${a.version.sdkInt}';
      } else if (Platform.isIOS) {
        final i = await info.iosInfo;
        name = i.utsname.machine;
        detail = 'iOS ${i.systemVersion}';
      }
    } catch (_) {}

    detail += ' · ${Platform.numberOfProcessors} 核';

    try {
      final level = await Battery().batteryLevel;
      detail += ' · 电量 $level%';
    } catch (_) {}

    if (mounted) {
      setState(() {
        _deviceName = name;
        _deviceDetail = detail;
      });
    }
  }

  Future<void> _start() async {
    if (_running) return;

    setState(() {
      _running = true;
      _items.clear();
      _progress = 0;
      _total = null;
      _status = '准备中…';
    });

    final runner = BenchmarkRunner((step) {
      if (!mounted) return;
      setState(() {
        _progress = step.progress;
        if (step.status != null) _status = step.status!;
        if (step.item != null) _items.add(step.item!);
      });
    });

    try {
      final report = await runner.run(deviceName: _deviceName);
      if (!mounted) return;
      setState(() {
        _total = report.totalScore;
        _progress = 1;
        _status = '测试完成';
        _running = false;
      });
      await _saveHistory(report);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _running = false;
        _status = '测试失败:$e';
      });
    }
  }

  Future<void> _saveHistory(BenchmarkReport r) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList('history') ?? [];
    raw.insert(
      0,
      jsonEncode({
        'time': r.time.toIso8601String(),
        'total': r.totalScore.toStringAsFixed(0),
        'device': r.deviceName,
      }),
    );
    if (raw.length > 10) raw.removeRange(10, raw.length);
    await prefs.setStringList('history', raw);
  }

  Future<void> _showHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList('history') ?? [];
    if (!mounted) return;

    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1A1D23),
      builder: (_) => ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            '历史记录',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          if (raw.isEmpty)
            const Text('暂无记录', style: TextStyle(color: Colors.grey)),
          ...raw.map((e) {
            final m = jsonDecode(e) as Map<String, dynamic>;
            final t = (m['time'] as String).replaceAll('T', ' ');
            return ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(
                '${m['total']} 分',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: Text(
                '${m['device']} · ${t.substring(0, 19)}',
                style: const TextStyle(fontSize: 12, color: Colors.grey),
              ),
            );
          }),
        ],
      ),
    );
  }

  String _fmt(double v) {
    if (v >= 1000) return v.toStringAsFixed(0);
    if (v >= 100) return v.toStringAsFixed(1);
    return v.toStringAsFixed(2);
  }

  Widget _deviceCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            const Icon(Icons.phone_android, size: 36, color: Color(0xFF4F8CFF)),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _deviceName,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _deviceDetail,
                    style: const TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _scoreCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const Text(
              '综合得分',
              style: TextStyle(fontSize: 13, color: Colors.grey),
            ),
            const SizedBox(height: 8),
            Text(
              _total == null ? '--' : _total!.toStringAsFixed(0),
              style: const TextStyle(
                fontSize: 56,
                fontWeight: FontWeight.bold,
                height: 1.1,
              ),
            ),
            const SizedBox(height: 12),
            LinearProgressIndicator(
              value: _progress,
              minHeight: 8,
              borderRadius: BorderRadius.circular(4),
            ),
            const SizedBox(height: 8),
            Text(
              _status,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }

  Widget _itemTile(BenchmarkItem item) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.name,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${_fmt(item.value)} ${item.unit}',
                    style: const TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                ],
              ),
            ),
            Text(
              item.score.toStringAsFixed(0),
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Color(0xFF4F8CFF),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('手机性能检测'),
        backgroundColor: Colors.transparent,
        actions: [
          IconButton(
            onPressed: _showHistory,
            icon: const Icon(Icons.history),
            tooltip: '历史记录',
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _deviceCard(),
          const SizedBox(height: 16),
          _scoreCard(),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: FilledButton.icon(
              onPressed: _running ? null : _start,
              icon: Icon(
                _running ? Icons.hourglass_top : Icons.play_arrow_rounded,
              ),
              label: Text(
                _running
                    ? '测试中,请勿退出…'
                    : (_total == null ? '开始跑分' : '重新跑分'),
                style: const TextStyle(fontSize: 16),
              ),
            ),
          ),
          const SizedBox(height: 16),
          ..._items.map(_itemTile),
        ],
      ),
    );
  }
}