class ChallengeScore {
  final String alias;
  final int days;
  const ChallengeScore(this.alias, this.days);
}

abstract interface class ChallengeRepository {
  Stream<List<ChallengeScore>> scores(String gym, String week);
  Stream<ChallengeScore?> own(String gym, String member, String week);
  Future<void> join(String alias);
  Future<void> leave();
}

String challengeWeek(DateTime now) {
  final utc = now.toUtc(),
      monday = DateTime.utc(
          now.toUtc().year, utc.month, utc.day - (utc.weekday - 1));
  return monday.toIso8601String().substring(0, 10);
}
