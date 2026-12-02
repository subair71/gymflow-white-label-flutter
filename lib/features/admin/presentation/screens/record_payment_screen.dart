import '../../../memberships/domain/membership_plan.dart';
import '../../../memberships/data/firestore_membership_plans.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/workspace_session.dart';
import '../../../../core/config/tenant_brand_config.dart';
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
  final _amountCtrl = TextEditingController();
  String _method = 'card';
  MembershipPlan selectedPlan = MembershipPlan.standard;
  bool _sendReceipt = false;
  bool _submitting = false;

  @override
  void dispose() {
    _amountCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final amount = double.tryParse(_amountCtrl.text.trim()) ?? 0;
    if (!amount.isFinite || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Enter a positive amount.')));
      return;
    }
    setState(() => _submitting = true);
    try {
      final tenantId = ref.read(workspaceSessionProvider).tenantId!;
      final brand = ref.read(tenantBrandProvider);
      final invoice = await ref
          .read(paymentRepositoryProvider)
          .recordPaymentAndExtendMember(
            tenantId: tenantId,
            memberId: widget.memberId,
            memberName: widget.memberName,
            memberPhone: widget.memberPhone,
            planId: selectedPlan.id,
            planName: selectedPlan.name,
            amount: amount,
            currency: brand.currencySymbol.trim(),
            method: _method,
            durationDays: selectedPlan.days,
            sendWhatsAppReceipt: _sendReceipt,
          );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text(invoice.pending
                  ? 'Saved on this device. Invoice ${invoice.id} will sync when online.'
                  : 'Payment recorded · Invoice ${invoice.id}')),
        );
        context.pop();
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text(
                'Payment could not be recorded. Check the connection and retry.')));
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final brand = ref.watch(tenantBrandProvider);
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    const presets = ['199', '299', '499', '999'];
    const methods = [
      ('card', 'Card', Icons.credit_card_outlined),
      ('upi', 'UPI', Icons.qr_code_2_outlined),
      ('cash', 'Cash', Icons.payments_outlined),
      ('bank', 'Bank', Icons.account_balance_outlined),
    ];

    final initials = widget.memberName
        .trim()
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .take(2)
        .map((w) => w[0].toUpperCase())
        .join();

    return Scaffold(
      appBar: AppBar(title: const Text('Record Payment')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: cs.primary.withValues(alpha: 0.14),
                foregroundColor: cs.primary,
                child: Text(
                  initials.isEmpty ? 'M' : initials,
                  style: tt.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
              title: Text(widget.memberName, style: tt.titleMedium),
              subtitle: Text(widget.memberPhone),
            ),
          ),
          const SizedBox(height: 12),
          ref.watch(availablePlansProvider).when(
              loading: () => const LinearProgressIndicator(),
              error: (_, __) => const Text(
                  'Plan catalogue unavailable. Monthly Standard can still be recorded.'),
              data: (plans) => DropdownButtonFormField<String>(
                    initialValue: plans.any((p) => p.id == selectedPlan.id)
                        ? selectedPlan.id
                        : MembershipPlan.standard.id,
                    decoration:
                        const InputDecoration(labelText: 'Membership plan'),
                    items: [
                      for (final plan in plans)
                        DropdownMenuItem(
                            value: plan.id,
                            child: Text('${plan.name} · ${plan.days} days'))
                    ],
                    onChanged: _submitting
                        ? null
                        : (id) {
                            final plan = plans.firstWhere((p) => p.id == id);
                            setState(() => selectedPlan = plan);
                            if (plan.price != null) {
                              _amountCtrl.text = plan.price!.toStringAsFixed(2);
                            }
                          },
                  )),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Amount (${brand.currencySymbol.trim()})',
                      style: tt.titleMedium),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _amountCtrl,
                    keyboardType: TextInputType.number,
                    style: tt.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                    decoration: InputDecoration(
                      prefixText: brand.currencySymbol,
                      hintText: '0.00',
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: presets
                        .map(
                          (p) => ActionChip(
                            label: Text('${brand.currencySymbol}$p'),
                            onPressed: () =>
                                setState(() => _amountCtrl.text = p),
                          ),
                        )
                        .toList(),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Payment Method', style: tt.titleMedium),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: methods
                        .map(
                          (m) => ChoiceChip(
                            avatar: Icon(m.$3, size: 16),
                            label: Text(m.$2),
                            selected: _method == m.$1,
                            onSelected: (_) => setState(() => _method = m.$1),
                          ),
                        )
                        .toList(),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: SwitchListTile(
              value: _sendReceipt,
              onChanged: (v) => setState(() => _sendReceipt = v),
              secondary: Icon(Icons.receipt_long_outlined, color: cs.primary),
              title: const Text('Send WhatsApp Receipt'),
              subtitle: const Text(
                'Send an invoice confirmation for this payment',
              ),
            ),
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: _submitting ? null : _submit,
            icon: _submitting
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.check_circle_outline, size: 18),
            label: Text(_submitting
                ? 'Processing...'
                : 'Confirm & Extend (+${selectedPlan.days}d)'),
          ),
        ],
      ),
    );
  }
}
