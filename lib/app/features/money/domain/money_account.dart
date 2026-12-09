/// The event's Stripe account status (Spec #321 Req 5; #329), from
/// `events/{id}/moneyAccount/current`, which money.read reads.
enum StripeStatus {
  notConnected,
  pending,
  ready;

  /// A missing document or unknown value is Not connected.
  static StripeStatus parse(Object? raw) =>
      values.where((s) => s.name == raw).firstOrNull ?? notConnected;
}

/// What `startStripeOnboarding` answers: the status, and Stripe's page to
/// open unless the account is already Ready.
typedef StripeOnboarding = ({StripeStatus status, String? url});
