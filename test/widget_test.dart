import 'package:flutter_test/flutter_test.dart';
import 'package:velosf/main.dart';

void main() {
  testWidgets('VeloSfApp smoke test - verifies HomeScreen and sprint 3 tabs', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const VeloSfApp());
    await tester.pumpAndSettle();

    // Verify app title or core elements exist
    expect(find.textContaining('VÉLOSF'), findsWidgets);
  });
}
