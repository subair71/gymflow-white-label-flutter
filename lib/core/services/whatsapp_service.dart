import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

final whatsappServiceProvider = Provider<WhatsAppService>((ref) {
  return WhatsAppService(functions: FirebaseFunctions.instance);
});

class WhatsAppService {
  WhatsAppService({required FirebaseFunctions functions})
      : _functions = functions;

  final FirebaseFunctions _functions;

  Future<bool> sendTemplateMessage({
    required String tenantId,
    required String recipientPhone,
    required String templateName,
    required List<String> bodyParams,
  }) async {
    final callable = _functions.httpsCallable('sendWhatsAppTemplate');
    final result = await callable.call<Map<String, dynamic>>({
      'tenantId': tenantId,
      'to': recipientPhone,
      'templateName': templateName,
      'bodyParams': bodyParams,
    });
    return result.data['success'] == true;
  }

  Future<void> openWhatsAppChatFallback({
    required String phoneE164,
    required String message,
  }) async {
    final cleanPhone = phoneE164.replaceAll(RegExp(r'[^0-9]'), '');
    final uri = Uri.parse(
      'https://wa.me/$cleanPhone?text=${Uri.encodeComponent(message)}',
    );
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }
}
