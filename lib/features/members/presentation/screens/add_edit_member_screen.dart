import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/cache/local_cache_service.dart';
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
  bool _sendWelcomeWhatsApp = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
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
    final tenantId = LocalCacheService.instance.activeTenantId ?? 'default';
    final id = widget.existing?.id ??
        DateTime.now().millisecondsSinceEpoch.toString();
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
      qrToken: widget.existing?.qrToken ?? 'GF-$tenantId-$id',
    );

    await ref.read(memberRepositoryProvider).upsertMember(member);
    if (_sendWelcomeWhatsApp && widget.existing == null) {
      await ref.read(whatsappServiceProvider).sendTemplateMessage(
        tenantId: tenantId,
        recipientPhone: member.phone,
        templateName: 'gymflow_member_welcome',
        bodyParams: [member.fullName, member.planName, member.qrToken],
      );
    }
    if (!mounted) return;
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.existing != null;
    return Scaffold(
      appBar: AppBar(title: Text(isEdit ? 'Edit Member' : 'Add Member')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _nameCtrl,
                decoration: const InputDecoration(labelText: 'Full Name'),
                validator: (v) => (v == null || v.isEmpty) ? 'Required' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _phoneCtrl,
                decoration: const InputDecoration(
                  labelText: 'WhatsApp Phone (E.164, e.g. +971501234567)',
                ),
                validator: (v) => (v == null || v.isEmpty) ? 'Required' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _emailCtrl,
                decoration: const InputDecoration(labelText: 'Email'),
              ),
              if (!isEdit) ...[
                const SizedBox(height: 12),
                SwitchListTile(
                  value: _sendWelcomeWhatsApp,
                  onChanged: (v) => setState(() => _sendWelcomeWhatsApp = v),
                  title: const Text('Send Welcome & QR Pass via WhatsApp'),
                ),
              ],
              const SizedBox(height: 20),
              FilledButton(
                onPressed: _saving ? null : _save,
                child: Text(_saving ? 'Saving...' : 'Save Member'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
