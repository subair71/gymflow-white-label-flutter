class MessagePreferences {
  final bool bookings, training, marketing;
  final int quietStart, quietEnd;
  const MessagePreferences(
      {this.bookings = true,
      this.training = true,
      this.marketing = false,
      this.quietStart = 21,
      this.quietEnd = 7});
}

class GymAgreement {
  final String id, title, text, version;
  const GymAgreement(this.id, this.title, this.text, this.version);
}

abstract interface class MemberServices {
  Stream<MessagePreferences> preferences(String gym, String member);
  Future<void> savePreferences(
      String gym, String member, MessagePreferences value);
  Stream<List<GymAgreement>> agreements(String gym);
  Stream<Set<String>> accepted(String gym, String member);
  Future<void> publish(String gym, String title, String text, String version);
  Future<void> sign(
      String gym, String member, GymAgreement agreement, String signature);
}
