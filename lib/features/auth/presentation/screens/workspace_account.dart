import '../../../../core/widgets/privacy_policy_link.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/router/workspace_session.dart';
import '../../../../data/repositories/auth_repository.dart';

class WorkspaceAccount extends ConsumerWidget {
  const WorkspaceAccount({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(workspaceSessionProvider);
    return Scaffold(
        appBar: AppBar(title: const Text('GymFlow account')),
        body: ListView(padding: const EdgeInsets.all(20), children: [
          Text(session.error != null
              ? 'Unable to load your gym. Check your connection and sign in again.'
              : session.tenantId == null
                  ? 'Create a gym or accept an invitation from your gym owner.'
                  : session.role == 'suspended'
                      ? 'Your branch access is suspended. Contact your gym owner.'
                      : session.active
                          ? 'Your gym account'
                          : 'Gym access is paused. Contact the gym owner.'),
          if (session.role == 'owner')
            ListTile(
                title: const Text('My branches'),
                subtitle: Text(session.tenantId ?? ''),
                leading: const Icon(Icons.storefront),
                onTap: () => context.push('/branches')),
          if (session.tenantId == null) ...[
            TextButton(
                onPressed: () => context.go('/onboarding'),
                child: const Text('Create gym')),
            TextButton(
                onPressed: () => context.go('/join'),
                child: const Text('Accept invitation')),
          ],
          if (session.tenantId != null &&
              session.active &&
              session.role != 'suspended')
            TextButton(
                onPressed: () => context.go('/overview'),
                child: const Text('Open gym')),
          TextButton(
              onPressed: () => context.push('/designs'),
              child: const Text('Explore GymFlow designs')),
          if (session.active &&
              ['owner', 'staff', 'member'].contains(session.role))
            TextButton(
                onPressed: () => context.push('/agreements'),
                child: const Text('Gym agreements and preferences')),
          if (session.active && session.role == 'member')
            TextButton(
                onPressed: () => context.push('/guests'),
                child: const Text('Guest passes and referrals')),
          if (session.active &&
              session.role == 'member' &&
              session.memberId != null)
            TextButton(
                onPressed: () =>
                    context.push('/membership-pause/${session.memberId}'),
                child: const Text('My membership pauses')),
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
          'branch': ref.read(workspaceSessionProvider).tenantId,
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
        appBar: AppBar(
            title: Text(widget.issue ? 'Invite to gym' : 'Join your gym')),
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
