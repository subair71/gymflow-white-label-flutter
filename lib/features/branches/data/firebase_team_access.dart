import 'package:cloud_functions/cloud_functions.dart';
import '../domain/team_access.dart';

class FirebaseTeamAccess implements TeamAccessRepository {
  final FirebaseFunctions functions;
  FirebaseTeamAccess(this.functions);
  @override
  Future<List<TeamAccess>> list(String gym) async {
    final res = await functions
        .httpsCallable('branchTeam')
        .call({'action': 'list', 'branch': gym});
    return [
      for (final d in res.data as List)
        TeamAccess(d['id'], d['name'], d['role'])
    ]..sort((a, b) => a.name.compareTo(b.name));
  }

  @override
  Future<void> change(String gym, TeamAccess user, String role) async {
    await functions.httpsCallable('branchTeam').call({
      'action': 'change',
      'branch': gym,
      'user': user.id,
      'previous': user.role,
      'role': role
    });
  }
}
