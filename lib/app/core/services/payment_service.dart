import 'package:flutter/foundation.dart';
import 'package:url_launcher/url_launcher.dart';

/// Opens a card payment page (Spec #321 Req 16; Technical Decision 6;
/// #330): Stripe's hosted page in the same browser tab on the web, and in
/// an in-app browser on phones, which [close] closes again where the
/// platform allows. Tests use `FakePaymentService`.
abstract class IPaymentService {
  /// Where Stripe sends the family back: `web` (My registration) or `app`
  /// (the server's "Payment received. Return to CrewPoint." page, because
  /// links inside an in-app browser do not reopen the app).
  String get returnTo;

  /// Opens [url]. Returns false when nothing could open it.
  Future<bool> open(Uri url);

  /// Closes the in-app browser, if one is open and the platform allows.
  Future<void> close();
}

class PaymentService implements IPaymentService {
  const PaymentService();

  @override
  String get returnTo => kIsWeb ? 'web' : 'app';

  @override
  Future<bool> open(Uri url) => kIsWeb
      // The same tab: Stripe returns to My registration.
      ? launchUrl(url, webOnlyWindowName: '_self')
      : launchUrl(url, mode: LaunchMode.inAppBrowserView);

  @override
  Future<void> close() async {
    if (kIsWeb) return;
    if (await supportsCloseForLaunchMode(LaunchMode.inAppBrowserView)) {
      await closeInAppWebView();
    }
  }
}
