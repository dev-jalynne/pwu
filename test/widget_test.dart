import 'package:flutter_test/flutter_test.dart';
import 'package:pwu/main.dart';

void main() {
  testWidgets('pwu home screen renders correctly', (WidgetTester tester) async {
    await tester.pumpWidget(const PwuApp());

    expect(find.text('pwu.'), findsOneWidget);
    expect(find.text('Words worth'), findsOneWidget);
    expect(find.text('keeping.'), findsOneWidget);
    expect(find.text('Recently collected'), findsOneWidget);
    expect(find.text('sonder'), findsOneWidget);
    expect(find.text('윤슬'), findsOneWidget);
  });
}
