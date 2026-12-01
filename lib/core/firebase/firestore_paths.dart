class FirestorePaths {
  static String user(String uid) => 'users/$uid';
  static String tenant(String tenantId) => 'tenants/$tenantId';
  static String members(String tenantId) => 'tenants/$tenantId/members';
  static String member(String tenantId, String memberId) =>
      'tenants/$tenantId/members/$memberId';
  static String plans(String tenantId) => 'tenants/$tenantId/plans';
  static String attendance(String tenantId) => 'tenants/$tenantId/attendance';
  static String payments(String tenantId) => 'tenants/$tenantId/payments';
  static String enquiries(String tenantId) => 'tenants/$tenantId/enquiries';
  static String whatsappLogs(String tenantId) =>
      'tenants/$tenantId/whatsapp_logs';
}
