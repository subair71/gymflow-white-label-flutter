import 'dart:async';
import 'package:go_router/go_router.dart';
import '../../../../core/widgets/fitness_layout.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../../../../core/router/workspace_session.dart';
import '../../../../data/repositories/member_repository.dart';
import '../../../../data/repositories/attendance_repository.dart';

class QrScannerScreen extends ConsumerStatefulWidget {
  final bool kiosk;
  const QrScannerScreen({super.key, this.kiosk = false});
  @override
  ConsumerState<QrScannerScreen> createState() => _ScannerState();
}

class _ScannerState extends ConsumerState<QrScannerScreen> {
  final input = TextEditingController();
  bool reading = true;
  Timer? resetTimer;
  String? lastPass;
  DateTime? lastSeen;
  String message = '';
  @override
  void dispose() {
    resetTimer?.cancel();
    input.dispose();
    super.dispose();
  }

  Future<void> check(String value, {required bool scanned}) async {
    if (!reading || value.trim().isEmpty) return;
    if (widget.kiosk &&
        scanned &&
        lastPass == value &&
        lastSeen != null &&
        DateTime.now().difference(lastSeen!) < const Duration(seconds: 15)) {
      return;
    }
    lastPass = value;
    lastSeen = DateTime.now();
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
        setState(() => message = widget.kiosk
            ? 'Check-in recorded. Welcome!'
            : 'Check-in recorded for ${member.fullName}.');
      }
    } catch (_) {
      if (mounted) {
        setState(() =>
            message = 'Check-in failed. Check the connection and try again.');
      }
    } finally {
      if (widget.kiosk && mounted) {
        input.clear();
        resetTimer?.cancel();
        resetTimer = Timer(const Duration(seconds: 4), reset);
      }
    }
  }

  void reset() {
    resetTimer?.cancel();
    if (mounted) {
      setState(() {
        reading = true;
        message = '';
        input.clear();
      });
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
      appBar: AppBar(
          title: Text(widget.kiosk ? 'Entry kiosk' : 'Check in'),
          actions: [
            if (!widget.kiosk)
              IconButton(
                  tooltip: 'Open supervised kiosk',
                  onPressed: () => context.push('/entry-kiosk'),
                  icon: const Icon(Icons.tablet_android))
          ]),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        if (reading)
          SizedBox(
              height: 280,
              child: MobileScanner(onDetect: (capture) {
                final value = capture.barcodes.firstOrNull?.rawValue;
                if (value != null) check(value, scanned: true);
              })),
        if (!widget.kiosk)
          TextField(
              controller: input,
              decoration:
                  const InputDecoration(labelText: 'Member ID or phone')),
        if (widget.kiosk)
          TextButton(
              onPressed: () => context.go('/check-in/scanner'),
              child: const Text('Staff · manual check-in')),
        if (!widget.kiosk)
          FilledButton(
              onPressed:
                  reading ? () => check(input.text, scanned: false) : null,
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
          if (!widget.kiosk)
            OutlinedButton(onPressed: reset, child: const Text('Next member'))
        ],
      ]));
}
