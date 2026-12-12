import "package:flutter/material.dart";
import "package:flutter_test/flutter_test.dart";
import "package:shared_preferences/shared_preferences.dart";
import "package:nova_studio/main.dart";

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets("NOVA Studio opens Arabic home with only two bottom destinations", (tester) async {
    await tester.pumpWidget(const NovaApp());
    await tester.pumpAndSettle();

    expect(find.text("NOVA"), findsOneWidget);
    expect(find.text("استوديو الإبداع"), findsNWidgets(2));
    expect(find.text("ابدأ مشروعًا جديدًا"), findsOneWidget);
    expect(find.text("الرئيسية"), findsOneWidget);
    expect(find.text("مشاريعي"), findsOneWidget);
    expect(find.text("الإعدادات"), findsNothing);
    expect(find.byTooltip("الإعدادات"), findsOneWidget);
  });

  testWidgets("settings are opened from the top-left button and contain theme and feature guide", (tester) async {
    await tester.pumpWidget(const NovaApp());
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip("الإعدادات"));
    await tester.pumpAndSettle();

    expect(find.text("المظهر"), findsOneWidget);
    expect(find.text("نهاري"), findsOneWidget);
    expect(find.text("ليلي"), findsOneWidget);
    expect(find.text("مزايا NOVA"), findsOneWidget);
    expect(find.text("حول NOVA Studio"), findsOneWidget);
    expect(find.text("رقم الإصدار"), findsOneWidget);
    expect(find.text("الإصدار 1.1.0 • Build 2"), findsOneWidget);

    await tester.tap(find.text("نهاري"));
    await tester.pumpAndSettle();
    expect(tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode, ThemeMode.light);

    await tester.tap(find.text("ليلي"));
    await tester.pumpAndSettle();
    expect(tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode, ThemeMode.dark);
  });

  testWidgets("projects tab remains accessible", (tester) async {
    await tester.pumpWidget(const NovaApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text("مشاريعي").last);
    await tester.pumpAndSettle();
    expect(find.text("ابدأ مشروعًا جديدًا لتجده هنا"), findsOneWidget);
  });
}
