import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymflow_white_label/firebase_options.dart';

void main() {
  test('Android selects the requested Firebase project', () {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    const closedTest = bool.fromEnvironment('GYMFLOW_CLOSED_TEST');
    const clientKey = String.fromEnvironment('GYMFLOW_TEST_FIREBASE_API_KEY');
    if (closedTest && clientKey.isEmpty) {
      expect(() => DefaultFirebaseOptions.currentPlatform, throwsStateError);
      return;
    }
    final options = DefaultFirebaseOptions.currentPlatform;
    expect(options.projectId,
        closedTest ? 'gymflow-closed-testing' : 'gymflow-white-label-app');
    if (closedTest) {
      expect(options.appId, '1:310703240883:android:13ee8b9443839c3244e2c6');
      expect(options.apiKey, clientKey);
      expect(options.apiKey, isNot(DefaultFirebaseOptions.android.apiKey));
    }
  });
}
