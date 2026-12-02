import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../config/tenant_brand_config.dart';
import '../cache/local_cache_service.dart';
import '../cache/sync_queue_service.dart';

final workspaceSessionProvider =
    ChangeNotifierProvider<WorkspaceSession>((ref) => WorkspaceSession(ref));

class WorkspaceSession extends ChangeNotifier {
  WorkspaceSession(this.ref) {
    _auth = FirebaseAuth.instance.authStateChanges().listen(_userChanged);
  }
  final Ref ref;
  late final StreamSubscription<User?> _auth;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _profile, _tenant;
  Timer? _expiry;
  bool loading = true;
  String? uid, tenantId, role, memberId, error;
  DateTime? until;
  String? billingCustomer;
  int billingSlot = 1;
  bool get active => until?.isAfter(DateTime.now()) == true;

  void _userChanged(User? user) {
    _profile?.cancel();
    _tenant?.cancel();
    _expiry?.cancel();
    uid = user?.uid;
    tenantId = role = memberId = error = null;
    until = null;
    billingCustomer = null;
    billingSlot = 1;
    loading = user != null;
    ref.read(tenantBrandProvider.notifier).switchTenant(
        TenantBrandConfig.fromJson({'gymName': 'GymFlow', 'tenantId': ''}));
    notifyListeners();
    if (user == null) return;
    _profile = FirebaseFirestore.instance
        .doc('users/${user.uid}')
        .snapshots()
        .listen((doc) {
      if (uid != user.uid) return;
      final data = doc.data();
      _tenant?.cancel();
      _expiry?.cancel();
      until = null;
      error = null;
      tenantId = data?['tenantId'] as String?;
      role = data?['role'] as String?;
      memberId = data?['memberId'] as String? ?? user.uid;
      final id = tenantId;
      loading = id != null;
      notifyListeners();
      if (id == null) return;
      _tenant = FirebaseFirestore.instance
          .doc('tenants/$id')
          .snapshots()
          .listen((gym) {
        if (uid != user.uid || tenantId != id) return;
        final brand = gym.data();
        if (brand == null) {
          _failed('Gym unavailable');
          return;
        }
        error = null;
        billingSlot = (brand['billingSlot'] as int?) ?? 1;
        billingCustomer = (brand['billingCustomer'] as String?) ?? id;
        until = (brand['accessUntil'] as Timestamp?)?.toDate();
        final config = TenantBrandConfig.fromJson({...brand, 'tenantId': id});
        ref.read(tenantBrandProvider.notifier).switchTenant(config);

        _expiry?.cancel();
        if (active) {
          _expiry = Timer(until!.difference(DateTime.now()), notifyListeners);
          unawaited(LocalCacheService.instance.setActiveTenantId(id).then((_) {
            if (uid == user.uid && tenantId == id && active) {
              ref.read(syncQueueServiceProvider).startListening();
            }
          }));
        }
        loading = false;
        notifyListeners();
      }, onError: (Object e) {
        if (uid == user.uid && tenantId == id) _failed(e);
      });
    }, onError: (Object e) {
      if (uid == user.uid) _failed(e);
    });
  }

  void _failed(Object problem) {
    error = problem.toString();
    until = null;
    loading = false;
    notifyListeners();
  }

  String? redirect(String path) {
    // The catalogue uses bundled fixtures and never opens tenant documents.
    if (path == '/designs' || path.startsWith('/designs/')) return null;
    if (path == '/branches' && uid != null && role == 'owner') return null;
    if (loading) {
      return ['/loading', '/join', '/onboarding'].contains(path)
          ? null
          : '/loading';
    }
    final registration = ['/login', '/join', '/onboarding'].contains(path);
    if (uid == null) return registration ? null : '/login';
    if (error != null) return path == '/account' ? null : '/account';
    if (tenantId == null) {
      return ['/account', '/join', '/onboarding'].contains(path)
          ? null
          : '/account';
    }
    if (path == '/account') return null;
    if (role == 'suspended') return '/account';
    if (!active) {
      final dest = role == 'owner' ? '/subscribe' : '/account';
      return path == dest ? null : dest;
    }
    if (path == '/guests' && ['owner', 'staff', 'member'].contains(role)) {
      return null;
    }
    if (path == '/leads' && ['owner', 'staff'].contains(role)) return null;
    if (path == '/personal-training' &&
        ['owner', 'staff', 'trainer', 'member'].contains(role)) {
      return null;
    }
    if (path == '/agreements' && ['owner', 'staff', 'member'].contains(role)) {
      return null;
    }
    if (path == '/activity-log' && role == 'owner') return null;
    if (path.startsWith('/membership-pause/') &&
        (['owner', 'staff'].contains(role) ||
            (role == 'member' && path == '/membership-pause/$memberId'))) {
      return null;
    }
    if (path.startsWith('/families/') && ['owner', 'staff'].contains(role)) {
      return null;
    }
    if (path == '/team-access' && role == 'owner') return null;
    if (path == '/performance' && role == 'owner') return null;
    if (path == '/coaching' && ['trainer', 'member'].contains(role)) {
      return null;
    }
    if (path.startsWith('/coaching/') && ['trainer', 'owner'].contains(role)) {
      return null;
    }
    if (role == 'member') {
      if (path == '/workout' || path == '/challenge') return null;
      return ['/member-portal', '/classes', '/training', '/rest'].contains(path)
          ? null
          : '/member-portal';
    }
    if (role == 'trainer') {
      return path == '/classes' ||
              path == '/members' ||
              path.startsWith('/members/') && path != '/members/new' ||
              path == '/member/pass'
          ? null
          : '/members';
    }
    if (!['owner', 'staff'].contains(role)) return '/account';
    if (role != 'owner' &&
        ['/settings', '/subscribe', '/invite', '/staff'].contains(path)) {
      return '/account';
    }
    const deskRoutes = [
      '/retail',
      '/entry-kiosk',
      '/occupancy',
      '/membership-plans',
      '/facilities',
      '/maintenance',
      '/classes',
      '/overview',
      '/members',
      '/check-in/scanner',
      '/plans',
      '/member/pass',
      '/payments/new',
      '/settings',
      '/subscribe',
      '/invite'
    ];
    if (!deskRoutes.contains(path) && !path.startsWith('/members/')) {
      return '/overview';
    }
    return null;
  }

  @override
  void dispose() {
    _auth.cancel();
    _profile?.cancel();
    _tenant?.cancel();
    _expiry?.cancel();
    super.dispose();
  }
}
