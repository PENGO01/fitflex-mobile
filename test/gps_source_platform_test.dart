import 'package:fitflexmobile/shared/activity/providers/geolocator_gps_source.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';

void main() {
  tearDown(() => debugDefaultTargetPlatformOverride = null);

  test('runs can be recorded on Android and iPhone, nowhere else', () {
    const gps = GeolocatorGpsSource();
    for (final p in TargetPlatform.values) {
      debugDefaultTargetPlatformOverride = p;
      expect(
        gps.isSupported,
        p == TargetPlatform.android || p == TargetPlatform.iOS,
        reason: '$p',
      );
    }
  });

  test('iPhone keeps recording with the screen locked, and shows it', () {
    final s = GeolocatorGpsSource.settingsFor(
      TargetPlatform.iOS,
      notificationTitle: 't',
      notificationText: 'x',
    );
    expect(s, isA<AppleSettings>());
    final a = s as AppleSettings;
    expect(a.allowBackgroundLocationUpdates, isTrue);
    expect(a.showBackgroundLocationIndicator, isTrue);
    expect(a.pauseLocationUpdatesAutomatically, isFalse);
    expect(a.activityType, ActivityType.fitness);
    expect(a.accuracy, LocationAccuracy.best);
  });

  test('Android keeps its ongoing notification', () {
    final s = GeolocatorGpsSource.settingsFor(
      TargetPlatform.android,
      notificationTitle: 'Recording your run',
      notificationText: 'FitFlex is tracking distance and pace.',
    );
    expect(s, isA<AndroidSettings>());
    final cfg = (s as AndroidSettings).foregroundNotificationConfig!;
    expect(cfg.notificationTitle, 'Recording your run');
    expect(cfg.setOngoing, isTrue);
    expect(cfg.enableWakeLock, isTrue);
  });
}
