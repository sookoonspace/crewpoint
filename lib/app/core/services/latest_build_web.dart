import 'dart:convert';
import 'dart:js_interop';

import 'package:crewpoint_app/app/core/services/latest_build.dart';
import 'package:web/web.dart' as web;

/// Reads `/build.json` past every cache, so the answer is what Hosting
/// serves now.
class WebLatestBuildSource implements ILatestBuildSource {
  const WebLatestBuildSource();

  @override
  Future<String?> latestBuildId() async {
    final url = '/build.json?t=${DateTime.now().millisecondsSinceEpoch}';
    final response = await web.window
        .fetch(url.toJS, web.RequestInit(cache: 'no-store'))
        .toDart;
    if (!response.ok) return null;
    final text = (await response.text().toDart).toDart;
    final data = jsonDecode(text);
    final id = data is Map ? data['buildId'] : null;
    return id is String && id.isNotEmpty ? id : null;
  }
}

ILatestBuildSource createLatestBuildSource() => const WebLatestBuildSource();
