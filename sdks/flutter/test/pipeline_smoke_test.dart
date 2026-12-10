import 'package:devlens_core/devlens_core.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('devlens_core is importable from devlens_flutter test suite', () {
    final store = InMemoryEventStore();
    expect(store, isNotNull);
  });
}
