class TrialLead {
  final String id, name, interest, stage, owner;
  final DateTime? followUp;
  const TrialLead(
      this.id, this.name, this.interest, this.stage, this.owner, this.followUp);
}

class GuestPass {
  final String code, name;
  final DateTime expiry;
  final bool used;
  const GuestPass(this.code, this.name, this.expiry, this.used);
}

abstract interface class DeskRepository {
  Stream<List<TrialLead>> leads(String gym);
  Future<void> record(String gym, String name, String interest, String owner,
      DateTime followUp);
  Future<void> progress(String gym, TrialLead current, String stage,
      String owner, DateTime followUp);
  Stream<List<GuestPass>> passes(String gym, String member);
  Future<void> invite(String gym, String member, String name);
  Future<void> redeem(String gym, String code, String staff, bool createLead);
}
