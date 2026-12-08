import 'dart:math';

import 'package:devlens_flutter/devlens_flutter.dart';
import 'package:flutter/material.dart';

class PerformanceTestScreen extends StatefulWidget {
  const PerformanceTestScreen({super.key});

  @override
  State<PerformanceTestScreen> createState() => _PerformanceTestScreenState();
}

class _PerformanceTestScreenState extends State<PerformanceTestScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animController;
  final _random = Random();
  List<int>? _heavyData;
  bool _monitoring = false;
  final _startTime = DateTime.now();

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(vsync: this, duration: const Duration(seconds: 2));
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  void _startMonitoring() {
    DevLens.startPerformance();
    DevLens.markStartup('test_screen_ready', startedAt: _startTime);
    setState(() => _monitoring = true);
  }

  void _stopMonitoring() {
    DevLens.stopPerformance();
    setState(() => _monitoring = false);
  }

  void _smoothAnimation() {
    _animController.repeat(reverse: true);
  }

  void _stopAnimation() {
    _animController.stop();
  }

  void _heavyRebuild() {
    setState(() {
      _heavyData = List.generate(500, (_) => _random.nextInt(1000));
    });
  }

  void _allocate() {
    setState(() {
      _heavyData = List.generate(100000, (_) => _random.nextInt(1000000));
    });
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Allocated ~400KB list')));
  }

  void _release() {
    setState(() => _heavyData = null);
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Released memory')));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Performance Test')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Section(
              title: 'Monitor Control',
              children: [
                ElevatedButton(
                  onPressed: _monitoring ? null : _startMonitoring,
                  child: const Text('Start Monitoring'),
                ),
                const SizedBox(height: 8),
                ElevatedButton(
                  onPressed: _monitoring ? _stopMonitoring : null,
                  child: const Text('Stop Monitoring'),
                ),
                const SizedBox(height: 8),
                Text(
                  _monitoring ? 'Monitoring active' : 'Monitoring inactive',
                  style: TextStyle(color: _monitoring ? Colors.green : Colors.grey),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _Section(
              title: 'Frame Stress',
              children: [
                AnimatedBuilder(
                  animation: _animController,
                  builder: (context2, child2) => Container(
                    height: 60,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Color.lerp(Colors.blue, Colors.purple, _animController.value)!,
                          Color.lerp(Colors.purple, Colors.orange, _animController.value)!,
                        ],
                      ),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Center(
                      child: Text('Smooth animation', style: TextStyle(color: Colors.white)),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton(
                        onPressed: _smoothAnimation,
                        child: const Text('Start Anim'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: _stopAnimation,
                        child: const Text('Stop Anim'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ElevatedButton(
                  onPressed: _heavyRebuild,
                  child: const Text('Heavy Rebuild (500 items)'),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _Section(
              title: 'Memory',
              children: [
                ElevatedButton(onPressed: _allocate, child: const Text('Allocate ~400KB')),
                const SizedBox(height: 8),
                ElevatedButton(
                  onPressed: _heavyData != null ? _release : null,
                  child: const Text('Release Memory'),
                ),
                if (_heavyData != null) ...[
                  const SizedBox(height: 8),
                  Text('Allocated: ${_heavyData!.length} items'),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.children});
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 12),
            ...children,
          ],
        ),
      ),
    );
  }
}
