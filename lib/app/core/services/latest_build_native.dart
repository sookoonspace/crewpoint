import 'package:crewpoint_app/app/core/services/latest_build.dart';

class NativeLatestBuildSource implements ILatestBuildSource {
  const NativeLatestBuildSource();

  @override
  Future<String?> latestBuildId() async => null;
}

ILatestBuildSource createLatestBuildSource() => const NativeLatestBuildSource();
