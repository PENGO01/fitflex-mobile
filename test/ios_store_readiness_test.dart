import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// What App Store review reads from the iOS project. The prompts must describe
// what the iPhone build really does, so these move with the code.

void main() {
  final plist = File('ios/Runner/Info.plist').readAsStringSync();
  final en = File('ios/Runner/en.lproj/InfoPlist.strings').readAsStringSync();
  final sw = File('ios/Runner/sw.lproj/InfoPlist.strings').readAsStringSync();

  test('the home screen says FitFlex', () {
    for (final key in ['CFBundleDisplayName', 'CFBundleName']) {
      expect(
        RegExp('<key>$key</key>\\s*<string>FitFlex</string>').hasMatch(plist),
        isTrue,
        reason: key,
      );
    }
  });

  test('runs record on iPhone with the location background mode', () {
    final gps = File(
      'lib/shared/activity/providers/geolocator_gps_source.dart',
    ).readAsStringSync();
    expect(gps, contains('defaultTargetPlatform == TargetPlatform.iOS'));
    expect(
      RegExp(
        r'<key>UIBackgroundModes</key>\s*<array>\s*<string>location</string>\s*</array>',
      ).hasMatch(plist),
      isTrue,
    );
    // Location only: no audio, fetch or processing modes slipped in.
    final modes = RegExp(
      r'<key>UIBackgroundModes</key>\s*<array>(.*?)</array>',
      dotAll: true,
    ).firstMatch(plist)!.group(1)!;
    expect(RegExp('<string>').allMatches(modes).length, 1);
  });

  test('the Always purpose text is there and says the truth', () {
    // App Store Connect refuses the build without it (ITMS-90683): geolocator
    // links the Always API, though the app never asks for it.
    const key = 'NSLocationAlwaysAndWhenInUseUsageDescription';
    expect(plist, contains(key));
    for (final text in [plist, en]) {
      expect(text, contains('only while recording a run you started'));
      expect(text, isNot(contains('does not track your location')));
    }
    expect(sw, contains('$key" = "'));
    // Never a Swahili text that still says nothing runs in the background.
    expect(sw, isNot(contains('chinichini')));
  });

  test('the location prompt says runs are recorded', () {
    for (final text in [plist, en]) {
      expect(text, contains('record the distance and pace of a run you start'));
      expect(text, contains('pickup gyms'));
    }
  });

  test('the changed Swahili prompt is marked for native review', () {
    // The background-use prompt is an English placeholder (its old Swahili
    // said nothing runs in the background). The While-Using one keeps its
    // Swahili, which is still true.
    expect(
      'PLACEHOLDER (English) pending native Swahili review'
          .allMatches(sw)
          .length,
      1,
    );
    expect(sw, contains('kukadiria eneo lako kwa ajili ya duka'));
  });

  test('only keys the app needs are declared', () {
    expect(plist, isNot(contains('NSUserTrackingUsageDescription')));
    expect(plist, isNot(contains('NSMicrophoneUsageDescription')));
    expect(plist, contains('NSPhotoLibraryAddUsageDescription'));
  });
}
