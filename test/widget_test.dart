import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pwu/auth_page.dart';

void main() {
  testWidgets('pwu 로그인 화면이 정상적으로 표시된다', (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: AuthPage()));

    await tester.pumpAndSettle();

    expect(find.text('pwu'), findsOneWidget);
    expect(find.text('PICK WORDS UP'), findsOneWidget);
    expect(find.text('다시 만나서 반가워요.'), findsOneWidget);
    expect(find.text('로그인'), findsOneWidget);
    expect(find.text('이메일'), findsOneWidget);
    expect(find.text('비밀번호'), findsOneWidget);
  });
}
