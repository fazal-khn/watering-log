import 'package:flutter_test/flutter_test.dart';
import 'package:watering_log/main.dart';

void main() {
  testWidgets('App starts and shows splash screen', (WidgetTester tester) async {
    await tester.pumpWidget(const WateringLogApp());
    expect(find.text('Watering Log'), findsOneWidget);

    // Advance virtual clock to clear all splash screen delayed timers
    await tester.pump(const Duration(seconds: 5));
  });
}
