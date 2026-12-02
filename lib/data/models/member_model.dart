class MemberModel {
  const MemberModel({
    required this.id,
    required this.tenantId,
    required this.fullName,
    required this.phone,
    required this.email,
    required this.planId,
    required this.planName,
    required this.status,
    required this.startDate,
    required this.expiryDate,
    required this.qrToken,
    this.whatsappReminders = false,
  });

  final String id;
  final String tenantId;
  final String fullName;
  final String phone;
  final String email;
  final String planId;
  final String planName;
  final String status; // active | expiring | expired | frozen
  final DateTime startDate;
  final DateTime expiryDate;
  final String qrToken;
  final bool whatsappReminders;

  bool get isAccessAllowed =>
      (status == 'active' || status == 'expiring') &&
      expiryDate.isAfter(DateTime.now());

  Map<String, dynamic> toJson() => {
        'id': id,
        'tenantId': tenantId,
        'fullName': fullName,
        'phone': phone,
        'email': email,
        'planId': planId,
        'planName': planName,
        'status': status,
        'startDate': startDate.toIso8601String(),
        'expiryDate': expiryDate.toIso8601String(),
        'qrToken': qrToken,
        'whatsappReminders': whatsappReminders,
      };

  factory MemberModel.fromJson(Map<String, dynamic> json) => MemberModel(
        id: json['id'] as String,
        tenantId: json['tenantId'] as String,
        fullName: json['fullName'] as String? ?? '',
        phone: json['phone'] as String? ?? '',
        email: json['email'] as String? ?? '',
        planId: json['planId'] as String? ?? '',
        planName: json['planName'] as String? ?? '',
        status: json['status'] as String? ?? 'active',
        startDate: DateTime.parse(json['startDate'] as String),
        expiryDate: DateTime.parse(json['expiryDate'] as String),
        whatsappReminders: json['whatsappReminders'] == true,
        qrToken: json['qrToken'] as String? ?? '',
      );
}
