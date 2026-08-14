import 'package:cloud_firestore/cloud_firestore.dart';
import '../models.dart';

/// Reads/writes the `admins` collection (multi-tenant admin roles).
/// Document id is the admin's lowercase email.
class AdminRepository {
  AdminRepository({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  static const String adminsCollection = 'admins';

  CollectionReference<Map<String, dynamic>> get _col => _db.collection(adminsCollection);

  String _key(String email) => email.trim().toLowerCase();

  /// The current user's role, or null when they have no admin doc.
  Stream<AdminRole?> watchRole(String email) {
    return _col
        .doc(_key(email))
        .snapshots()
        .map((doc) => doc.exists ? AdminRole.fromFirestore(doc) : null);
  }

  /// All admins (super-admin only, per rules).
  Stream<List<AdminRole>> watchAllAdmins() {
    return _col.snapshots().map((snap) => snap.docs.map(AdminRole.fromFirestore).toList());
  }

  /// Creates or updates an admin (super-admin only). `createdAt` is stamped on
  /// write; merge keeps other fields intact.
  Future<void> upsertAdmin(AdminRole admin) {
    return _col.doc(_key(admin.email)).set({
      ...admin.toFirestore(),
      'createdAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> deleteAdmin(String email) {
    return _col.doc(_key(email)).delete();
  }
}
