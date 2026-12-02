class ClientPlan {
  final String memberId, coachUid, name;
  final List<String> exercises;
  const ClientPlan(this.memberId, this.coachUid, this.name, this.exercises);
}

class CoachingMessage {
  final String sender, text;
  const CoachingMessage(this.sender, this.text);
}

abstract interface class CoachingRepository {
  Stream<List<ClientPlan>> watchClients(String gym, String coach);
  Stream<ClientPlan?> watchPlan(String gym, String member);
  Future<void> assign(String gym, String member, String coach);
  Future<void> publish(
      String gym, String member, String title, List<String> exercises);
  Stream<List<CoachingMessage>> messages(String gym, String member);
  Future<void> send(String gym, String member, String sender, String text);
}

class CoachAssessment {
  final String movement, observation;
  final DateTime recorded, review;
  const CoachAssessment(
      this.movement, this.observation, this.recorded, this.review);
}

abstract interface class AssessmentRepository {
  Stream<List<CoachAssessment>> watch(String gym, String member);
  Future<void> record(String gym, String member, String coach, String movement,
      String observation, DateTime review);
}
