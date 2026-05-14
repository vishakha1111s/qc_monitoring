import 'package:flutter_test/flutter_test.dart';
import 'package:quickcharge_monitoring/main.dart';

void main() {
  testWidgets('App renders dashboard', (WidgetTester tester) async {
    await tester.pumpWidget(const QCWatchApp());
    expect(find.text('QCWatch'), findsOneWidget);
  });
}
