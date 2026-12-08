import 'package:devlens_flutter/devlens_flutter.dart';
import 'package:flutter/material.dart';

class LogTestScreen extends StatefulWidget {
  const LogTestScreen({super.key});

  @override
  State<LogTestScreen> createState() => _LogTestScreenState();
}

class _LogTestScreenState extends State<LogTestScreen> {
  final _logger = DevLens.logger('LogTestScreen');
  String _lastAction = 'None';

  void _setAction(String action) => setState(() => _lastAction = action);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Log Tests'),
        backgroundColor: const Color(0xFF5B7CF6),
        foregroundColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          _StatusCard(lastAction: _lastAction),
          const SizedBox(height: 16),
          _TestGroup(
            title: 'Log Levels',
            children: [
              _TestButton(
                label: 'Log Verbose',
                subtitle: 'DevLensLogLevel.verbose',
                color: Colors.grey,
                onTap: () {
                  _logger.verbose(
                    'Verbose: detailed trace message',
                    extra: {'step': 'init', 'phase': 1},
                  );
                  _setAction('Sent VERBOSE');
                },
              ),
              _TestButton(
                label: 'Log Debug',
                subtitle: 'DevLensLogLevel.debug',
                color: Colors.blue,
                onTap: () {
                  _logger.debug(
                    'Debug: inspecting widget tree',
                    extra: {'widgetCount': 42, 'depth': 7},
                  );
                  _setAction('Sent DEBUG');
                },
              ),
              _TestButton(
                label: 'Log Info',
                subtitle: 'DevLensLogLevel.info',
                color: Colors.green,
                onTap: () {
                  _logger.info(
                    'User navigated to home screen',
                    extra: {'screen': 'home', 'userId': 'usr_123'},
                  );
                  _setAction('Sent INFO');
                },
              ),
              _TestButton(
                label: 'Log Warning',
                subtitle: 'DevLensLogLevel.warning',
                color: Colors.orange,
                onTap: () {
                  _logger.warning(
                    'Cache miss: falling back to network',
                    extra: {'key': 'user_profile', 'ttl': 300},
                  );
                  _setAction('Sent WARNING');
                },
              ),
              _TestButton(
                label: 'Log Error',
                subtitle: 'DevLensLogLevel.error',
                color: Colors.red,
                onTap: () {
                  _logger.error(
                    'Failed to load user preferences',
                    error: Exception('FileNotFoundException: prefs.json'),
                    extra: {'retryCount': 3},
                  );
                  _setAction('Sent ERROR');
                },
              ),
              _TestButton(
                label: 'Log Fatal',
                subtitle: 'DevLensLogLevel.fatal',
                color: Colors.purple,
                onTap: () {
                  _logger.fatal(
                    'Critical: database schema migration failed',
                    error: StateError('Schema version mismatch: 3 != 5'),
                    stackTrace: StackTrace.current,
                    extra: {'version': 3, 'expected': 5},
                  );
                  _setAction('Sent FATAL');
                },
              ),
            ],
          ),
          const SizedBox(height: 16),
          _TestGroup(
            title: 'Logger Names',
            children: [
              _TestButton(
                label: 'Auth Logger',
                subtitle: 'Logger: AuthService',
                color: Colors.teal,
                onTap: () {
                  DevLens.logger('AuthService')
                      .info('Token refreshed successfully', extra: {'expiresIn': 3600});
                  _setAction('Sent from AuthService');
                },
              ),
              _TestButton(
                label: 'Network Logger',
                subtitle: 'Logger: NetworkManager',
                color: Colors.indigo,
                onTap: () {
                  DevLens.logger('NetworkManager').warning(
                    'Slow response detected',
                    extra: {'url': '/api/data', 'durationMs': 2340},
                  );
                  _setAction('Sent from NetworkManager');
                },
              ),
            ],
          ),
          const SizedBox(height: 16),
          _TestGroup(
            title: 'Burst',
            children: [
              _TestButton(
                label: 'Send 20 Logs',
                subtitle: 'Mixed levels in rapid succession',
                color: Colors.deepOrange,
                onTap: () {
                  for (var i = 0; i < 20; i++) {
                    final level = DevLensLogLevel.values[i % DevLensLogLevel.values.length];
                    _logAtLevel(level, 'Burst log #$i', i);
                  }
                  _setAction('Sent 20 logs');
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _logAtLevel(DevLensLogLevel level, String message, int index) {
    switch (level) {
      case DevLensLogLevel.verbose:
        _logger.verbose(message, extra: {'index': index});
      case DevLensLogLevel.debug:
        _logger.debug(message, extra: {'index': index});
      case DevLensLogLevel.info:
        _logger.info(message, extra: {'index': index});
      case DevLensLogLevel.warning:
        _logger.warning(message, extra: {'index': index});
      case DevLensLogLevel.error:
        _logger.error(message, extra: {'index': index});
      case DevLensLogLevel.fatal:
        _logger.fatal(message, extra: {'index': index});
    }
  }
}

class _StatusCard extends StatelessWidget {
  const _StatusCard({required this.lastAction});

  final String lastAction;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.blue.withValues(alpha: 0.08),
        border: Border.all(color: Colors.blue.withValues(alpha: 0.2)),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          const Icon(Icons.info_outline, size: 16, color: Colors.blue),
          const SizedBox(width: 10),
          Expanded(child: Text('Last: $lastAction', style: const TextStyle(fontSize: 13))),
        ],
      ),
    );
  }
}

class _TestGroup extends StatelessWidget {
  const _TestGroup({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.black54),
        ),
        const SizedBox(height: 8),
        ...children,
      ],
    );
  }
}

class _TestButton extends StatelessWidget {
  const _TestButton({
    required this.label,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });

  final String label;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(8),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              border: Border.all(color: color.withValues(alpha: 0.2)),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 14),
                      ),
                      Text(
                        subtitle,
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.grey[600],
                          fontFamily: 'monospace',
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.send, size: 16, color: color),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
