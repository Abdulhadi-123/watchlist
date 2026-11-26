import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:tv_time_mobile/core/providers.dart';
import 'package:tv_time_mobile/domain/auth/auth_exception.dart';
import 'package:tv_time_mobile/domain/auth/auth_repository.dart';
import 'package:tv_time_mobile/domain/auth/session_store.dart';
import 'package:tv_time_mobile/presentation/auth/auth_page.dart';

class MockAuthRepository extends Mock implements AuthRepository {}

class EmptySessionStore implements SessionStore {
  @override
  Future<String?> readRefreshToken() async => null;

  @override
  Future<void> saveRefreshToken(String token) async {}

  @override
  Future<void> clear() async {}
}

void main() {
  testWidgets('shows the server message when sign-in is rejected', (tester) async {
    final repo = MockAuthRepository();
    when(() => repo.login(email: any(named: 'email'), password: any(named: 'password')))
        .thenThrow(const AuthException('Invalid email or password'));

    await tester.pumpWidget(ProviderScope(
      overrides: [
        authRepositoryProvider.overrideWithValue(repo),
        sessionStoreProvider.overrideWithValue(EmptySessionStore()),
      ],
      child: const MaterialApp(home: AuthPage()),
    ));
    await tester.enterText(find.widgetWithText(TextFormField, 'Email'), 'a@example.com');
    await tester.enterText(find.widgetWithText(TextFormField, 'Password'), 'wrong-password');
    await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
    await tester.pumpAndSettle();

    expect(find.text('Invalid email or password'), findsOneWidget);
  });

  testWidgets('validates the form before calling the server', (tester) async {
    final repo = MockAuthRepository();

    await tester.pumpWidget(ProviderScope(
      overrides: [
        authRepositoryProvider.overrideWithValue(repo),
        sessionStoreProvider.overrideWithValue(EmptySessionStore()),
      ],
      child: const MaterialApp(home: AuthPage()),
    ));
    await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
    await tester.pumpAndSettle();

    expect(find.text('Enter a valid email'), findsOneWidget);
    verifyNever(() => repo.login(email: any(named: 'email'), password: any(named: 'password')));
  });
}
