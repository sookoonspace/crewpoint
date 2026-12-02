import 'package:crewpoint_app/app/core/design/theme/cp_theme.dart';
import 'package:crewpoint_app/app/core/providers.dart';
import 'package:crewpoint_app/app/core/services/app_lifecycle_source.dart';
import 'package:crewpoint_app/app/core/services/latest_build.dart';
import 'package:crewpoint_app/app/core/services/page_reloader.dart';
import 'package:crewpoint_app/app/core/version/new_version.dart';
import 'package:crewpoint_app/app/core/widgets/new_version_banner.dart';
import 'package:crewpoint_app/l10n/gen/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// What Hosting serves now; a test changes it to "deploy".
class _Latest implements ILatestBuildSource {
  String? id = 'b1';
  Object? failNext;
  var asks = 0;

  @override
  Future<String?> latestBuildId() async {
    asks++;
    final error = failNext;
    if (error != null) {
      failNext = null;
      throw error;
    }
    return id;
  }
}

class _Reloader implements IPageReloader {
  var reloads = 0;
  @override
  void reload() => reloads++;
}

const _banner = Key('app.newVersion.banner');

/// The web app's new version banner: a page left open learns a newer
/// build was deployed and offers Reload.
void main() {
  late _Latest latest;
  late _Reloader reloader;
  late FakeAppLifecycleSource lifecycle;

  Future<void> pump(
    WidgetTester tester, {
    String running = 'b1',
    Size size = const Size(400, 800),
    double textScale = 1,
    bool dark = false,
    Locale locale = const Locale('en'),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    latest = _Latest();
    reloader = _Reloader();
    lifecycle = FakeAppLifecycleSource();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          runningBuildIdProvider.overrideWithValue(running),
          latestBuildSourceProvider.overrideWithValue(latest),
          pageReloaderProvider.overrideWithValue(reloader),
          appLifecycleSourceProvider.overrideWithValue(lifecycle),
        ],
        child: MaterialApp(
          theme: CpTheme.light(),
          darkTheme: CpTheme.dark(),
          themeMode: dark ? ThemeMode.dark : ThemeMode.light,
          locale: locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(textScale)),
            child: NewVersionBanner(child: child!),
          ),
          home: const Scaffold(body: Text('Home')),
        ),
      ),
    );
    await tester.pump();
  }

  Future<void> deploy(WidgetTester tester, String id) async {
    latest.id = id;
    await tester.pump(newVersionCheckEvery);
    await tester.pump();
  }

  testWidgets('shows once a newer build is deployed, and Reload reloads', (
    tester,
  ) async {
    await pump(tester);
    expect(find.byKey(_banner), findsNothing);
    // The same build: nothing to say.
    await tester.pump(newVersionCheckEvery);
    await tester.pump();
    expect(latest.asks, 1);
    expect(find.byKey(_banner), findsNothing);
    await deploy(tester, 'b2');
    expect(find.byKey(_banner), findsOneWidget);
    expect(find.text('A new version of CrewPoint is ready.'), findsOneWidget);
    await tester.tap(find.byKey(const Key('app.newVersion.reload')));
    expect(reloader.reloads, 1);
  });

  testWidgets('coming back to the tab asks at once', (tester) async {
    await pump(tester);
    latest.id = 'b2';
    lifecycle.emit(AppLifecycleState.resumed);
    await tester.pump();
    await tester.pump();
    expect(latest.asks, 1);
    expect(find.byKey(_banner), findsOneWidget);
  });

  testWidgets('Later hides it, and it stops asking once it knows', (
    tester,
  ) async {
    await pump(tester);
    await deploy(tester, 'b2');
    await tester.tap(find.byKey(const Key('app.newVersion.later')));
    await tester.pump();
    expect(find.byKey(_banner), findsNothing);
    await tester.pump(newVersionCheckEvery);
    expect(latest.asks, 1);
    expect(reloader.reloads, 0);
  });

  testWidgets('a failed check is asked again next time', (tester) async {
    await pump(tester);
    latest
      ..id = 'b2'
      ..failNext = StateError('offline');
    await tester.pump(newVersionCheckEvery);
    await tester.pump();
    expect(find.byKey(_banner), findsNothing);
    await tester.pump(newVersionCheckEvery);
    await tester.pump();
    expect(latest.asks, 2);
    expect(find.byKey(_banner), findsOneWidget);
  });

  testWidgets('a build without an ID (native, debug) never asks', (
    tester,
  ) async {
    await pump(tester, running: '');
    latest.id = 'b2';
    await tester.pump(newVersionCheckEvery * 2);
    lifecycle.emit(AppLifecycleState.resumed);
    await tester.pump();
    expect(latest.asks, 0);
    expect(find.byKey(_banner), findsNothing);
  });

  testWidgets('fits a 320 px phone at 200% text, in dark mode and Gujarati', (
    tester,
  ) async {
    await pump(
      tester,
      size: const Size(320, 640),
      textScale: 2,
      dark: true,
      locale: const Locale('gu'),
    );
    await deploy(tester, 'b2');
    expect(find.text('ફરી લોડ કરો'), findsOneWidget);
    expect(tester.takeException(), isNull);
    for (final key in ['reload', 'later']) {
      final size = tester.getSize(find.byKey(Key('app.newVersion.$key')));
      expect(size.height, greaterThanOrEqualTo(48));
    }
  });
}
