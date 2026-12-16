import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:campus_connect/app/app.dart';

void main() {
  testWidgets(
    'unauthenticated users are routed from SplashScreen to LoginScreen',
    (tester) async {
      SharedPreferences.setMockInitialValues({});

      await tester.pumpWidget(const ProviderScope(child: CampusConnectApp()));
      await tester.pumpAndSettle();

      expect(find.text('Sign in to your account'), findsOneWidget);
      expect(find.text('Log In'), findsOneWidget);
    },
  );
}
