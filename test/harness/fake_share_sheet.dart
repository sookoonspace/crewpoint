import 'package:crewpoint_app/app/core/services/share_sheet.dart';

/// Records what was shared (#251), instead of opening a share sheet.
class FakeShareSheet implements IShareSheet {
  final shared = <({String text, String? subject})>[];

  @override
  Future<void> share({required String text, String? subject}) async {
    shared.add((text: text, subject: subject));
  }
}
