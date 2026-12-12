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

  testWidgets("bottom navigation opens projects and settings", (tester) async {
    await tester.pumpWidget(const NovaApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text("مشاريعي").last);
    await tester.pumpAndSettle();
    expect(find.text("ابدأ مشروعًا جديدًا لتجده هنا"), findsOneWidget);

    await tester.tap(find.text("الإعدادات").last);
    await tester.pumpAndSettle();
    expect(find.text("خصوصية الملفات"), findsOneWidget);
    expect(find.text("عن NOVA Studio"), findsOneWidget);
  });

  testWidgets("privacy and about settings open useful information", (tester) async {
    await tester.pumpWidget(const NovaApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text("الإعدادات").last);
    await tester.pumpAndSettle();

    await tester.tap(find.text("خصوصية الملفات"));
    await tester.pumpAndSettle();
    expect(find.textContaining("تُحفظ المشاريع المستوردة"), findsOneWidget);
    await tester.tap(find.text("حسنًا"));
    await tester.pumpAndSettle();

    await tester.tap(find.text("عن NOVA Studio"));
    await tester.pumpAndSettle();
    expect(find.text("محرر صور وأداة قص فيديو محلية."), findsOneWidget);
  });

}
