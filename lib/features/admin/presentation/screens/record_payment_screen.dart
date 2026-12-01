import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/cache/local_cache_service.dart';
import '../../../../data/repositories/payment_repository.dart';

class RecordPaymentScreen extends ConsumerStatefulWidget {
  const RecordPaymentScreen({
    super.key,
    required this.memberId,
    required this.memberName,
    required this.memberPhone,
  });

  final String memberId;
  final String memberName;
  final String memberPhone;

  @override
  ConsumerState<RecordPaymentScreen> createState() =>
      _RecordPaymentScreenState();
}

class _RecordPaymentScreenState extends ConsumerState<RecordPaymentScreen> {
  final _amountCtrl = TextEditingController(text: '299');
  String _method = 'card';
  bool _sendReceipt = true;
  bool _submitting = false;

  @override
  void dispose() {
    _amountCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _submitting = true);
    final tenantId = LocalCacheService.instance.activeTenantId ?? 'default';
    await ref.read(paymentRepositoryProvider).recordPaymentAndExtendMember(
          tenantId: tenantId,
          memberId: widget.memberId,
          memberName: widget.memberName,
          memberPhone: widget.memberPhone,
          planId: 'monthly_standard',
          planName: 'Monthly Standard',
          amount: double.tryParse(_amountCtrl.text) ?? 0,
          currency: 'AED',
          method: _method,
          durationDays: 30,
          sendWhatsAppReceipt: _sendReceipt,
        );
    if (!mounted) return;
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Record Payment')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Member: ${widget.memberName}'),
            const SizedBox(height: 16),
            TextField(
              controller: _amountCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Amount (AED)'),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: _method,
              decoration: const InputDecoration(labelText: 'Payment Method'),
              items: const [
                DropdownMenuItem(value: 'card', child: Text('Card')),
                DropdownMenuItem(value: 'cash', child: Text('Cash')),
                DropdownMenuItem(value: 'upi', child: Text('UPI / Instant')),
                DropdownMenuItem(value: 'online', child: Text('Online Link')),
              ],
              onChanged: (v) => setState(() => _method = v ?? 'card'),
            ),
            const SizedBox(height: 12),
            SwitchListTile(
              value: _sendReceipt,
              onChanged: (v) => setState(() => _sendReceipt = v),
              title: const Text('Auto-send WhatsApp Receipt'),
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: _submitting ? null : _submit,
              child: Text(_submitting ? 'Recording...' : 'Confirm & Renew'),
            ),
          ],
        ),
      ),
    );
  }
}
