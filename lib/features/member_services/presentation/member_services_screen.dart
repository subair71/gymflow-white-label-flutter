import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/router/workspace_session.dart';
import '../domain/member_services.dart';
import '../data/firestore_member_services.dart';

typedef MemberKey = ({String gym, String member});
final memberServicesProvider = Provider<MemberServices>(
    (ref) => FirestoreMemberServices(FirebaseFirestore.instance));
final preferenceStream = StreamProvider.autoDispose
    .family<MessagePreferences, MemberKey>((ref, k) =>
        ref.watch(memberServicesProvider).preferences(k.gym, k.member));
final agreementStream = StreamProvider.autoDispose
    .family<List<GymAgreement>, String>(
        (ref, g) => ref.watch(memberServicesProvider).agreements(g));
final signatureStream = StreamProvider.autoDispose
    .family<Set<String>, MemberKey>((ref, k) =>
        ref.watch(memberServicesProvider).accepted(k.gym, k.member));

class MemberServicesScreen extends ConsumerWidget {
  final String? member;
  const MemberServicesScreen({super.key, this.member});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(workspaceSessionProvider);
    final gym = session.tenantId;
    if (gym == null) return const SizedBox.shrink();
    final self = session.role == 'member';
    final id = self ? session.memberId : member;
    final k = id == null ? null : (gym: gym, member: id);
    return Scaffold(
        appBar: AppBar(title: const Text('Gym agreements'), actions: [
          if (session.role == 'owner')
            IconButton(
                tooltip: 'Publish agreement',
                icon: const Icon(Icons.add),
                onPressed: () => showDialog(
                    context: context, builder: (_) => AgreementForm(gym: gym)))
        ]),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          if (self && k != null) _Preferences(k),
          if (id != null && !self)
            ListTile(title: const Text('Member documents'), subtitle: Text(id)),
          ref.watch(agreementStream(gym)).when(
              loading: () => const LinearProgressIndicator(),
              error: (_, __) => const Text('Could not load agreements.'),
              data: (agreements) => Column(children: [
                    if (agreements.isEmpty)
                      const ListTile(title: Text('No agreements published.')),
                    for (final a in agreements)
                      ExpansionTile(
                          title: Text(a.title),
                          subtitle: Text('Version ${a.version}'),
                          children: [
                            Padding(
                                padding: const EdgeInsets.all(16),
                                child: SelectableText(a.text)),
                            if (k != null)
                              ref.watch(signatureStream(k)).when(
                                  loading: () =>
                                      const LinearProgressIndicator(),
                                  error: (_, __) => const Text(
                                      'Signature status unavailable.'),
                                  data: (signed) => signed.contains(a.id)
                                      ? const ListTile(
                                          title: Text('Agreement signed'),
                                          leading: Icon(Icons.check_circle))
                                      : self
                                          ? FilledButton(
                                              onPressed: () => showDialog(
                                                  context: context,
                                                  builder: (_) => AgreementForm(
                                                      gym: gym,
                                                      member: id,
                                                      agreement: a)),
                                              child:
                                                  const Text('Review and sign'))
                                          : const ListTile(
                                              title: Text('Signature pending')))
                          ])
                  ]))
        ]));
  }
}

class _Preferences extends ConsumerWidget {
  final MemberKey k;
  const _Preferences(this.k);
  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      ref.watch(preferenceStream(k)).when(
          loading: () => const LinearProgressIndicator(),
          error: (_, __) => const Text('Preferences unavailable.'),
          data: (v) {
            Future<void> apply(MessagePreferences n) async {
              try {
                await ref
                    .read(memberServicesProvider)
                    .savePreferences(k.gym, k.member, n);
              } catch (_) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                      content: Text('Preferences could not be saved.')));
                }
              }
            }

            return ExpansionTile(
                title: const Text('Notification choices'),
                children: [
                  for (final entry in [
                    ('Booking changes', v.bookings),
                    ('Training reminders', v.training),
                    ('Promotional messages', v.marketing)
                  ])
                    SwitchListTile(
                        title: Text(entry.$1),
                        value: entry.$2,
                        onChanged: (b) => apply(MessagePreferences(
                            bookings:
                                entry.$1 == 'Booking changes' ? b : v.bookings,
                            training: entry.$1 == 'Training reminders'
                                ? b
                                : v.training,
                            marketing: entry.$1 == 'Promotional messages'
                                ? b
                                : v.marketing,
                            quietStart: v.quietStart,
                            quietEnd: v.quietEnd))),
                  for (final beginning in [true, false])
                    ListTile(
                        title: Text(beginning
                            ? 'Quiet hours start'
                            : 'Quiet hours end'),
                        trailing:
                            Text('${beginning ? v.quietStart : v.quietEnd}:00'),
                        onTap: () async {
                          final t = await showTimePicker(
                              context: context,
                              initialTime: TimeOfDay(
                                  hour: beginning ? v.quietStart : v.quietEnd,
                                  minute: 0));
                          if (t != null && context.mounted) {
                            await apply(MessagePreferences(
                                bookings: v.bookings,
                                training: v.training,
                                marketing: v.marketing,
                                quietStart: beginning ? t.hour : v.quietStart,
                                quietEnd: beginning ? v.quietEnd : t.hour));
                          }
                        })
                ]);
          });
}

class AgreementForm extends ConsumerStatefulWidget {
  final String gym;
  final String? member;
  final GymAgreement? agreement;
  const AgreementForm(
      {super.key, required this.gym, this.member, this.agreement});
  @override
  ConsumerState<AgreementForm> createState() => _AgreementState();
}

class _AgreementState extends ConsumerState<AgreementForm> {
  final title = TextEditingController(),
      version = TextEditingController(),
      body = TextEditingController();
  bool busy = false, reviewed = false;
  String? error;
  @override
  void dispose() {
    title.dispose();
    version.dispose();
    body.dispose();
    super.dispose();
  }

  Future<void> save() async {
    final a = widget.agreement;
    final n = title.text.trim();
    if (n.isEmpty ||
        (a != null
            ? !reviewed
            : version.text.trim().isEmpty || body.text.trim().isEmpty)) {
      setState(() => error = 'Complete the required fields.');
      return;
    }
    setState(() => busy = true);
    try {
      final repo = ref.read(memberServicesProvider);
      if (a == null) {
        await repo.publish(
            widget.gym, n, body.text.trim(), version.text.trim());
      } else {
        await repo.sign(widget.gym, widget.member!, a, n);
      }
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (mounted) {
        setState(() {
          busy = false;
          error = 'Could not save. Please retry.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final a = widget.agreement;
    return AlertDialog(
        title: Text(a?.title ?? 'Publish agreement'),
        content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
          if (a != null) ...[
            Text(a.text),
            CheckboxListTile(
                value: reviewed,
                onChanged: (v) => setState(() => reviewed = v == true),
                title: const Text('I have reviewed and accept this version.'))
          ],
          TextField(
              controller: title,
              maxLength: 120,
              decoration: InputDecoration(
                  labelText: a == null ? 'Document title' : 'Your full name')),
          if (a == null) ...[
            TextField(
                controller: version,
                maxLength: 40,
                decoration: const InputDecoration(labelText: 'Version')),
            TextField(
                controller: body,
                maxLength: 16000,
                maxLines: 5,
                decoration: const InputDecoration(labelText: 'Agreement text'))
          ],
          if (error != null) Text(error!)
        ])),
        actions: [
          TextButton(
              onPressed: busy ? null : () => Navigator.pop(context),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: busy ? null : save,
              child: Text(a == null ? 'Publish' : 'Sign agreement'))
        ]);
  }
}
