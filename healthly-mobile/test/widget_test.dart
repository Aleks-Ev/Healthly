// Этот файл нужен ещё и затем, чтобы `flutter create .` не сгенерировал свой
// шаблонный тест со ссылкой на несуществующий MyApp.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:healthly_mobile/widgets/logo.dart';

void main() {
  testWidgets('logo mark renders', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: Center(child: HealthlyMark(size: 48)))));
    expect(find.byType(HealthlyMark), findsOneWidget);
  });
}
