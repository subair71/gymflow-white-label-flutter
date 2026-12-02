import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/firestore_desk_repository.dart';
import '../domain/desk_repository.dart';

final deskRepositoryProvider = Provider<DeskRepository>(
    (ref) => FirestoreDeskRepository(FirebaseFirestore.instance));
final deskLeads = StreamProvider.autoDispose.family<List<TrialLead>, String>(
    (ref, gym) => ref.watch(deskRepositoryProvider).leads(gym));
final guestPasses = StreamProvider.autoDispose
    .family<List<GuestPass>, ({String gym, String member})>(
        (ref, k) => ref.watch(deskRepositoryProvider).passes(k.gym, k.member));
