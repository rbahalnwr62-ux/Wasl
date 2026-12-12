import "package:flutter/material.dart";
import "package:flutter_test/flutter_test.dart";
import "package:shared_preferences/shared_preferences.dart";
import "package:nova_studio/main.dart";

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets("NOVA Studio opens its Arabic home screen", (tester) async {
    await tester.pumpWidget(const NovaApp());
    await tester.pumpAndSettle();

    expect(find.text("NOVA"), findsOneWidget);
    expect(find.text("استوديو الإبداع"), findsOneWidget);
    expect(find.text("ابدأ مشروعًا جديدًا"), findsOneWidget);
  });

  testWidgets("settings expose theme, about and version controls", (tester) async {
    await tester.pumpWidget(const NovaApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text("الإعدادات").last);
    await tester.pumpAndSettle();

    expect(find.text("المظهر"), findsOneWidget);
    expect(find.text("نهاري"), findsOneWidget);
    expect(find.text("ليلي"), findsOneWidget);
    expect(find.text("رقم الإصدار"), findsOneWidget);
    expect(find.text("1.1.0"), findsOneWidget);

    await tester.tap(find.text("نهاري"));
    await tester.pumpAndSettle();
    expect(tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode, ThemeMode.light);

    await tester.tap(find.text("ليلي"));
    await tester.pumpAndSettle();
    expect(tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode, ThemeMode.dark);

    await tester.tap(find.text("حول NOVA Studio"));
    await tester.pumpAndSettle();
    expect(find.text("صُنع للإبداع. ملفاتك تبقى على جهازك."), findsOneWidget);
  });

  testWidgets("projects tab remains accessible", (tester) async {
    await tester.pumpWidget(const NovaApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text("مشاريعي").last);
    await tester.pumpAndSettle();
    expect(find.text("ابدأ مشروعًا جديدًا لتجده هنا"), findsOneWidget);
  });

}
