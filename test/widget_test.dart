import 'package:flutter_test/flutter_test.dart';
import 'package:kamrupa_assam/main.dart';
import 'package:kamrupa_assam/screens/auth_screen.dart';
import 'package:kamrupa_assam/services/api_client.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('KamrupaApp renders AuthScreen when unauthenticated', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    await ApiClient.instance.init();
    await tester.pumpWidget(const KamrupaApp());
    await tester.pumpAndSettle();

    expect(find.byType(AuthScreen), findsOneWidget);
    expect(find.text('kamrupa'), findsOneWidget);
  });
}
