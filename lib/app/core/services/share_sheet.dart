import 'package:share_plus/share_plus.dart';

/// The platform share sheet (#251): text with a link, sent from the
/// person's own phone or browser. Tests use a recording fake, so no test
/// opens a real share sheet.
abstract interface class IShareSheet {
  Future<void> share({required String text, String? subject});
}

/// `share_plus`: the native share sheet, or the browser's Web Share (it
/// copies to the clipboard where the browser has none).
class SharePlusShareSheet implements IShareSheet {
  const SharePlusShareSheet();

  @override
  Future<void> share({required String text, String? subject}) async {
    await SharePlus.instance.share(ShareParams(text: text, subject: subject));
  }
}
