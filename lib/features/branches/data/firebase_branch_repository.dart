import 'package:cloud_functions/cloud_functions.dart';
import '../domain/branch_repository.dart';

class FirebaseBranchRepository implements BranchRepository {
  final FirebaseFunctions functions;
  FirebaseBranchRepository(this.functions);
  @override
  Future<List<GymBranch>> owned() async {
    final r = await functions.httpsCallable('listGymBranches').call();
    return [
      for (final row in r.data as List)
        GymBranch(row['id'], row['name'], row['status'],
            DateTime.fromMillisecondsSinceEpoch(row['until']))
    ];
  }

  @override
  Future<void> select(String id) async {
    await functions
        .httpsCallable('changeGymBranch')
        .call({'action': 'switch', 'branch': id});
  }

  @override
  Future<void> create(String id, String name, String requestId) async {
    await functions.httpsCallable('changeGymBranch').call({
      'action': 'create',
      'branch': id,
      'name': name,
      'requestId': requestId
    });
  }
}
