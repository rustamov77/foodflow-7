import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart'
    show EmailAuthProvider, FirebaseAuth, FirebaseAuthException, User;
import 'package:flutter/foundation.dart';
import '../models.dart';
import '../services/admin_repository.dart';

/// The single admin allowed to write to the catalog. Must match `firestore.rules`.
const String kAdminEmail = 'asilbek120808@gmail.com';

/// Minimal email/password auth wrapper.
///
/// When [auth] is null (tests / offline) the provider is inert: nobody is
/// signed in and the actions are no-ops, so it can live in the widget tree
/// without an initialised Firebase.
class AuthProvider extends ChangeNotifier {
  AuthProvider({
    FirebaseAuth? auth,
    AdminRepository? adminRepository,
    this.adminEmail = kAdminEmail,
    this.anonymousFallback = true,
  })  : _auth = auth,
        _adminRepo = adminRepository {
    _sub = _auth?.authStateChanges().listen(_onAuthUser);
  }

  final FirebaseAuth? _auth;

  /// When provided (admin panel), the signed-in user's role is streamed from
  /// the `admins` collection. Null (customer app) → role features are inert.
  final AdminRepository? _adminRepo;
  final String adminEmail;

  /// Whether to sign in anonymously when there's no session (customer app).
  final bool anonymousFallback;

  StreamSubscription<User?>? _sub;
  StreamSubscription<AdminRole?>? _roleSub;
  User? _user;
  AdminRole? _adminRole;

  /// Whether the admin role has been resolved (first snapshot arrived, or there
  /// is nothing to load). The gate shows a spinner while this is false.
  bool _roleLoaded = true;
  String? _error;
  bool _busy = false;
  bool _anonInProgress = false;

  void _onAuthUser(User? user) {
    _user = user;
    _resubscribeRole(user);
    notifyListeners();
    // Keep a session at all times: sign customers in anonymously whenever
    // there's no user (first launch, or after the admin signs out). Skip while
    // an email sign-in is mid-flight to avoid racing it. The web admin panel
    // disables this so it never creates anonymous sessions.
    if (user == null && !_busy && anonymousFallback) _signInAnonymously();
  }

  /// (Re)subscribes to the current user's admin role. No-op without a repository
  /// or for anonymous / signed-out users.
  void _resubscribeRole(User? user) {
    _roleSub?.cancel();
    _roleSub = null;
    final email = user?.email;
    if (_adminRepo != null && user != null && !user.isAnonymous && email != null && email.isNotEmpty) {
      _roleLoaded = false;
      _roleSub = _adminRepo.watchRole(email).listen(
        (role) {
          _adminRole = role;
          _roleLoaded = true;
          notifyListeners();
        },
        onError: (_) {
          _adminRole = null;
          _roleLoaded = true;
          notifyListeners();
        },
      );
    } else {
      _adminRole = null;
      _roleLoaded = true;
    }
  }

  User? get user => _user;
  String? get uid => _user?.uid;

  /// Best-effort human name: the profile display name, else the local part of
  /// the email, else 'Guest' (anonymous / signed out).
  String get displayName {
    final name = _user?.displayName?.trim();
    if (name != null && name.isNotEmpty) return name;
    final email = _user?.email;
    if (email != null && email.contains('@')) return email.split('@').first;
    return 'Guest';
  }

  bool get isSignedIn => _user != null && !(_user?.isAnonymous ?? false);
  bool get isAnonymous => _user?.isAnonymous ?? false;
  bool get emailVerified => _user?.emailVerified ?? false;

  // ---- Admin roles (from the `admins` collection) ----
  AdminRole? get adminRole => _adminRole;
  bool get isSuperAdmin => _adminRole?.isSuper ?? false;
  bool get isRestaurantAdmin => _adminRole?.role == AdminRoleType.restaurant;

  /// The restaurant a restaurant-admin is scoped to (null for super / non-admin).
  String? get adminRestaurantId => isRestaurantAdmin ? _adminRole?.restaurantId : null;

