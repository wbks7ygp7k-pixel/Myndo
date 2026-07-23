import 'package:flutter_test/flutter_test.dart';
import 'package:myndo/main.dart';

void main() {
  testWidgets('Myndo se zažene', (WidgetTester tester) async {
    await tester.pumpWidget(const MyndoApp());

    expect(find.text('MYNDO'), findsOneWidget);
    expect(find.text('Odloži misel.'), findsOneWidget);
  });
}