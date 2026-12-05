import 'package:intl/intl.dart';
import '../../../../core/widgets/workspace_design.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/status_badge.dart';
import '../providers/operations_providers.dart';

class WorkoutScheduleScreen extends ConsumerWidget {
  const WorkoutScheduleScreen({super.key});

  static const _days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedDay = ref.watch(selectedScheduleDayProvider);
    final sessions = ref.watch(scheduleProvider);
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    return Scaffold(
      appBar: const WorkspaceHeader(
          title: 'Schedule',
          group: 'Growth & operations',
          subtitle: 'Classes and bookings'),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(DateFormat.yMMMM().format(DateTime.now()),
              style: tt.headlineMedium),
          const SizedBox(height: 12),
          SizedBox(
            height: 44,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _days.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, idx) {
                final active = idx == selectedDay;
                return ChoiceChip(
                  label: Text(_days[idx]),
                  selected: active,
                  selectedColor: cs.primary,
                  labelStyle: TextStyle(
                    color: active ? cs.onPrimary : cs.onSurface,
                    fontWeight: FontWeight.w600,
                  ),
                  onSelected: (_) => ref
                      .read(selectedScheduleDayProvider.notifier)
                      .state = idx,
                );
              },
            ),
          ),
          const SizedBox(height: 16),
          for (final s in sessions) ...[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(s.title, style: tt.titleMedium),
                        ),
                        StatusBadge(
                          label: '${s.bookedCount}/${s.capacity} spots',
                          tone: s.bookedCount >= s.capacity
                              ? BadgeTone.warning
                              : BadgeTone.success,
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${s.timeSlot} · ${s.floor} · Coach ${s.coachName}',
                      style: tt.bodyMedium,
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: s.isBookedByUser
                          ? OutlinedButton(
                              onPressed: () => ref
                                  .read(scheduleProvider.notifier)
                                  .toggleBooking(s.id),
                              child: const Text('Cancel booking'),
                            )
                          : FilledButton(
                              onPressed: () => ref
                                  .read(scheduleProvider.notifier)
                                  .toggleBooking(s.id),
                              child: Text(
                                s.bookedCount >= s.capacity
                                    ? 'Join waitlist'
                                    : 'Book class',
                              ),
                            ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
          ],
        ],
      ),
    );
  }
}
