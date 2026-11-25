import 'package:flutter_test/flutter_test.dart';
import 'package:pwu/main.dart';

void main() {
  testWidgets('pwu app renders correctly', (WidgetTester tester) async {
    await tester.pumpWidget(const PwuApp());

    // 앱의 첫 화면이 안정적으로 로딩될 때까지 대기
    await tester.pumpAndSettle();

    expect(find.text('pwu'), findsOneWidget);
    expect(find.text('단어 검색'), findsOneWidget);
    expect(find.text('최근 저장한 단어'), findsOneWidget);
  });
}