  /// Any admin (super or restaurant).
  bool get isAnyAdmin => _adminRole != null;

  /// Whether the role stream has resolved (false = still loading).
  bool get roleLoaded => _roleLoaded;

  /// Backward-compatible alias — the old email-based check is gone; access is
  /// now driven by the `admins` doc (create it before deploying the new rules).
  bool get isAdmin => isSuperAdmin;

  String? get error => _error;
  bool get busy => _busy;

  /// Whether Firebase Auth is wired up (false when init failed in main.dart).
  bool get authAvailable => _auth != null;

  Future<void> _signInAnonymously() async {
    if (_auth == null || _anonInProgress) return;
    _anonInProgress = true;
    try {
      await _auth.signInAnonymously();
    } catch (_) {
      // e.g. Anonymous provider not enabled — the app still runs, just without
      // a customer identity (order placement will be unavailable).
    } finally {
      _anonInProgress = false;
    }
  }

  /// Signs in with email/password. Returns whether it succeeded so callers can
  /// react immediately (the auth stream later confirms the same state).
  Future<bool> signIn(String email, String password) async {
    if (_auth == null) {
      _error = 'Auth is unavailable — restart the app with internet connection';
      notifyListeners();
      return false;
    }
    _busy = true;
    _error = null;
    notifyListeners();
    try {
      await _auth.signInWithEmailAndPassword(
          email: email.trim(), password: password.trim());
      // Reflect the new session synchronously — don't wait for the stream, or a
      // caller checking isSignedIn right after await would see the old user.
      // Kick off the role load now too, so the gate shows the spinner (not a
      // flash of "no access") before the authStateChanges event arrives.
      _user = _auth.currentUser;
      _resubscribeRole(_user);
      return true;
    } on FirebaseAuthException catch (e) {
      debugPrint('signIn FirebaseAuthException: ${e.code}');
      _error = _friendly(e);
      return false;
    } catch (e) {
      debugPrint('signIn error: $e');
      _error = '$e';
      return false;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  /// Creates a customer account. If the user is currently anonymous, the
  /// anonymous account is *upgraded* (linked) so its uid — and therefore its
  /// order history — is preserved.
  Future<bool> signUp(String email, String password) async {
    if (_auth == null) {
      _error = 'Auth is unavailable — restart the app with internet connection';
      notifyListeners();
      return false;
    }
    _busy = true;
    _error = null;
    notifyListeners();
    try {
      final credential = EmailAuthProvider.credential(email: email.trim(), password: password.trim());
      final current = _auth.currentUser;
      if (current != null && current.isAnonymous) {
        await current.linkWithCredential(credential);
      } else {
        await _auth.createUserWithEmailAndPassword(email: email.trim(), password: password.trim());
      }
      // Reflect the new session synchronously (see signIn).
      _user = _auth.currentUser;
      _resubscribeRole(_user);
      return true;
    } on FirebaseAuthException catch (e) {
      debugPrint('signUp FirebaseAuthException: ${e.code}');
      _error = _friendly(e);
      return false;
    } catch (e) {
      debugPrint('signUp error: $e');
      _error = '$e';
      return false;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  /// Clears any lingering error (e.g. when opening a fresh form).
  void clearError() {
    if (_error == null) return;
    _error = null;
    notifyListeners();
  }

  Future<void> signOut() async {
    _error = null;
    try {
      await _auth?.signOut();
    } catch (_) {
      // Sign-out failures are non-fatal.
    }
    _roleSub?.cancel();
    _roleSub = null;
    _adminRole = null;
    _roleLoaded = true;
    // Clear the user synchronously too, so the gate goes straight to login
    // instead of flashing "no access" before the authStateChanges(null) event.
    _user = null;
    notifyListeners();
  }

  /// Sends a verification email to the current user (needed so the
  /// `email_verified` claim satisfies the admin write rule). Returns whether
  /// the email was sent; on failure [error] holds the reason.
  Future<bool> sendVerificationEmail() async {
    _error = null;
    try {
      await _user?.sendEmailVerification();
      return true;
    } on FirebaseAuthException catch (e) {
      _error = _friendly(e);
      notifyListeners();
      return false;
    } catch (e) {
      _error = '$e';
      notifyListeners();
      return false;
    }
  }

  /// Reloads the user + refreshes the ID token so a freshly verified email
  /// is reflected in `isAdmin` write permissions.
  Future<void> refreshUser() async {
    try {
      await _user?.reload();
      await _auth?.currentUser?.getIdToken(true);
      _user = _auth?.currentUser;
    } on FirebaseAuthException catch (e) {
      _error = _friendly(e);
    } catch (e) {
      _error = '$e';
    }
    notifyListeners();
  }

  /// Updates the profile display name. Returns whether it succeeded.
  Future<bool> updateDisplayName(String name) async {
    final user = _user;
    if (_auth == null || user == null) return false;
    _busy = true;
    _error = null;
    notifyListeners();
    try {
      await user.updateDisplayName(name.trim());
      await user.reload();
      _user = _auth.currentUser;
      return true;
    } on FirebaseAuthException catch (e) {
      _error = _friendly(e);
      return false;
    } catch (e) {
      _error = '$e';
      return false;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  /// Re-authenticates with the current email + [password] (recent-login is
  /// required for sensitive changes). Rethrows so callers can stop early.
  Future<void> _reauthenticate(User user, String password) async {
    final email = user.email;
    if (email == null) throw FirebaseAuthException(code: 'invalid-email');
    final credential = EmailAuthProvider.credential(email: email, password: password);
    await user.reauthenticateWithCredential(credential);
  }

  /// Sends a confirmation link to [newEmail]; the address only changes once the
  /// user clicks it. Requires the current [password] to re-authenticate.
  Future<bool> updateEmail(String newEmail, String password) async {
    final user = _user;
    if (_auth == null || user == null) return false;
    _busy = true;
    _error = null;
    notifyListeners();
    try {
      await _reauthenticate(user, password);
      await user.verifyBeforeUpdateEmail(newEmail.trim());
      return true;
    } on FirebaseAuthException catch (e) {
      // Here invalid-email means the *new* address is malformed, not a bad
      // password — give a message that points at the right field.
      _error = e.code == 'invalid-email' ? 'That email address is not valid.' : _friendly(e);
      return false;
    } catch (e) {
      _error = '$e';
      return false;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  /// Changes the password after re-authenticating with [currentPassword].
  Future<bool> updatePassword(String currentPassword, String newPassword) async {
    final user = _user;
    if (_auth == null || user == null) return false;
    _busy = true;
    _error = null;
    notifyListeners();
    try {
      await _reauthenticate(user, currentPassword);
      await user.updatePassword(newPassword);
      return true;
    } on FirebaseAuthException catch (e) {
      _error = _friendly(e);
      return false;
    } catch (e) {
      _error = '$e';
      return false;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  /// Maps common auth error codes to short, user-facing messages.
  String _friendly(FirebaseAuthException e) {
    switch (e.code) {
      case 'too-many-requests':
        return 'Too many attempts — please wait a bit and try again.';
      case 'invalid-credential':
      case 'wrong-password':
      case 'user-not-found':
      case 'invalid-email':
        return 'Wrong email or password.';
      case 'requires-recent-login':
        return 'Please re-enter your password and try again.';
      case 'network-request-failed':
        return 'Network error — check your connection.';
      case 'user-disabled':
        return 'This account has been disabled.';
      case 'email-already-in-use':
      case 'credential-already-in-use':
        return 'That email is already in use.';
      case 'weak-password':
        return 'Password is too weak (min 6 characters).';
      default:
        return e.message ?? e.code;
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    _roleSub?.cancel();
    super.dispose();
  }
}
