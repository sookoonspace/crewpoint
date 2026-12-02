import 'dart:async';
import 'dart:developer';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:crewpoint_app/app/core/providers.dart';

/// The build this app was made from: `--dart-define=BUILD_ID`, set by
/// `scripts/build_web.sh`, which writes the same ID to `/build.json`.
/// Empty in other builds and tests, which turns the check off.
final runningBuildIdProvider = Provider<String>(
  (_) => const String.fromEnvironment('BUILD_ID'),
);

/// How often a page left open asks whether a newer build was deployed.
const newVersionCheckEvery = Duration(minutes: 10);

/// Whether Hosting now serves a newer build than this page runs (web only).
/// Asked every [newVersionCheckEvery] and whenever the app comes back to
/// the foreground; once true it stays true. Failures are logged and asked
/// again next time.
final newVersionProvider = NotifierProvider<NewVersionNotifier, bool>(
  NewVersionNotifier.new,
);

class NewVersionNotifier extends Notifier<bool> {
  @override
  bool build() {
    final running = ref.watch(runningBuildIdProvider);
    if (running.isEmpty) return false;
    final timer = Timer.periodic(newVersionCheckEvery, (_) => _check(running));
    final resumed = ref
        .watch(appLifecycleSourceProvider)
        .stream
        .where((s) => s == AppLifecycleState.resumed)
        .listen((_) => _check(running));
    ref.onDispose(() {
      timer.cancel();
      resumed.cancel();
    });
    return false;
  }

  Future<void> _check(String running) async {
    if (state) return;
    try {
      final latest = await ref.read(latestBuildSourceProvider).latestBuildId();
      if (!ref.mounted) return;
      if (latest != null && latest != running) state = true;
    } on Object catch (e, st) {
      log('new version check failed', error: e, stackTrace: st);
    }
  }
}
