import '../../../../core/widgets/workspace_design.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'dart:math';
import 'dart:convert';
import '../../../../core/router/workspace_session.dart';
import '../../../../core/services/whatsapp_service.dart';
import '../../../../data/models/member_model.dart';
import '../../../../data/repositories/member_repository.dart';

class AddEditMemberScreen extends ConsumerStatefulWidget {
  const AddEditMemberScreen({super.key, this.existing});

  final MemberModel? existing;

  @override
  ConsumerState<AddEditMemberScreen> createState() =>
      _AddEditMemberScreenState();
}

class _AddEditMemberScreenState extends ConsumerState<AddEditMemberScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _emailCtrl;
  bool _sendWelcomeWhatsApp = false;
  bool _saving = false;
  late bool _reminders;

  @override
  void initState() {
    super.initState();
    _reminders = widget.existing?.whatsappReminders ?? false;
    _nameCtrl = TextEditingController(text: widget.existing?.fullName ?? '');
    _phoneCtrl = TextEditingController(text: widget.existing?.phone ?? '');
    _emailCtrl = TextEditingController(text: widget.existing?.email ?? '');
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _emailCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final tenantId = ref.read(workspaceSessionProvider).tenantId!;
      final id =
          widget.existing?.id ?? 'mem_${DateTime.now().millisecondsSinceEpoch}';
      final now = DateTime.now();
      final member = MemberModel(
        id: id,
        tenantId: tenantId,
        fullName: _nameCtrl.text.trim(),
        phone: _phoneCtrl.text.trim(),
        email: _emailCtrl.text.trim(),
        planId: widget.existing?.planId ?? 'monthly_standard',
        planName: widget.existing?.planName ?? 'Monthly Standard',
        status: widget.existing?.status ?? 'active',
        startDate: widget.existing?.startDate ?? now,
        expiryDate:
            widget.existing?.expiryDate ?? now.add(const Duration(days: 30)),
        whatsappReminders: _reminders,
        qrToken: widget.existing?.qrToken ??
            base64UrlEncode(
                List<int>.generate(24, (_) => Random.secure().nextInt(256))),
      );

      await ref.read(memberRepositoryProvider).upsertMember(member);

      if (_sendWelcomeWhatsApp && widget.existing == null) {
        try {
          await ref.read(whatsappServiceProvider).sendTemplateMessage(
            tenantId: tenantId,
            recipientPhone: member.phone,
            templateName: 'gym_welcome',
            bodyParams: [member.fullName, member.planName],
          );
        } catch (_) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                content:
                    Text('Member saved. WhatsApp welcome could not be sent.')));
          }
        }
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${member.fullName} saved')),
        );
        context.pop();
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Unable to save member. Please retry.')));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.existing != null;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    return Scaffold(
      appBar: WorkspaceHeader(
          title: isEdit ? 'Edit member' : 'Add member',
          group: 'Membership',
          subtitle: widget.existing?.fullName ?? 'New membership record'),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.person_outline, color: cs.primary),
                        const SizedBox(width: 8),
                        Text('Member Details', style: tt.titleMedium),
                      ],
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _nameCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Full Name',
                        prefixIcon: Icon(Icons.badge_outlined),
                      ),
                      validator: (v) =>
                          (v == null || v.isEmpty) ? 'Required' : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _phoneCtrl,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(
                        labelText: 'WhatsApp Phone (+971...)',
                        prefixIcon: Icon(Icons.phone_outlined),
                      ),
                      validator: (v) =>
                          (v == null || v.isEmpty) ? 'Required' : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _emailCtrl,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(
                        labelText: 'Email (optional)',
                        prefixIcon: Icon(Icons.email_outlined),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            SwitchListTile(
                value: _reminders,
                onChanged: (value) => setState(() => _reminders = value),
                title:
                    const Text('Member agreed to WhatsApp expiry reminders')),
            if (!isEdit)
              Card(
                child: SwitchListTile(
                  value: _sendWelcomeWhatsApp,
                  onChanged: (v) => setState(() => _sendWelcomeWhatsApp = v),
                  secondary: Icon(Icons.chat_outlined, color: cs.primary),
                  title: const Text('Send WhatsApp Welcome'),
                  subtitle: const Text(
                    'Send a welcome message to this member',
                  ),
                ),
              ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: _saving ? null : _save,
              icon: _saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Icon(
                      isEdit ? Icons.save_outlined : Icons.person_add_outlined,
                      size: 18,
                    ),
              label: Text(
                _saving
                    ? 'Saving...'
                    : (isEdit ? 'Save Changes' : 'Create Member'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
