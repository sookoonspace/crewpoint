/// Test seam for the build Hosting serves now (`/build.json`, written by
/// `scripts/build_web.sh`), so a page left open can tell a newer one was
/// deployed. Native builds have no such file, so their adapter gives null.
abstract class ILatestBuildSource {
  Future<String?> latestBuildId();
}
