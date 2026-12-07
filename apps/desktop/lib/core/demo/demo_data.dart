// Demo-only data for UI development. Never used in production data paths.
abstract final class DemoData {
  static const List<Map<String, String>> devices = [
    {
      'platform': 'flutter',
      'name': 'iPhone 16 Pro (Simulator)',
      'os': 'iOS 18.2',
      'app': 'ShopApp v2.1.0',
      'status': 'connected',
      'lastSeen': '2 seconds ago',
    },
    {
      'platform': 'android',
      'name': 'Pixel 8 Pro',
      'os': 'Android 15',
      'app': 'ShopApp v2.1.0',
      'status': 'connected',
      'lastSeen': '5 seconds ago',
    },
    {
      'platform': 'ios',
      'name': 'iPhone 15',
      'os': 'iOS 17.6',
      'app': 'ShopApp v2.0.4',
      'status': 'disconnected',
      'lastSeen': '3 minutes ago',
    },
  ];

  static const List<Map<String, dynamic>> networkRequests = [
    {
      'method': 'GET',
      'status': 200,
      'path': '/api/v2/products?page=1&limit=20',
      'duration': '142 ms',
      'size': '12.4 KB',
      'time': '14:32:01.221',
    },
    {
      'method': 'POST',
      'status': 201,
      'path': '/api/v2/cart/items',
      'duration': '87 ms',
      'size': '0.8 KB',
      'time': '14:32:03.108',
    },
    {
      'method': 'GET',
      'status': 401,
      'path': '/api/v2/user/profile',
      'duration': '34 ms',
      'size': '0.2 KB',
      'time': '14:32:04.772',
    },
    {
      'method': 'PUT',
      'status': 200,
      'path': '/api/v2/cart/items/1038',
      'duration': '203 ms',
      'size': '1.1 KB',
      'time': '14:32:07.094',
    },
    {
      'method': 'DELETE',
      'status': 500,
      'path': '/api/v2/wishlist/items/55',
      'duration': '1241 ms',
      'size': '0.4 KB',
      'time': '14:32:09.312',
    },
  ];

  static const List<Map<String, dynamic>> logEntries = [
    {
      'level': 'info',
      'tag': 'App',
      'message': 'Application started successfully',
      'timestamp': '14:31:58.001',
    },
    {
      'level': 'debug',
      'tag': 'Router',
      'message': 'Navigating to /home — push',
      'timestamp': '14:31:58.342',
    },
    {
      'level': 'info',
      'tag': 'Auth',
      'message': 'Token refreshed, expires in 3600s',
      'timestamp': '14:31:59.112',
    },
    {
      'level': 'debug',
      'tag': 'CartBloc',
      'message': 'CartLoaded: 3 items, total \$184.97',
      'timestamp': '14:32:00.044',
    },
    {
      'level': 'warning',
      'tag': 'Network',
      'message': 'Slow response on /api/v2/products (1241ms)',
      'timestamp': '14:32:09.312',
    },
    {
      'level': 'error',
      'tag': 'Network',
      'message': 'HTTP 500 on DELETE /api/v2/wishlist/items/55',
      'timestamp': '14:32:09.316',
    },
    {
      'level': 'debug',
      'tag': 'ImageCache',
      'message': 'Evicted 14 entries (48 MB freed)',
      'timestamp': '14:32:10.882',
    },
    {
      'level': 'verbose',
      'tag': 'LayoutBuilder',
      'message': 'ProductGrid rebuilt — 20 items rendered',
      'timestamp': '14:32:11.004',
    },
  ];

  static const List<Map<String, dynamic>> sessions = [
    {
      'app': 'ShopApp',
      'platform': 'flutter',
      'device': 'iPhone 16 Pro',
      'start': '14:31:58',
      'duration': '14m 22s',
      'events': 847,
      'status': 'active',
    },
    {
      'app': 'ShopApp',
      'platform': 'android',
      'device': 'Pixel 8 Pro',
      'start': '13:55:12',
      'duration': '32m 10s',
      'events': 2103,
      'status': 'completed',
    },
    {
      'app': 'ShopApp',
      'platform': 'ios',
      'device': 'iPhone 15',
      'start': '12:10:04',
      'duration': '8m 55s',
      'events': 412,
      'status': 'completed',
    },
  ];

  static const List<Map<String, dynamic>> timelineEvents = [
    {
      'type': 'network',
      'time': '14:32:01.221',
      'description': 'GET /api/v2/products → 200 (142ms)',
    },
    {
      'type': 'log',
      'time': '14:32:00.044',
      'description': 'CartBloc: CartLoaded — 3 items',
    },
    {
      'type': 'network',
      'time': '14:32:03.108',
      'description': 'POST /api/v2/cart/items → 201 (87ms)',
    },
    {
      'type': 'log',
      'time': '14:32:09.316',
      'description': '[error] HTTP 500 on DELETE /api/v2/wishlist/items/55',
    },
    {
      'type': 'performance',
      'time': '14:32:10.882',
      'description': 'ImageCache eviction — 48 MB freed',
    },
  ];
}
