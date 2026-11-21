import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_1/main.dart';
import 'package:flutter_application_1/screens/auth/welcome_screen.dart';

void main() {
  testWidgets('ServiceFinder app loads and displays welcome screen first', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const ServiceFinderApp());
    await tester.pumpAndSettle();

    // App opens into WelcomeScreen first (onboarding / landing)
    expect(find.byType(WelcomeScreen), findsOneWidget);
    expect(find.text('ServiceFinder'), findsOneWidget);
    expect(find.text('Trusted local services on demand.'), findsOneWidget);
    expect(find.text('Verified Pros'), findsOneWidget);
    expect(find.text('Direct Inquiries'), findsOneWidget);
    expect(find.text('Local & Reliable'), findsOneWidget);
    expect(find.text('Get Started'), findsOneWidget);
    expect(find.text('Sign In'), findsWidgets);
  });
}
