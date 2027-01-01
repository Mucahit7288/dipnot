import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Dipnot branding assets', () {
    const androidRes = 'android/app/src/main/res';

    test('adaptive icon, monochrome, splash and notification vectors exist', () {
      const requiredFiles = [
        '$androidRes/values/colors.xml',
        '$androidRes/values-v31/styles.xml',
        '$androidRes/values-night-v31/styles.xml',
        '$androidRes/drawable/ic_launcher_background.xml',
        '$androidRes/drawable/ic_launcher_foreground.xml',
        '$androidRes/drawable/ic_launcher_monochrome.xml',
        '$androidRes/drawable/ic_stat_dipnot.xml',
        '$androidRes/drawable/ic_dipnot_mark_accent.xml',
        '$androidRes/drawable/ic_splash_dipnot.xml',
        '$androidRes/drawable/ic_launch_logo.xml',
        '$androidRes/drawable/launch_background.xml',
        '$androidRes/drawable-v21/launch_background.xml',
        '$androidRes/drawable-night/launch_background.xml',
        '$androidRes/drawable-night-v21/launch_background.xml',
        '$androidRes/mipmap-anydpi-v26/ic_launcher.xml',
        '$androidRes/mipmap-anydpi-v26/ic_launcher_round.xml',
      ];

      for (final path in requiredFiles) {
        final file = File(path);
        expect(file.existsSync(), isTrue, reason: 'Missing required asset: $path');
      }
    });

    test('R8 keep.xml preserves custom raw sounds and notification icon', () {
      final keepXml = File('$androidRes/raw/keep.xml').readAsStringSync();
      expect(keepXml, contains('@raw/dipnot_*'));
      expect(keepXml, contains('@drawable/ic_stat_dipnot'));
    });

    test('notification planner uses monochrome ic_stat_dipnot icon', () {
      final source = File(
        'lib/data/notifications/notification_planner_service.dart',
      ).readAsStringSync();
      expect(source, isNot(contains('@mipmap/ic_launcher')));
      expect(source, contains("'ic_stat_dipnot'"));
      expect(source, contains('0xFF9E4728'));
    });

    test('AndroidManifest configures round icon and default notification metadata', () {
      final manifest =
          File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
      expect(manifest, contains('android:roundIcon="@mipmap/ic_launcher_round"'));
      expect(
        manifest,
        contains('com.google.firebase.messaging.default_notification_icon'),
      );
      expect(manifest, contains('@drawable/ic_stat_dipnot'));
      expect(
        manifest,
        contains('com.google.firebase.messaging.default_notification_color'),
      );
      expect(manifest, contains('@color/dipnot_accent'));
    });

    test('legacy mipmap launcher PNGs exist in all densities', () {
      for (final density in ['mdpi', 'hdpi', 'xhdpi', 'xxhdpi', 'xxxhdpi']) {
        final square = File('$androidRes/mipmap-$density/ic_launcher.png');
        final round = File('$androidRes/mipmap-$density/ic_launcher_round.png');
        expect(square.existsSync(), isTrue, reason: 'Missing $square');
        expect(round.existsSync(), isTrue, reason: 'Missing $round');
        expect(square.lengthSync(), greaterThan(500));
        expect(round.lengthSync(), greaterThan(500));
      }
    });

    test('iOS Info.plist includes required permissions and opt-in privacy keys', () {
      final plist = File('ios/Runner/Info.plist').readAsStringSync();
      expect(plist, contains('NSCameraUsageDescription'));
      expect(plist, contains('NSMicrophoneUsageDescription'));
      expect(plist, contains('NSSpeechRecognitionUsageDescription'));
      expect(plist, contains('FirebaseAnalyticsCollectionEnabled'));
      expect(plist, contains('FirebaseCrashlyticsCollectionEnabled'));
    });

    test('Android release signing reads optional key.properties and ignores secrets', () {
      final gradle = File('android/app/build.gradle.kts').readAsStringSync();
      expect(gradle, contains('key.properties'));
      expect(gradle, contains('signingConfigs.getByName("release")'));
      expect(File('android/key.properties.example').existsSync(), isTrue);

      final gitignore = File('.gitignore').readAsStringSync();
      expect(gitignore, contains('/android/key.properties'));
      expect(gitignore, contains('*.jks'));
    });
  });
}
