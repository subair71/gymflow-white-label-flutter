import '../../../core/router/workspace_session.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/firebase_retail_repository.dart';
import '../domain/retail_repository.dart';

final retailRepoProvider = Provider<RetailRepository>((ref) =>
    FirebaseRetailRepository(
        FirebaseFirestore.instance,
        FirebaseFunctions.instance,
        ref.watch(workspaceSessionProvider.select((s) => s.tenantId))));
final retailStock = StreamProvider.autoDispose.family<List<RetailItem>, String>(
    (ref, g) => ref.watch(retailRepoProvider).stock(g));
final retailReceipts = StreamProvider.autoDispose.family<List<Receipt>, String>(
    (ref, g) => ref.watch(retailRepoProvider).receipts(g));
