import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nova_studio/creative_studio.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const widths = <double>[320, 360, 400, 600];

  for (final width in widths) {
    testWidgets('creative studio lays out at ${width.toInt()} logical pixels', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = Size(width, 800);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(const MaterialApp(home: CreativeStudioScreen()));
      await tester.pumpAndSettle();

      expect(find.text('استوديو الإبداع'), findsOneWidget);
      expect(find.text('تحسين تلقائي'), findsOneWidget);
      final collageAction = find.byWidgetPredicate(
        (widget) => widget is ButtonStyleButton,
        description: 'collage action button',
      );
      expect(collageAction, findsOneWidget);
      await tester.ensureVisible(collageAction);
      await tester.pumpAndSettle();
      expect(find.text('اختيار الصور وإنشاء الكولاج'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('creative studio remains usable with enlarged text', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 900);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const MediaQuery(
        data: MediaQueryData(textScaler: TextScaler.linear(1.3)),
        child: MaterialApp(home: CreativeStudioScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('استوديو الإبداع'), findsOneWidget);
    expect(find.text('قوالب الكولاج'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
