import 'dart:async';

import 'package:flutter/widgets.dart';

import 'package:crewpoint_app/app/core/services/app_lifecycle_source.dart';

/// The app going to the background and coming back, driven by tests.
class FakeAppLifecycleSource implements AppLifecycleSource {
  final _controller = StreamController<AppLifecycleState>.broadcast();

  @override
  Stream<AppLifecycleState> get stream => _controller.stream;

  /// The app comes back to the foreground.
  void resume() => _controller.add(AppLifecycleState.resumed);

  @override
  void dispose() => _controller.close();
}
