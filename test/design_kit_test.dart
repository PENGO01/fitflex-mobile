// Pictures of the foundation itself: marks, the splash frame by frame,
// buttons, badges, cards and type, in light and dark. For design review only:
//   flutter test test/design_kit_test.dart \
//     --dart-define=DESIGN_SHOTS=true --update-goldens

import 'dart:io';

import 'package:fitflexmobile/shared/components/components.dart';
import 'package:fitflexmobile/shared/design_tokens.dart';
import 'package:fitflexmobile/shared/i18n.dart';
import 'package:fitflexmobile/shared/splash/kinetic_splash.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const _shots = bool.fromEnvironment('DESIGN_SHOTS');

Future<void> _loadFonts() async {
  Future<ByteData> f(String p) async =>
      ByteData.sublistView(File(p).readAsBytesSync());
  // Every bundled family, so the pictures look like the app.
  const families = {
    'Plus Jakarta Sans': 'PlusJakartaSans-',
    'Inter': 'Inter-',
    'JetBrains Mono': 'JetBrainsMono-',
    'Lucide': 'Lucide',
  };
  final files = Directory('assets/fonts').listSync().whereType<File>().toList()
    ..sort((a, b) => a.path.compareTo(b.path));
  for (final e in families.entries) {
    final loader = FontLoader(e.key);
    var any = false;
    for (final file in files) {
      final name = file.uri.pathSegments.last;
      if (!name.startsWith(e.value) || !name.endsWith('.ttf')) continue;
      loader.addFont(f(file.path));
      any = true;
    }
    if (any) await loader.load();
  }
  const material = '/bin/cache/artifacts/material_fonts';
  final flutterRoot = Platform.environment['FLUTTER_ROOT'];
  if (flutterRoot != null) {
    final roboto = FontLoader('Roboto');
    for (final n in ['Regular', 'Medium', 'Bold']) {
      final file = File('$flutterRoot$material/Roboto-$n.ttf');
      if (file.existsSync()) roboto.addFont(f(file.path));
    }
    await roboto.load();
    final icons = File('$flutterRoot$material/MaterialIcons-Regular.otf');
    if (icons.existsSync()) {
      await (FontLoader('MaterialIcons')..addFont(f(icons.path))).load();
    }
  }
}

Widget _app(ThemeData theme, Widget body) => FFLocaleScope(
  notifier: FFLocale()..set(const Locale('en')),
  child: MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: theme,
    home: Scaffold(body: body),
  ),
);

class _Kit extends StatelessWidget {
  const _Kit();

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    const gap = SizedBox(height: 20);
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Wrap(
          spacing: 28,
          runSpacing: 16,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            FFBrandMark(FFMark.symbol, height: 56),
            FFBrandMark(FFMark.symbol, height: 20),
            FFBrandMark(FFMark.word, height: 22),
            FFBrandMark(FFMark.wordAfrica, height: 34),
          ],
        ),
        gap,
        Text('11', style: t.displayLarge),
        Text('One pass.\nEvery gym near you.', style: t.headlineMedium),
        const SizedBox(height: 8),
        Text('Find your gym', style: t.titleLarge),
        Text('Show your QR at reception.', style: t.bodyMedium),
        Text('Mikocheni, Dar es Salaam', style: t.bodySmall),
        gap,
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            FFButton(label: 'Check in', onPressed: () {}),
            FFButton(
              label: 'Upgrade',
              variant: FFButtonVariant.secondary,
              onPressed: () {},
            ),
            FFButton(
              label: 'Later',
              variant: FFButtonVariant.ghost,
              onPressed: () {},
            ),
            FFButton(
              label: 'Delete',
              variant: FFButtonVariant.destructive,
              onPressed: () {},
            ),
            const FFButton(label: 'Not yet', onPressed: null),
          ],
        ),
        gap,
        const Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            FFBadge(label: 'Active', tone: FFBadgeTone.brand),
            FFBadge(label: 'Paid', tone: FFBadgeTone.success, dot: true),
            FFBadge(label: 'Pending', tone: FFBadgeTone.warning, dot: true),
            FFBadge(label: 'Expired', tone: FFBadgeTone.danger, dot: true),
            FFBadge(label: 'New', tone: FFBadgeTone.info, dot: true),
            FFBadge(label: 'Standard'),
          ],
        ),
        gap,
        const FFTodayCard(
          chipLabel: 'Today',
          value: '24',
          valueLabel: 'check-ins',
        ),
        FFCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('7 of 18 visits used', style: t.titleMedium),
              const SizedBox(height: 12),
              FFVisitCuts(
                total: 18,
                used: 7,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

void main() {
  setUpAll(_loadFonts);

  testWidgets('foundation kit', skip: !_shots, (tester) async {
    tester.view.physicalSize = const Size(390 * 2, 980 * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    for (final (name, theme) in [
      ('light', buildTheme()),
      ('dark', buildDarkTheme()),
    ]) {
      await tester.pumpWidget(_app(theme, const _Kit()));
      await tester.pumpAndSettle();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 300)),
      );
      await tester.pump();
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('design_kit/kit-$name.png'),
      );
    }
  });

  testWidgets('the cut, frame by frame', skip: !_shots, (tester) async {
    tester.view.physicalSize = const Size(1200, 220);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      _app(
        buildDarkTheme(),
        Center(
          child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            for (final t in [0.35, 0.5, 0.75, 0.85, 1.0, 1.5])
              KineticLogo(t: t, size: 130),
          ],
        ),
        ),
      ),
    );
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('design_kit/the-cut.png'),
    );
  });
}
