import '../../../../data/models/member_model.dart';
import '../../../../core/config/tenant_brand_config.dart';
import '../../../../core/widgets/workspace_design.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../../../../core/router/workspace_session.dart';
import '../../../../data/repositories/member_repository.dart';
import '../../../../data/repositories/attendance_repository.dart';

class QrScannerScreen extends ConsumerStatefulWidget {
  const QrScannerScreen({super.key, this.initialId, this.manual = false});
  final String? initialId;
  final bool manual;
  @override
  ConsumerState<QrScannerScreen> createState() => _ScannerState();
}

class _ScannerState extends ConsumerState<QrScannerScreen> {
  late final input = TextEditingController(text: widget.initialId);
  MemberModel? recorded;
  DateTime? at;
  bool wasScanned = false;
  bool reading = true;
  String message = '';
  @override
  void dispose() {
    input.dispose();
    super.dispose();
  }

  Future<void> check(String value, {required bool scanned}) async {
    if (!reading || value.trim().isEmpty) return;
    setState(() => reading = false);
    final session = ref.read(workspaceSessionProvider);
    final gym = session.tenantId!;
    try {
      final repo = ref.read(memberRepositoryProvider);
      final member = scanned
          ? await repo.verifyQrOfflineFirst(
              tenantId: gym, qrToken: value.trim())
          : await repo.findByIdOrPhone(gym, value.trim());
      if (!mounted || session.tenantId != gym || !session.active) return;
      if (member == null || !member.isAccessAllowed) {
        setState(() => message = 'Unknown or inactive membership.');
        return;
      }
      await ref.read(attendanceRepositoryProvider).recordCheckIn(
          tenantId: gym,
          memberId: member.id,
          memberName: member.fullName,
          method: scanned ? 'qr' : 'manual');
      if (mounted && session.tenantId == gym && session.active) {
        setState(() {
          recorded = member;
          at = DateTime.now();
          wasScanned = scanned;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() =>
            message = 'Check-in failed. Check the connection and try again.');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final member = recorded;
    if (member != null) {
      return Scaffold(
          appBar: const WorkspaceHeader(
              title: 'Check-in recorded',
              group: 'Front desk',
              subtitle: 'Attendance confirmation'),
          body: ListView(padding: const EdgeInsets.all(18), children: [
            Card(
                child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(children: [
                      const CircleAvatar(
                          backgroundColor: crimson,
                          child: Icon(Icons.check, color: Colors.white)),
                      const SizedBox(height: 14),
                      Text('Check-in recorded',
                          style: Theme.of(context).textTheme.headlineMedium),
                      Text(
                          '${MaterialLocalizations.of(context).formatMediumDate(at!)} · ${TimeOfDay.fromDateTime(at!).format(context)}'),
                    ]))),
            const SizedBox(height: 12),
            Card(
                child: Column(children: [
              ListTile(
                  title: Text(member.fullName),
                  subtitle: Text(member.planName)),
              ListTile(
                  title: const Text('Member ID'), subtitle: Text(member.id)),
              ListTile(
                  title: const Text('Branch'),
                  subtitle: Text(ref.watch(tenantBrandProvider).branchName)),
              ListTile(
                  title: const Text('Verified with'),
                  trailing: Text(wasScanned ? 'QR pass' : 'Manual check-in')),
            ])),
            const SizedBox(height: 20),
            FilledButton(
                onPressed: reset, child: const Text('Check in next member')),
          ]));
    }
    return Scaffold(
        appBar: const WorkspaceHeader(
            title: 'Check in', group: 'Front desk', subtitle: 'Reception'),
        body: ListView(padding: const EdgeInsets.all(18), children: [
          if (reading && !widget.manual)
            ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: AspectRatio(
                    aspectRatio: 1.1,
                    child: Stack(fit: StackFit.expand, children: [
                      MobileScanner(onDetect: (capture) {
                        final value = capture.barcodes.firstOrNull?.rawValue;
                        if (value != null) check(value, scanned: true);
                      }),
                      Center(
                          child: FractionallySizedBox(
                              widthFactor: .6,
                              heightFactor: .55,
                              child: DecoratedBox(
                                  decoration: BoxDecoration(
                                      border: Border.all(
                                          color: Colors.white, width: 2),
                                      borderRadius:
                                          BorderRadius.circular(12))))),
                      const Align(
                          alignment: Alignment.bottomCenter,
                          child: ColoredBox(
                              color: Colors.black87,
                              child: Padding(
                                  padding: EdgeInsets.all(8),
                                  child: Text(
                                      'Centre the pass inside the frame',
                                      style: TextStyle(color: Colors.white))))),
                    ]))),
          const SizedBox(height: 16),
          Card(
              child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Manual check-in',
                            style: Theme.of(context).textTheme.titleLarge),
                        const SizedBox(height: 12),
                        TextField(
                            controller: input,
                            decoration: const InputDecoration(
                                labelText: 'Member ID or phone number')),
                      ]))),
          const SizedBox(height: 16),
          FilledButton(
              onPressed:
                  reading ? () => check(input.text, scanned: false) : null,
              child: const Text('Check in manually')),
          if (!reading && message.isEmpty) const LinearProgressIndicator(),
          if (message.isNotEmpty) ...[
            Text(message),
            OutlinedButton(onPressed: reset, child: const Text('Try again'))
          ],
        ]));
  }

  void reset() => setState(() {
        recorded = null;
        reading = true;
        message = '';
        input.clear();
      });
}
