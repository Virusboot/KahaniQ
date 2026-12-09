import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahaniq/main.dart';

void main() {
  testWidgets('KahaniQApp renders without crashing', (WidgetTester tester) async {
    await tester.pumpWidget(const ProviderScope(child: KahaniQApp()));
    expect(find.byType(KahaniQApp), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 1500));
  });
}
