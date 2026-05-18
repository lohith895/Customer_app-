import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:ai1_shopping/main.dart';

void main() {
  testWidgets('app registers the features route', (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp(initialRoute: '/'));

    final navigatorState = tester.state(find.byType(Navigator)) as NavigatorState;
    navigatorState.pushNamed('/features');

    await tester.pumpAndSettle();

    expect(find.text('Features'), findsOneWidget);
    expect(find.text('Key features'), findsOneWidget);
    expect(find.text('Benefits of Using this platform'), findsOneWidget);
  });
}
