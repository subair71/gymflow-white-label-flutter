class TeamAccess {
  final String id, name, role;
  const TeamAccess(this.id, this.name, this.role);
}

abstract interface class TeamAccessRepository {
  Future<List<TeamAccess>> list(String gym);
  Future<void> change(String gym, TeamAccess user, String role);
}
