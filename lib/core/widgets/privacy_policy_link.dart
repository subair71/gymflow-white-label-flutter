import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

class PrivacyPolicyLink extends StatelessWidget {
  const PrivacyPolicyLink({super.key});

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: () async {
        final url = Uri.parse(const String.fromEnvironment(
            'GYMFLOW_PRIVACY_URL',
            defaultValue:
                'https://subair71.github.io/gymflow-white-label-flutter/privacy.html'));
        if (!await launchUrl(url, mode: LaunchMode.externalApplication) &&
            context.mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(url.toString())));
        }
      },
      child: const Text('Privacy policy'),
    );
  }
}
