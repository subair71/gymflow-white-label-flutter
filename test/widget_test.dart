import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gymflow_white_label/features/auth/presentation/screens/login_screen.dart';

void main() {
  testWidgets('GymFlow offers registration and invitations', (tester) async {
    await tester.pumpWidget(
        const ProviderScope(child: MaterialApp(home: LoginScreen())));
    expect(find.text('Sign In'), findsOneWidget);
    await tester.ensureVisible(find.text('Join with an invitation'));
    expect(find.text('Join with an invitation'), findsOneWidget);
  });
}
