import 'package:flutter_test/flutter_test.dart';
import 'package:food_flow/providers/auth_provider.dart';

void main() {
  test('inert AuthProvider (no Firebase) is signed out and not admin', () async {
    final auth = AuthProvider(auth: null);
    addTearDown(auth.dispose);

    expect(auth.isSignedIn, isFalse);
    expect(auth.isAdmin, isFalse);
    expect(auth.isAnonymous, isFalse);
    expect(auth.emailVerified, isFalse);
    expect(auth.user, isNull);
    expect(auth.uid, isNull);

    // Actions are no-ops without a Firebase instance (must not throw).
    await auth.signIn('someone@example.com', 'password');
    await auth.signOut();
    expect(auth.isSignedIn, isFalse);
  });

  test('admin email constant matches the rules admin', () {
    expect(kAdminEmail, 'asilbek120808@gmail.com');
  });
}
