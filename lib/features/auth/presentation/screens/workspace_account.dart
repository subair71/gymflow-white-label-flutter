import '../../../../core/widgets/workspace_design.dart';
import '../../../../core/config/tenant_brand_config.dart';
import '../../../../core/widgets/privacy_policy_link.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/router/workspace_session.dart';
import '../../../../data/repositories/auth_repository.dart';

class WorkspaceAccount extends ConsumerWidget {
  const WorkspaceAccount({super.key, this.settings = false});
  final bool settings;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(workspaceSessionProvider);
    final brand = ref.watch(tenantBrandProvider);
    if (!settings) {
      return Scaffold(
          appBar: const WorkspaceHeader(
              title: 'Your workspaces',
              group: 'Account & setup',
              subtitle: 'Account and branch access'),
          body: ListView(padding: const EdgeInsets.all(18), children: [
            if (session.error != null)
              const Text('Unable to load your gym. Check your connection.'),
            if (session.tenantId != null) ...[
              Text('Choose a branch',
                  style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 12),
              Card(
                  child: ListTile(
                      leading: CircleAvatar(child: Text(brand.memberIdPrefix)),
                      title: Text(brand.branchName),
                      subtitle: Text(brand.gymName),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: session.active
                          ? () => context.go('/overview')
                          : null)),
              if (!session.active) const Text('Gym access is paused.'),
              if (session.active && session.role == 'owner')
                ListTile(
                    title: const Text('Gym settings'),
                    onTap: () => context.push('/settings')),
              if (session.active && session.role == 'owner')
                ListTile(
                    title: const Text('Operations previews'),
                    subtitle: const Text('Explore proposed screens'),
                    onTap: () => context.push('/operations-preview')),
            ] else ...[
              FilledButton(
                  onPressed: () => context.go('/onboarding'),
                  child: const Text('Create gym')),
              OutlinedButton(
                  onPressed: () => context.go('/join'),
                  child: const Text('Accept invitation')),
            ],
            const SizedBox(height: 18),
            Card(
                child: ListTile(
                    title: const Text('Account settings'),
                    subtitle: const Text('Privacy and access'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.push('/account/settings'))),
          ]));
    }
    return Scaffold(
        appBar: const WorkspaceHeader(
            title: 'Account settings',
            group: 'Account & setup',
            subtitle: 'Privacy and access'),
        body: ListView(padding: const EdgeInsets.all(20), children: [
          if (session.role == 'owner' && session.tenantId != null)
            Card(
                child: ListTile(
                    title: const Text('GymFlow Pro'),
                    subtitle: const Text('Billing and subscription'),
                    trailing: const Text('Manage'),
                    onTap: () => context.push('/subscribe'))),
          const PrivacyPolicyLink(),
          TextButton(
              onPressed: () => ref.read(authRepositoryProvider).signOut(),
              child: const Text('Sign out')),
          TextButton(
              onPressed: () async {
                final confirmed = await showDialog<bool>(
                    context: context,
                    builder: (c) => AlertDialog(
                            title: const Text('Request account deletion?'),
                            content: const Text(
                                'Your account and associated personal data will be submitted for deletion. Manage your Play subscription separately.'),
                            actions: [
                              TextButton(
                                  onPressed: () => Navigator.pop(c, false),
                                  child: const Text('Cancel')),
                              TextButton(
                                  onPressed: () => Navigator.pop(c, true),
                                  child: const Text('Submit request'))
                            ]));
                if (confirmed == true && context.mounted) {
                  try {
                    await ref.read(authRepositoryProvider).deleteAccount();
                  } catch (_) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                          content: Text(
                              'Request could not be sent. Please try again.')));
                    }
                  }
                }
              },
              child: const Text('Request account deletion')),
        ]));
  }
}

class GymInvitationScreen extends ConsumerStatefulWidget {
  const GymInvitationScreen({super.key, this.issue = false, this.memberId});
  final bool issue;
  final String? memberId;
  @override
  ConsumerState<GymInvitationScreen> createState() => _GymInvitationState();
}

class _GymInvitationState extends ConsumerState<GymInvitationScreen> {
  final email = TextEditingController(),
      password = TextEditingController(),
      invite = TextEditingController();
  String role = 'staff', message = '', issued = '';
  bool busy = false;
  @override
  void dispose() {
    email.dispose();
    password.dispose();
    invite.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    setState(() {
      busy = true;
      message = '';
      issued = '';
    });
    try {
      if (widget.issue) {
        final result = await FirebaseFunctions.instance
            .httpsCallable('createGymInvite')
            .call({
          'role': widget.memberId == null ? role : 'member',
          'memberId': widget.memberId
        });
        if (mounted) setState(() => issued = result.data['code'] as String);
      } else {
        if (ref.read(workspaceSessionProvider).uid == null) {
          await ref
              .read(authRepositoryProvider)
              .authenticateForRegistration(email.text, password.text);
        }
        await FirebaseFunctions.instance
            .httpsCallable('acceptGymInvite')
            .call({'code': invite.text});
        if (mounted) context.go('/overview');
      }
    } catch (e) {
      if (mounted) setState(() => message = e.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final signedIn = ref.watch(workspaceSessionProvider).uid != null;
    return Scaffold(
        appBar: WorkspaceHeader(
            title: widget.issue ? 'Invite to gym' : 'Accept invitation',
            group: 'Account & setup',
            subtitle: widget.issue ? 'Owner tools' : 'Join an existing gym'),
        body: ListView(padding: const EdgeInsets.all(20), children: [
          if (widget.issue && widget.memberId == null)
            DropdownButton<String>(
                value: role,
                items: const [
                  DropdownMenuItem(value: 'staff', child: Text('Staff')),
                  DropdownMenuItem(value: 'trainer', child: Text('Trainer'))
                ],
                onChanged: (v) => setState(() => role = v!)),
          if (!widget.issue) ...[
            if (!signedIn) ...[
              TextField(
                  controller: email,
                  decoration: const InputDecoration(labelText: 'Email')),
              TextField(
                  controller: password,
                  obscureText: true,
                  decoration: const InputDecoration(labelText: 'Password'))
            ],
            TextField(
                controller: invite,
                decoration:
                    const InputDecoration(labelText: 'Invitation code')),
          ],
          FilledButton(
              onPressed: busy ? null : submit,
              child: Text(widget.issue
                  ? 'Create single-use invitation'
                  : 'Accept invitation')),
          if (issued.isNotEmpty) ...[
            const Text(
                'Share privately with the intended recipient. Valid for 24 hours.'),
            SelectableText(issued),
            TextButton(
                onPressed: () => Clipboard.setData(ClipboardData(text: issued)),
                child: const Text('Copy invitation'))
          ],
          if (message.isNotEmpty) Text(message),
        ]));
  }
}
