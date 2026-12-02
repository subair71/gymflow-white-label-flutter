import '../../../../core/widgets/fitness_layout.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../../../../core/router/workspace_session.dart';
import '../../../../data/repositories/member_repository.dart';
import '../../../../data/repositories/attendance_repository.dart';

class QrScannerScreen extends ConsumerStatefulWidget {
  const QrScannerScreen({super.key});
  @override
  ConsumerState<QrScannerScreen> createState() => _ScannerState();
}

class _ScannerState extends ConsumerState<QrScannerScreen> {
  final input = TextEditingController();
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
      if (mounted) {
        setState(() => message = 'Check-in recorded for ${member.fullName}.');
      }
    } catch (_) {
      if (mounted) {
        setState(() =>
            message = 'Check-in failed. Check the connection and try again.');
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
      appBar: AppBar(title: const Text('Check in')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        if (reading)
          SizedBox(
              height: 280,
              child: MobileScanner(onDetect: (capture) {
                final value = capture.barcodes.firstOrNull?.rawValue;
                if (value != null) check(value, scanned: true);
              })),
        TextField(
            controller: input,
            decoration: const InputDecoration(labelText: 'Member ID or phone')),
        FilledButton(
            onPressed: reading ? () => check(input.text, scanned: false) : null,
            child: const Text('Check in manually')),
        if (!reading && message.isEmpty) const LinearProgressIndicator(),
        if (message.isNotEmpty) ...[
          Semantics(
              liveRegion: true,
              child: AnimatedSwitcher(
                  duration: fitnessMotion(context, 180),
                  child: ListTile(
                      key: ValueKey(message),
                      leading: Icon(message.startsWith('Check-in recorded')
                          ? Icons.check_circle
                          : Icons.info_outline),
                      title: Text(message)))),
          OutlinedButton(
              onPressed: () => setState(() {
                    reading = true;
                    message = '';
                    input.clear();
                  }),
              child: const Text('Next member'))
        ],
      ]));
}
