import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:medico/core/theme/app_theme.dart';
import 'package:medico/features/auth/screens/auth_screen.dart';
import 'package:medico/features/auth/screens/reset_password_screen.dart';
import 'package:medico/features/auth/screens/welcome_screen.dart';

void main() {
  testWidgets('Registration offers separate patient and doctor paths', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.light, home: const WelcomeScreen()),
    );
    await tester.ensureVisible(find.text('Get started'));
    await tester.tap(find.text('Get started'));
    await tester.pumpAndSettle();
    expect(find.text('Patient'), findsOneWidget);
    expect(find.text('Doctor'), findsOneWidget);
    await tester.tap(find.text('Doctor'));
    await tester.pumpAndSettle();
    expect(find.byType(TextFormField), findsNWidgets(4));
    await tester.enterText(
      find.byKey(const ValueKey('password')),
      'firstExample',
    );
    await tester.enterText(
      find.byKey(const ValueKey('confirmPassword')),
      'secondExample',
    );
    final submit = find.widgetWithText(ElevatedButton, 'Create account');
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(find.text('Passwords do not match.'), findsOneWidget);
  });
  testWidgets('Password reset rejects invalid email locally', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: ResetPasswordScreen()));
    await tester.tap(find.text('Send reset link'));
    await tester.pump();
    expect(find.text('Enter a valid email.'), findsOneWidget);
  });

  testWidgets('Patient registration validates fields before calling Firebase', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: AuthScreen(isSignUp: true)),
    );
    final submit = find.widgetWithText(ElevatedButton, 'Create account');
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(
      find.text('Enter a name between 1 and 100 characters.'),
      findsOneWidget,
    );
    expect(find.text('Please enter a valid email address.'), findsOneWidget);
    expect(find.text('Please enter your password.'), findsOneWidget);
  });
  testWidgets('Sign-in links to password recovery on a small phone', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(360, 740));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.light, home: const WelcomeScreen()),
    );
    await tester.ensureVisible(find.text('Sign in'));
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Forgot password?'));
    await tester.tap(find.text('Forgot password?'));
    await tester.pumpAndSettle();
    expect(find.byType(ResetPasswordScreen), findsOneWidget);
  });
}
