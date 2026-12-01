import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class MemberPortalScreen extends StatelessWidget {
  const MemberPortalScreen({
    super.key,
    this.memberName = 'Member',
    this.planName = 'Monthly Standard',
    this.daysRemaining = 24,
  });

  final String memberName;
  final String planName;
  final int daysRemaining;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My Membership')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Welcome, $memberName',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 8),
                  Text('Active Plan: $planName'),
                  const SizedBox(height: 4),
                  Text('$daysRemaining days remaining'),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: () => context.push('/digital-pass'),
                    icon: const Icon(Icons.qr_code_2),
                    label: const Text('Open Digital QR Pass'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          ListTile(
            leading: const Icon(Icons.calendar_today),
            title: const Text('Workout Schedule'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push('/schedule'),
          ),
          ListTile(
            leading: const Icon(Icons.notifications_outlined),
            title: const Text('Notifications & Reminders'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push('/notifications'),
          ),
        ],
      ),
    );
  }
}
