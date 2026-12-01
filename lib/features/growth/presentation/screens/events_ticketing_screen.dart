import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/tenant_brand_config.dart';
import '../../../../core/widgets/status_badge.dart';
import '../providers/growth_providers.dart';

class EventsTicketingScreen extends ConsumerWidget {
  const EventsTicketingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final brand = ref.watch(tenantBrandProvider);
    final events = ref.watch(eventsListProvider);
    final tt = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Events & ticketing')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          for (final ev in events) ...[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(child: Text(ev.title, style: tt.titleMedium)),
                        StatusBadge(
                          label: '${ev.soldCount}/${ev.capacity} sold',
                          tone: BadgeTone.success,
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${ev.dateTime} · Entry ${brand.formatMoney(ev.ticketPrice)}',
                      style: tt.bodyMedium,
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () {},
                            icon: const Icon(Icons.share, size: 18),
                            label: const Text('Share link'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: () {},
                            icon: const Icon(Icons.qr_code_scanner, size: 18),
                            label: const Text('Verify ticket'),
                          ),
                        ),
                      ],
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
