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
}
