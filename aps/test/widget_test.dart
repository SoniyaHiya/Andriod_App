import 'package:flutter_test/flutter_test.dart';
import 'package:aps/main.dart';

void main() {
  testWidgets('APSM app loads successfully', (WidgetTester tester) async {
    await tester.pumpWidget(const APSMApp());

    await tester.pump();

    expect(find.byType(APSMApp), findsOneWidget);
  });
}
