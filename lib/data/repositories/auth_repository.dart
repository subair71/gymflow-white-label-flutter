import 'package:cloud_functions/cloud_functions.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/cache/local_cache_service.dart';
import '../../core/firebase/firestore_paths.dart';

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(
    auth: FirebaseAuth.instance,
    firestore: FirebaseFirestore.instance,
    cache: LocalCacheService.instance,
  );
});

final authStateProvider = StreamProvider<User?>((ref) {
  return ref.watch(authRepositoryProvider).authStateChanges;
});

class AuthSessionProfile {
  const AuthSessionProfile({
    required this.uid,
    required this.tenantId,
    required this.role,
    required this.displayName,
  });

  final String uid;
  final String tenantId;
  final String role; // owner | staff | trainer | member
  final String displayName;
}

class AuthRepository {
  AuthRepository({
    required FirebaseAuth auth,
    required FirebaseFirestore firestore,
    required LocalCacheService cache,
  })  : _auth = auth,
        _firestore = firestore,
        _cache = cache;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;
  final LocalCacheService _cache;

  Stream<User?> get authStateChanges => _auth.authStateChanges();

  Future<AuthSessionProfile?> signIn({
    required String email,
    required String password,
  }) async {
    final cred = await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final uid = cred.user?.uid;
    if (uid == null) return null;

    final doc = await _firestore.doc(FirestorePaths.user(uid)).get();
    final data = doc.data() ?? <String, dynamic>{};
    final tenantId = data['tenantId'] as String? ?? '';
    if (tenantId.isNotEmpty) {
      await _cache.setActiveTenantId(tenantId);
    }
    return AuthSessionProfile(
      uid: uid,
      tenantId: tenantId,
      role: data['role'] as String? ?? 'staff',
      displayName: data['displayName'] as String? ?? email,
    );
  }

  Future<void> createTenantOwner({
    required String email,
    required String password,
    required String displayName,
    required String tenantId,
    required Map<String, dynamic> tenantConfig,
  }) async {
    await authenticateForRegistration(email, password);
    await FirebaseFunctions.instance.httpsCallable('createGym').call({
      'tenantId': tenantId,
      'displayName': displayName,
      'brand': tenantConfig,
    });
  }

  Future<void> authenticateForRegistration(
      String email, String password) async {
    if (_auth.currentUser?.email == email.trim()) return;
    try {
      await _auth.createUserWithEmailAndPassword(
          email: email.trim(), password: password);
    } on FirebaseAuthException catch (e) {
      if (e.code != 'email-already-in-use') rethrow;
      await _auth.signInWithEmailAndPassword(
          email: email.trim(), password: password);
    }
  }

  Future<void> signOut() async {
    await _cache.clearAll();
    await _auth.signOut();
  }

  Future<void> deleteAccount() async {
    await FirebaseFunctions.instance
        .httpsCallable('requestAccountDeletion')
        .call();
    await signOut();
  }
}
