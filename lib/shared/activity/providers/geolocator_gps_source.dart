import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

import '../gps_source.dart';
import '../run_metrics.dart';
import '../../i18n.dart';

/// GPS through geolocator. On Android it runs as a foreground service with
/// an ongoing notification, so a run keeps recording with the screen off.
/// On iPhone the `location` background mode (Info.plist) keeps it going
/// with the screen locked, and the system shows its blue location
/// indicator while it does. Only "while in use" permission is needed on
/// both: the member starts the run from the app.
class GeolocatorGpsSource implements GpsSource {
  const GeolocatorGpsSource();

  @override
  bool get isSupported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  @override
  Future<GpsAccess> ensureAccess() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      return GpsAccess.serviceOff;
    }
    var p = await Geolocator.checkPermission();
    if (p == LocationPermission.denied) {
      p = await Geolocator.requestPermission();
    }
    return switch (p) {
      LocationPermission.always ||
      LocationPermission.whileInUse => GpsAccess.granted,
      LocationPermission.deniedForever => GpsAccess.deniedForever,
      _ => GpsAccess.denied,
    };
  }

  @override
  Stream<TrackPoint> track({
    required String notificationTitle,
    required String notificationText,
  }) =>
      Geolocator.getPositionStream(
        locationSettings: settingsFor(
          defaultTargetPlatform,
          notificationTitle: notificationTitle,
          notificationText: notificationText,
        ),
      ).map(
        (p) => TrackPoint(
          p.latitude,
          p.longitude,
          p.altitude == 0 && p.altitudeAccuracy == 0 ? null : p.altitude,
          p.timestamp,
          p.accuracy,
        ),
      );

  /// How to track a run on each platform.
  @visibleForTesting
  static LocationSettings settingsFor(
    TargetPlatform platform, {
    required String notificationTitle,
    required String notificationText,
  }) => platform == TargetPlatform.iOS
      ? AppleSettings(
          accuracy: LocationAccuracy.best,
          activityType: ActivityType.fitness,
          distanceFilter: 3,
          // A runner stopped at a crossing must not end the recording.
          pauseLocationUpdatesAutomatically: false,
          allowBackgroundLocationUpdates: true,
          // The blue pill tells the member FitFlex is still recording.
          showBackgroundLocationIndicator: true,
        )
      : AndroidSettings(
          accuracy: LocationAccuracy.best,
          distanceFilter: 3,
          intervalDuration: const Duration(seconds: 2),
          foregroundNotificationConfig: ForegroundNotificationConfig(
            notificationTitle: notificationTitle,
            notificationText: notificationText,
            notificationChannelName: FFLocale.text('run.channelName'),
            enableWakeLock: true,
            setOngoing: true,
          ),
        );

  @override
  Future<void> openAppSettings() => Geolocator.openAppSettings();

  @override
  Future<void> openLocationSettings() => Geolocator.openLocationSettings();
}
