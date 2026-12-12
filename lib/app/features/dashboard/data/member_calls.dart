import 'dart:convert';
import 'dart:typed_data';

import 'package:crewpoint_app/app/features/dashboard/domain/models/expense_access.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:crewpoint_app/app/features/dashboard/domain/models/invite.dart';
import 'package:crewpoint_app/app/features/registration/domain/public_event.dart';
import 'package:crewpoint_app/app/features/registration/domain/my_registration.dart';
import 'package:crewpoint_app/app/features/registration/domain/registration_form.dart';
import 'package:crewpoint_app/app/features/money/domain/group_money.dart';
import 'package:crewpoint_app/app/features/money/domain/money_account.dart';
import 'package:crewpoint_app/app/features/money/domain/my_money.dart';
import 'package:crewpoint_app/app/features/participants/domain/models/category.dart';
import 'package:crewpoint_app/app/features/participants/domain/models/category_preview.dart';
import 'package:crewpoint_app/app/features/money/domain/money_settings.dart';
import 'package:crewpoint_app/app/features/money/domain/pricing.dart';
import 'package:crewpoint_app/app/features/registration/domain/registration_settings.dart';
import 'package:crewpoint_app/app/features/registration/domain/rsvp.dart';
import 'package:crewpoint_app/app/features/registration/domain/committee.dart';
import 'package:crewpoint_app/app/features/registration/domain/duplicates.dart';
import 'package:crewpoint_app/app/features/registration/domain/waitlist.dart';
import 'package:crewpoint_app/app/features/registration/domain/waivers.dart';

/// What linking a signed-in account found (Req 46): events it was linked
/// in, events where an organizer must decide, and whether the email still
/// needs verifying.
typedef LinkResult = ({
  List<String> linked,
  List<String> asked,
  bool unverified,
});

/// Why a known invite link cannot be used (#238): `expired`, `off` or
/// `used`, from the `not-found` error's details. Null for an unknown code.
String? unusableInviteReason(FirebaseFunctionsException e) {
  final details = e.details;
  if (e.code != 'not-found' || details is! Map) return null;
  final reason = details['reason'];
  return reason is String ? reason : null;
}

/// What an invite link leads to, before joining (Req 47, `/join/:code`).
typedef InvitePreview = ({
  String eventId,
  String title,
  String roleName,
  bool open,

  /// Why it cannot be joined: `draft`, `ended` or `archived`.
  String? reason,
  bool alreadyMember,
  bool full,
  DateTime? startDate,
  bool dateOnly,
});

/// The callables that change who is in an event and what they may do. A seam,
/// so tests never reach Firebase. The server checks every permission.
abstract interface class MemberCalls {
  /// Replaces [uid]'s roles. Needs `roles.manage`.
  Future<void> setMemberRoles({
    required String eventId,
    required String uid,
    required List<String> roleIds,
  });

  /// Saves the event's own version of a preset, or a custom role.
  Future<void> saveEventRole({
    required String eventId,
    required String roleId,
    required String name,
    required List<String> permissions,
  });

  /// Resets an edited preset, or deletes a custom role nobody holds.
  Future<void> deleteEventRole({
    required String eventId,
    required String roleId,
  });

  /// The event's member invite links, newest first (#238). Needs
  /// `members.manage`.
  Future<List<InviteLink>> listInviteLinks(String eventId);

  /// A new invite link into [roleId], expiring at [expiresAt] or the
  /// template's default, working for one join when [singleUse] (#238).
  Future<InviteLink> createInviteLink({
    required String eventId,
    required String roleId,
    DateTime? expiresAt,
    bool singleUse = false,
  });

  /// Changes when [code] expires, keeping the code (Req 56).
  Future<InviteLink> setInviteLinkExpiry({
    required String eventId,
    required String code,
    required DateTime expiresAt,
  });

  /// Turns [code] off for good (#238).
  Future<InviteLink> turnOffInviteLink({
    required String eventId,
    required String code,
  });

  /// What [code] leads to. Throws `not-found` for an unknown or expired code.
  Future<InvitePreview> previewInvite(String code);

  /// Joins with [code] and returns the event's ID.
  Future<String> joinEvent(String code);

  /// Removes [uid] from the event, or leaves it when [uid] is the caller.
  Future<void> removeMember({required String eventId, required String uid});

  /// Creates a crew, or renames one. Needs `members.manage`.
  Future<void> saveCrew({
    required String eventId,
    required String crewId,
    required String name,
  });

  /// Sets exactly who is in a crew.
  Future<void> setCrewMembers({
    required String eventId,
    required String crewId,
    required List<String> uids,
  });

  /// Deletes a crew, taking it off people and tasks.
  Future<void> deleteCrew({required String eventId, required String crewId});

  /// The Owner offers ownership to [toUid] (Req 30).
  Future<void> offerOwnership({required String eventId, required String toUid});

  /// The person offered becomes Owner, and the old owner a Co-owner.
  Future<void> acceptOwnership({required String eventId});

  /// The Owner withdraws the offer, or the person offered declines it.
  Future<void> cancelOwnershipOffer({required String eventId});

  /// Creates a group of participants, or renames one. Needs
  /// `participants.edit` (Req 40).
  Future<void> saveGroup({
    required String eventId,
    required String groupId,
    required String name,
  });

  /// Sets exactly which members are a group's linked adults (Req 26b).
  Future<void> setGroupAdults({
    required String eventId,
    required String groupId,
    required List<String> uids,
  });

  /// Deletes an empty group.
  Future<void> deleteGroup({required String eventId, required String groupId});

  /// Cancels groups a re-import listed as missing (Req 45). Needs
  /// `participants.import`.
  Future<void> cancelImportedGroups({
    required String eventId,
    required String jobId,
    required List<String> groupIds,
  });

  /// Chooses who reads every expense (Req 38). Needs `event.manage`.
  Future<void> setExpenseAccess({
    required String eventId,
    required ExpenseAccess access,
  });

  /// Links the signed-in account to its own participant records by verified
  /// email (Req 46). Safe to repeat.
  Future<LinkResult> linkMyParticipants();

  /// Settles an ambiguous link (Req 46): one adult record, one group when
  /// only children matched, or not a match. Needs `participants.edit` and
  /// `participants.readPrivate`.
  Future<void> resolveLinkRequest({
    required String eventId,
    required String uid,
    String? participantId,
    String? groupId,
    bool dismiss = false,
  });

  /// Counts the event now (Req 52), into `stats/current`. Needs
  /// `counts.read`.
  Future<void> recalculateCounts(String eventId);

  /// The roster as CSV (Req 53). Private answers and birth dates only with
  /// [includePrivate], which needs `participants.readPrivate`. Needs
  /// `reports.export`.
  Future<String> exportRoster(String eventId, {bool includePrivate = false});

  /// Counts now and keeps the numbers with the date (Req 54). Needs
  /// `reports.export`.
  Future<void> freezeCounts(String eventId, {String? label});

  /// Keeps the event's configuration as the caller's own template (Req 65).
  /// Needs `event.manage`.
  Future<void> saveAsTemplate(String eventId, String name);

  /// Saves how the event registers and its capacity (#239), checked on the
  /// server against its fields and roles. Needs `event.manage`.
  Future<void> saveRegistrationSettings({
    required String eventId,
    required RegistrationSettings settings,
    required int? capacity,
  });

  /// Saves the event's money settings (Spec #321 Req 44, #325), checked on
  /// the server against its categories, sessions and currency. Needs
  /// `money.refund`. Turning on "Payment needed to confirm" without a Ready
  /// Stripe account throws `failed-precondition` with `details.reason`
  /// `stripeNotReady`.
  Future<void> saveMoneySettings({
    required String eventId,
    required MoneySettings settings,
  });

  /// Claims [slug] for the event's public link, or releases it with null,
  /// returning the name as kept. A name another event holds throws
  /// `already-exists` with `details.reason` `taken`. Needs `event.manage`.
  Future<String?> claimEventSlug({required String eventId, String? slug});

  /// The public event page for [slug] (#240), for anyone, signed in or
  /// not. Throws `not-found` for an unknown name, and `resource-exhausted`
  /// with `details.reason` `rateLimited` when one address opens too many.
  Future<PublicEvent> getEventPage(String slug);

  /// What the registration form for [slug] asks (#242), for a signed-in
  /// visitor. Throws `failed-precondition` (`notOpen`, `closed`) or
  /// `permission-denied` (`invitedOnly`) with `details.reason`.
  ///
  /// [complete] opens a "complete your registration" link (#249) for a
  /// group the organizer added; it throws with `details.reason`
  /// `completionEmail`, `completionUsed` or `completionNotFound`.
  Future<RegistrationFormSpec> getRegistrationForm(
    String slug, {
    String? complete,
  });

  /// Sends a group added by hand a link to complete its registration, to
  /// [email] (#249). Needs `registrations.manage`.
  Future<void> sendCompletionLink({
    required String eventId,
    required String groupId,
    required String email,
  });

  /// Submits a registration (#242), [payload] as
  /// [RegistrationFormSpec.toSubmitMap] makes it. A repeat with the same
  /// `submissionId` returns the first result.
  Future<SubmitResult> submitRegistration(Map<String, Object?> payload);

  /// The fee the server would store for the form as typed (Spec #321 Req
  /// 13, #326): the same payload as Submit; null for an event without
  /// prices. Writes nothing.
  Future<Fee?> quoteFee(Map<String, Object?> payload);

  /// "My registration" for [slug] (#242): the caller's registration, as
  /// its contact or a linked adult, or none.
  Future<MyRegistrationView> getMyRegistration(String slug);

  /// Saves the server copy of a registration form as typed (#243),
  /// [savedAt] the device's time; returns the time of the copy kept, which
  /// is newer than [savedAt] when another device saved since.
  Future<DateTime> saveRegistrationDraft({
    required String slug,
    required Map<String, Object?> draft,
    required DateTime savedAt,
  });

  /// Saves changes to the caller's registration (#244), [payload] as
  /// [RegistrationFormSpec.toSubmitMap] makes it, people with their IDs;
  /// returns how many fields changed. Throws `failed-precondition` with
  /// `details.reason` `noRoom` or `closed`.
  Future<int> updateRegistration(Map<String, Object?> payload);

  /// Adds or changes a waiver (#246), with `event.manage`; returns its ID.
  /// A changed title or text makes a new version.
  Future<String> saveWaiver({
    required String eventId,
    String? waiverId,
    required LocalText title,
    required LocalText text,
    required WaiverAppliesTo appliesTo,
    required bool required,
    required bool requireLatest,
  });

  /// Accepts waivers for people in the caller's registration (#246), as
  /// `(participantId, waiverId)` pairs, at any time; returns how many were
  /// new.
  Future<int> acceptWaivers({
    required String slug,
    required List<({String participantId, String waiverId})> acceptances,
  });

  /// Emails each registration with someone missing a waiver (#246), with
  /// `registrations.manage`; returns how many were sent.
  Future<int> sendWaiverReminders(String eventId);

  /// Accepts (`submitted`) or declines (`cancelled`) the caller's open
  /// waitlist offer (#248); returns the new status. Throws
  /// `failed-precondition` with `details.reason` `expired` or `noOffer`.
  Future<String> respondToOffer({required String slug, required bool accept});

  /// Invites another adult of the caller's group to link their account
  /// (#251), by [email] (emailed) or [phone] (the link comes back to share
  /// from the caller's own phone). Throws `failed-precondition` or
  /// `invalid-argument` with `details.reason`.
  Future<GroupInviteSent> inviteGroupAdult({
    required String slug,
    required String participantId,
    String? email,
    String? phone,
  });

  /// Accepts an invite to a group (#251); returns the group's name.
  /// Refusals carry `details.reason`: `inviteNotFound`, `inviteUsed`,
  /// `inviteExpired`, `inviteWrongAccount`, `closed`.
  Future<String> acceptGroupInvite({
    required String slug,
    required String inviteId,
  });

  /// The contact takes a linked adult off the group (#251).
  Future<void> removeGroupAdult({required String slug, required String uid});

  /// The contact hands the contact role to another linked adult (#251).
  Future<void> handOverContact({required String slug, required String uid});

  /// The waitlist and places, for `registrations.manage` (#248).
  Future<WaitlistView> getWaitlist(String eventId);

  /// My registrations not confirmed yet, waitlisted or pending, for home
  /// (#292), events soonest first.
  Future<List<WaitingRegistration>> getMyWaitingRegistrations();

  /// The Registration summary, for `registrations.manage` (#249).
  Future<RegistrationSummary> getRegistrationSummary(String eventId);

  /// Approves, waitlists or reinstates a registration (#249); returns the
  /// new status. Past capacity it throws `failed-precondition` with
  /// `details.reason` `overCapacity` and `over`, unless
  /// [confirmOverCapacity].
  Future<String> manageRegistration({
    required String eventId,
    required String registrationId,
    required RegistrationAction action,
    bool confirmOverCapacity = false,
  });

  /// Cancels a registration as the committee (`cancelRegistration` by ID).
  Future<void> cancelRegistrationById({
    required String slug,
    required String registrationId,
  });

  /// Sends a registration's confirmation again (#249).
  Future<void> resendConfirmation({
    required String eventId,
    required String registrationId,
  });

  /// Emails each unsent draft's contact before the deadline (#249);
  /// returns how many were sent.
  Future<int> sendClosingReminder(String eventId);

  /// A group's registration (null for one added by hand, #249) and, for
  /// money.read, its money (#327). Opens with `registrations.manage` or
  /// money.read.
  Future<GroupRegistrationView> getGroupRegistration({
    required String eventId,
    required String groupId,
  });

  /// Records cash or a check received (Spec #321 Req 22, #327); a check
  /// needs its [reference]. Needs money.record. [idempotencyKey] is made
  /// once per payment, so a retry records nothing new. Refusals carry
  /// `details.reason`: `invalid`, `notPriced` or `wrongStatus`.
  Future<void> recordPayment({
    required String eventId,
    required String registrationId,
    required int amount,
    required String method,
    String? reference,
    required String idempotencyKey,
  });

  /// Changes a group's fee by [amount] cents (negative for a discount)
  /// with a [reason] (Req 10). Needs money.record.
  Future<void> adjustFee({
    required String eventId,
    required String registrationId,
    required int amount,
    required String reason,
    required String idempotencyKey,
  });

  /// Marks a group No fee, or owing its fee again (Req 10). Needs
  /// money.record.
  Future<void> setNoFee({
    required String eventId,
    required String registrationId,
    required bool on,
    String? reason,
    required String idempotencyKey,
  });

  /// Prices the chosen registrations by today's rules (Req 9); returns how
  /// many changed. Needs money.refund.
  Future<int> applyNewPrices({
    required String eventId,
    required List<String> registrationIds,
    required String idempotencyKey,
  });

  /// The Owner connects the event's Stripe account (Spec #321 Req 5,
  /// #329): its status, and Stripe's onboarding page to open unless it is
  /// already Ready. A new account needs [country] (`US`, `CA` or `GB`),
  /// which Stripe can never change. Refusals carry `details.reason`:
  /// `currencyUnsupported`, `countryRequired`, `stripeUnavailable`.
  Future<StripeOnboarding> startStripeOnboarding(
    String eventId, {
    String? country,
  });

  /// The Owner stops CrewPoint using the event's Stripe account (#329).
  Future<void> disconnectStripe(String eventId);

  /// Opens (or reopens) a card payment page for the caller's registration
  /// (#330): [amount] in cents, or null for the Amount to pay; [returnTo]
  /// `web` or `app`. Refusals carry `details.reason`: `cardUnavailable`,
  /// `nothingDue`, `wrongStatus`, `notPriced`, `tooMuch`, `partsOff`,
  /// `belowMinimum`, `paymentProcessing`, `stripeUnavailable`.
  Future<({String url, int amount})> startCheckout({
    required String slug,
    int? amount,
    required String returnTo,
  });

  /// Sets the caller's donation still to send to [amount] cents (Spec #321
  /// Req 29b, #331): 0 removes it, and [processingHelp] adds help with
  /// processing fees worked out again. Expires an open payment page.
  /// Returns the new Amount to pay. Refusals carry `details.reason`:
  /// `invalid`, `notRegistered`, `wrongStatus`, `notPriced`, `donationOff`,
  /// `paymentProcessing`, `stripeUnavailable`.
  Future<int> setDonation({
    required String slug,
    required int amount,
    bool processingHelp = false,
  });

  /// A receipt's PDF (Spec #321 Req 37, #332): by [slug] for the group's
  /// contact or a linked adult, or by [eventId] for them or money.read.
  /// Refusals carry `details.reason`: `invalid`, `notFound`, `notAllowed`.
  Future<({String filename, Uint8List pdf})> getReceipt({
    String? slug,
    String? eventId,
    required String number,
  });

  /// Cancels the caller's own registration (`cancelRegistration` by slug,
  /// #333); returns the refund the policy asks back for them, in cents, or
  /// null when nothing was paid. Refusals carry `details.reason`: `closed`,
  /// `alreadyCancelled`.
  Future<int?> cancelMyRegistration(String slug);

  /// Refunds a registration (Spec #321 Req 33, #333): [amount] cents by
  /// [method] (`card` to the original card through Stripe, or `cash`,
  /// `check`, `zelle` recorded with a [reference]), [donationPart] of it
  /// from the donation. Needs money.refund. Refusals carry
  /// `details.reason`: `invalid`, `notPaid`, `tooMuch`, `cardTooMuch`,
  /// `refundInProgress`, `stripeUnavailable`.
  Future<void> issueRefund({
    required String eventId,
    required String registrationId,
    required int amount,
    required String method,
    int donationPart = 0,
    String? reference,
    String? reason,
    required String idempotencyKey,
  });

  /// Closes a cancellation's refund request without refunding, with a
  /// [reason] (Req 33c). Needs money.refund. Refusal `noRequest`.
  Future<void> dismissRefundRequest({
    required String eventId,
    required String registrationId,
    required String reason,
  });

  /// Every group owing a refund or with an open request (Req 33c, 35).
  /// Needs money.read.
  Future<RefundsDue> getRefundsDue(String eventId);

  /// The Owner cancels the event (Req 35, #333): every registration is
  /// cancelled and paying groups get full refund requests. Returns how
  /// many were cancelled and how many have a refund due.
  Future<({int cancelled, int refundsDue})> cancelEvent(String eventId);

  /// Who would move to another age group if the event's age groups became
  /// [categories] (#351). Writes nothing. Needs `event.manage`.
  Future<CategoryPreview> previewCategories({
    required String eventId,
    required List<EventCategory> categories,
  });

  /// Saves the event's age groups (#351): people already in it [existing]
  /// keep theirs or move, and when moving, their [fees] stay or follow
  /// (`update` needs money.refund, else `details.reason` `feesNeedRefund`).
  /// Returns how many people moved.
  Future<int> saveCategories({
    required String eventId,
    required List<EventCategory> categories,
    ExistingPeople existing = ExistingPeople.keep,
    MovedFees fees = MovedFees.keep,
  });

  /// "I paid by Zelle" or "I'm mailing a check" (Spec #321 Req 20, #328):
  /// the contact or a linked adult reports a payment, Pending until Finance
  /// decides. [sentOn] is `YYYY-MM-DD`; a check needs [checkNumber].
  /// Refusals carry `details.reason`: `invalid` (with `problems`),
  /// `notRegistered`, `wrongStatus` or `notPriced`.
  Future<void> reportPayment({
    required String slug,
    required ReportMethod method,
    required int amount,
    required String sentOn,
    String? senderName,
    String? checkNumber,
    required String idempotencyKey,
  });

  /// Confirms a report with the [amount] actually received (Req 21),
  /// [donationPart] of it toward the donation (else fee first). Needs
  /// money.record.
  Future<void> confirmPaymentReport({
    required String eventId,
    required String reportId,
    required int amount,
    int? donationPart,
  });

  /// Rejects a report with a [reason] (Req 21); the family is emailed.
  /// Needs money.record.
  Future<void> rejectPaymentReport({
    required String eventId,
    required String reportId,
    required String reason,
  });

  /// The open likely-duplicate pairs, for `registrations.manage` (#250).
  Future<List<DuplicatePair>> getDuplicates(String eventId);

  /// "Not a duplicate": closes the pair for good (#250).
  Future<void> clearDuplicate({
    required String eventId,
    required String pairId,
  });

  /// Merges [mergeId] into [keepId] (#250), [same] pairing people who are
  /// one person. Throws `failed-precondition` with `details.reason`
  /// `wrongStatus` when either is no longer live.
  Future<void> mergeRegistrations({
    required String eventId,
    required String keepId,
    required String mergeId,
    required List<({String keep, String merge})> same,
  });

  /// Withdraws, extends by [hours], or makes an offer by hand (#248).
  /// Throws `failed-precondition` with `details.reason` `noRoom` when the
  /// group does not fit.
  Future<void> manageOffer({
    required String eventId,
    required String registrationId,
    required OfferAction action,
    int? hours,
  });

  /// What a personal link shows (#252), for anyone with it, signed in or
  /// not. Throws `not-found` with `details.reason` `invalid` for a missing,
  /// wrong or turned-off link, and `resource-exhausted` (`rateLimited`).
  Future<RsvpView> getRsvp(String token);

  /// Saves a party's answers from its personal link: [answers] is
  /// [RsvpDraft.toSaveMap]. Refusals carry `details.reason`: `invalid`,
  /// `rateLimited`, `notOpen`, `closed`, or `invalid` with `problems`.
  Future<RsvpSaved> saveRsvp(Map<String, Object?> answers);

  /// A group's personal link, for `registrations.manage` (#252).
  Future<RsvpLinkState> getRsvpLink({
    required String eventId,
    required String groupId,
  });

  /// Makes, replaces or turns off a group's personal link, or sets its
  /// extra guests (null for the event's number). Refusals carry
  /// `details.reason`: `noPeople`, `registered`, `noLink`.
  Future<RsvpLinkState> manageRsvpLink({
    required String eventId,
    required String groupId,
    required RsvpLinkAction action,
    int? extraGuests,
  });

  /// "Create links for all invited groups" (#253): a link for every group
  /// with people that has none and did not register through the form.
  Future<({int created, int kept})> createRsvpLinks(String eventId);

  /// Every group with a personal link, its delivery state and contact
  /// (emails and phones only with `participants.readPrivate`).
  Future<RsvpLinkList> listRsvpLinks(String eventId);

  /// Emails the invitation to [groupId] (again, if sent before), or with
  /// none to every group with an email not yet sent one. Refusals for one
  /// group carry `details.reason`: `noLink`, `noEmail`.
  Future<RsvpSendResult> sendRsvpInvitations(String eventId, {String? groupId});

  /// "Remind those who haven't answered" (Req 50).
  Future<RsvpSendResult> remindRsvp(String eventId);
}

class FirebaseMemberCalls implements MemberCalls {
  const FirebaseMemberCalls();

  Future<Map<String, dynamic>> _call(
    String name,
    Map<String, Object?> data,
  ) async {
    final result = await FirebaseFunctions.instance
        .httpsCallable(
          name,
          options: HttpsCallableOptions(timeout: const Duration(seconds: 30)),
        )
        .call<Map<String, dynamic>>(data);
    return result.data;
  }

  @override
  Future<void> setMemberRoles({
    required String eventId,
    required String uid,
    required List<String> roleIds,
  }) => _call('setMemberRoles', {
    'eventId': eventId,
    'targetUserId': uid,
    'roleIds': roleIds,
  });

  @override
  Future<void> saveEventRole({
    required String eventId,
    required String roleId,
    required String name,
    required List<String> permissions,
  }) => _call('saveEventRole', {
    'eventId': eventId,
    'roleId': roleId,
    'name': name,
    'permissions': permissions,
  });

  @override
  Future<void> deleteEventRole({
    required String eventId,
    required String roleId,
  }) => _call('deleteEventRole', {'eventId': eventId, 'roleId': roleId});

  @override
  Future<List<InviteLink>> listInviteLinks(String eventId) async {
    final data = await _call('listInviteLinks', {'eventId': eventId});
    return [
      for (final l in (data['links'] as List?) ?? const [])
        if (l is Map) InviteLink.fromMap(l),
    ];
  }

  @override
  Future<InviteLink> createInviteLink({
    required String eventId,
    required String roleId,
    DateTime? expiresAt,
    bool singleUse = false,
  }) async => InviteLink.fromMap(
    await _call('createInviteLink', {
      'eventId': eventId,
      'roleId': roleId,
      if (expiresAt != null) 'expiresAt': expiresAt.millisecondsSinceEpoch,
      'singleUse': singleUse,
    }),
  );

  @override
  Future<InviteLink> setInviteLinkExpiry({
    required String eventId,
    required String code,
    required DateTime expiresAt,
  }) async => InviteLink.fromMap(
    await _call('updateInviteLink', {
      'eventId': eventId,
      'code': code,
      'expiresAt': expiresAt.millisecondsSinceEpoch,
    }),
  );

  @override
  Future<InviteLink> turnOffInviteLink({
    required String eventId,
    required String code,
  }) async => InviteLink.fromMap(
    await _call('updateInviteLink', {
      'eventId': eventId,
      'code': code,
      'turnOff': true,
    }),
  );

  @override
  Future<InvitePreview> previewInvite(String code) async {
    final data = await _call('previewInvite', {'code': code});
    final start = data['startDate'];
    return (
      eventId: data['eventId'] as String,
      title: data['title'] as String? ?? '',
      roleName: data['roleName'] as String? ?? '',
      open: data['open'] == true,
      reason: data['reason'] as String?,
      alreadyMember: data['alreadyMember'] == true,
      full: data['full'] == true,
      startDate: start is num
          ? DateTime.fromMillisecondsSinceEpoch(start.toInt(), isUtc: true)
          : null,
      dateOnly: data['dateOnly'] == true,
    );
  }

  @override
  Future<String> joinEvent(String code) async {
    final data = await _call('joinEvent', {'joinCode': code});
    return data['eventId'] as String;
  }

  @override
  Future<void> removeMember({required String eventId, required String uid}) =>
      _call('removeEventMember', {'eventId': eventId, 'targetUserId': uid});

  @override
  Future<void> saveCrew({
    required String eventId,
    required String crewId,
    required String name,
  }) => _call('saveCrew', {'eventId': eventId, 'crewId': crewId, 'name': name});

  @override
  Future<void> setCrewMembers({
    required String eventId,
    required String crewId,
    required List<String> uids,
  }) => _call('setCrewMembers', {
    'eventId': eventId,
    'crewId': crewId,
    'uids': uids,
  });

  @override
  Future<void> deleteCrew({required String eventId, required String crewId}) =>
      _call('deleteCrew', {'eventId': eventId, 'crewId': crewId});

  @override
  Future<void> offerOwnership({
    required String eventId,
    required String toUid,
  }) => _call('offerOwnership', {'eventId': eventId, 'toUid': toUid});

  @override
  Future<void> acceptOwnership({required String eventId}) =>
      _call('acceptOwnership', {'eventId': eventId});

  @override
  Future<void> cancelOwnershipOffer({required String eventId}) =>
      _call('cancelOwnershipOffer', {'eventId': eventId});

  @override
  Future<void> saveGroup({
    required String eventId,
    required String groupId,
    required String name,
  }) => _call('saveGroup', {
    'eventId': eventId,
    'groupId': groupId,
    'name': name,
  });

  @override
  Future<void> setGroupAdults({
    required String eventId,
    required String groupId,
    required List<String> uids,
  }) => _call('setGroupAdults', {
    'eventId': eventId,
    'groupId': groupId,
    'uids': uids,
  });

  @override
  Future<void> deleteGroup({
    required String eventId,
    required String groupId,
  }) => _call('deleteGroup', {'eventId': eventId, 'groupId': groupId});

  @override
  Future<void> cancelImportedGroups({
    required String eventId,
    required String jobId,
    required List<String> groupIds,
  }) => _call('cancelImportedGroups', {
    'eventId': eventId,
    'jobId': jobId,
    'groupIds': groupIds,
  });

  @override
  Future<void> setExpenseAccess({
    required String eventId,
    required ExpenseAccess access,
  }) =>
      _call('setExpenseAccess', {'eventId': eventId, 'access': access.toMap()});

  @override
  Future<LinkResult> linkMyParticipants() async {
    final data = await _call('linkMyParticipants', const {});
    List<String> ids(Object? v) =>
        v is List ? v.whereType<String>().toList() : const [];
    return (
      linked: ids(data['linked']),
      asked: ids(data['asked']),
      unverified: data['unverified'] == true,
    );
  }

  @override
  Future<void> resolveLinkRequest({
    required String eventId,
    required String uid,
    String? participantId,
    String? groupId,
    bool dismiss = false,
  }) => _call('resolveLinkRequest', {
    'eventId': eventId,
    'uid': uid,
    'participantId': ?participantId,
    'groupId': ?groupId,
    if (dismiss) 'dismiss': true,
  });

  @override
  Future<void> recalculateCounts(String eventId) =>
      _call('recalculateCounts', {'eventId': eventId});

  @override
  Future<String> exportRoster(
    String eventId, {
    bool includePrivate = false,
  }) async {
    final data = await _call('exportRoster', {
      'eventId': eventId,
      'includePrivate': includePrivate,
    });
    return data['csv'] as String? ?? '';
  }

  @override
  Future<void> freezeCounts(String eventId, {String? label}) =>
      _call('freezeCounts', {'eventId': eventId, 'label': ?label});

  @override
  Future<void> saveAsTemplate(String eventId, String name) =>
      _call('saveAsTemplate', {'eventId': eventId, 'name': name});

  @override
  Future<void> saveRegistrationSettings({
    required String eventId,
    required RegistrationSettings settings,
    required int? capacity,
  }) => _call('saveRegistrationSettings', {
    'eventId': eventId,
    'registration': settings.toCallMap(),
    'capacity': capacity,
  });

  @override
  Future<void> saveMoneySettings({
    required String eventId,
    required MoneySettings settings,
  }) => _call('saveMoneySettings', {
    'eventId': eventId,
    'money': settings.toMap(),
  });

  @override
  Future<String?> claimEventSlug({
    required String eventId,
    String? slug,
  }) async {
    final data = await _call('claimEventSlug', {
      'eventId': eventId,
      'slug': slug,
    });
    return data['slug'] as String?;
  }

  @override
  Future<PublicEvent> getEventPage(String slug) async =>
      PublicEvent.fromMap(await _call('getEventPage', {'slug': slug}));

  @override
  Future<RegistrationFormSpec> getRegistrationForm(
    String slug, {
    String? complete,
  }) async => RegistrationFormSpec.fromMap(
    await _call('getRegistrationForm', {'slug': slug, 'complete': ?complete}),
  );

  @override
  Future<void> sendCompletionLink({
    required String eventId,
    required String groupId,
    required String email,
  }) => _call('sendCompletionLink', {
    'eventId': eventId,
    'groupId': groupId,
    'email': email,
  });

  @override
  Future<SubmitResult> submitRegistration(Map<String, Object?> payload) async =>
      SubmitResult.fromMap(await _call('submitRegistration', payload));

  @override
  Future<Fee?> quoteFee(Map<String, Object?> payload) async =>
      feeFromMap((await _call('quoteFee', payload))['fee'])?.fee;

  @override
  Future<MyRegistrationView> getMyRegistration(String slug) async =>
      MyRegistrationView.fromMap(
        await _call('getMyRegistration', {'slug': slug}),
      );
  @override
  Future<DateTime> saveRegistrationDraft({
    required String slug,
    required Map<String, Object?> draft,
    required DateTime savedAt,
  }) async {
    final data = await _call('saveRegistrationDraft', {
      'slug': slug,
      'draft': draft,
      'savedAt': savedAt.millisecondsSinceEpoch,
    });
    return DateTime.fromMillisecondsSinceEpoch(
      (data['savedAt'] as num).toInt(),
      isUtc: true,
    );
  }

  @override
  Future<int> updateRegistration(Map<String, Object?> payload) async =>
      ((await _call('updateRegistration', payload))['changed'] as num?)
          ?.toInt() ??
      0;

  @override
  Future<String> saveWaiver({
    required String eventId,
    String? waiverId,
    required LocalText title,
    required LocalText text,
    required WaiverAppliesTo appliesTo,
    required bool required,
    required bool requireLatest,
  }) async =>
      (await _call('saveWaiver', {
            'eventId': eventId,
            'waiverId': ?waiverId,
            'title': title.toMap(),
            'text': text.toMap(),
            'appliesTo': appliesTo.toMap(),
            'required': required,
            'requireLatest': requireLatest,
          }))['waiverId']
          as String? ??
      '';

  @override
  Future<int> acceptWaivers({
    required String slug,
    required List<({String participantId, String waiverId})> acceptances,
  }) async =>
      ((await _call('acceptWaivers', {
                'slug': slug,
                'acceptances': [
                  for (final a in acceptances)
                    {'participantId': a.participantId, 'waiverId': a.waiverId},
                ],
              }))['accepted']
              as num?)
          ?.toInt() ??
      0;

  @override
  Future<int> sendWaiverReminders(String eventId) async =>
      ((await _call('sendWaiverReminders', {'eventId': eventId}))['sent']
              as num?)
          ?.toInt() ??
      0;

  @override
  Future<String> respondToOffer({
    required String slug,
    required bool accept,
  }) async =>
      (await _call('respondToOffer', {
            'slug': slug,
            'accept': accept,
          }))['status']
          as String? ??
      '';

  @override
  Future<GroupInviteSent> inviteGroupAdult({
    required String slug,
    required String participantId,
    String? email,
    String? phone,
  }) async => GroupInviteSent.fromMap(
    await _call('inviteGroupAdult', {
      'slug': slug,
      'participantId': participantId,
      'email': ?email,
      'phone': ?phone,
    }),
  );

  @override
  Future<String> acceptGroupInvite({
    required String slug,
    required String inviteId,
  }) async =>
      (await _call('acceptGroupInvite', {
            'slug': slug,
            'inviteId': inviteId,
          }))['groupName']
          as String? ??
      '';

  @override
  Future<void> removeGroupAdult({
    required String slug,
    required String uid,
  }) async {
    await _call('removeGroupAdult', {'slug': slug, 'uid': uid});
  }

  @override
  Future<void> handOverContact({
    required String slug,
    required String uid,
  }) async {
    await _call('handOverContact', {'slug': slug, 'uid': uid});
  }

  @override
  Future<WaitlistView> getWaitlist(String eventId) async =>
      WaitlistView.fromMap(await _call('getWaitlist', {'eventId': eventId}));

  @override
  Future<RegistrationSummary> getRegistrationSummary(String eventId) async =>
      RegistrationSummary.fromMap(
        await _call('getRegistrationSummary', {'eventId': eventId}),
      );

  @override
  Future<String> manageRegistration({
    required String eventId,
    required String registrationId,
    required RegistrationAction action,
    bool confirmOverCapacity = false,
  }) async =>
      (await _call('manageRegistration', {
            'eventId': eventId,
            'registrationId': registrationId,
            'action': action.name,
            'confirmOverCapacity': confirmOverCapacity,
          }))['status']
          as String? ??
      '';

  @override
  Future<void> cancelRegistrationById({
    required String slug,
    required String registrationId,
  }) => _call('cancelRegistration', {
    'slug': slug,
    'registrationId': registrationId,
  });

  @override
  Future<void> resendConfirmation({
    required String eventId,
    required String registrationId,
  }) => _call('resendConfirmation', {
    'eventId': eventId,
    'registrationId': registrationId,
  });

  @override
  Future<int> sendClosingReminder(String eventId) async =>
      ((await _call('sendClosingReminder', {'eventId': eventId}))['sent']
              as num?)
          ?.toInt() ??
      0;

  @override
  Future<GroupRegistrationView> getGroupRegistration({
    required String eventId,
    required String groupId,
  }) async => GroupRegistrationView.fromMap(
    await _call('getGroupRegistration', {
      'eventId': eventId,
      'groupId': groupId,
    }),
  );

  @override
  Future<void> recordPayment({
    required String eventId,
    required String registrationId,
    required int amount,
    required String method,
    String? reference,
    required String idempotencyKey,
  }) => _call('recordPayment', {
    'eventId': eventId,
    'registrationId': registrationId,
    'amount': amount,
    'method': method,
    'reference': ?reference,
    'idempotencyKey': idempotencyKey,
  });

  @override
  Future<void> adjustFee({
    required String eventId,
    required String registrationId,
    required int amount,
    required String reason,
    required String idempotencyKey,
  }) => _call('adjustFee', {
    'eventId': eventId,
    'registrationId': registrationId,
    'amount': amount,
    'reason': reason,
    'idempotencyKey': idempotencyKey,
  });

  @override
  Future<void> setNoFee({
    required String eventId,
    required String registrationId,
    required bool on,
    String? reason,
    required String idempotencyKey,
  }) => _call('setNoFee', {
    'eventId': eventId,
    'registrationId': registrationId,
    'on': on,
    'reason': ?reason,
    'idempotencyKey': idempotencyKey,
  });

  @override
  Future<int> applyNewPrices({
    required String eventId,
    required List<String> registrationIds,
    required String idempotencyKey,
  }) async =>
      ((await _call('applyNewPrices', {
                'eventId': eventId,
                'registrationIds': registrationIds,
                'idempotencyKey': idempotencyKey,
              }))['changed']
              as num?)
          ?.toInt() ??
      0;

  @override
  Future<StripeOnboarding> startStripeOnboarding(
    String eventId, {
    String? country,
  }) async {
    final result = await _call('startStripeOnboarding', {
      'eventId': eventId,
      'country': ?country,
    });
    return (
      status: StripeStatus.parse(result['status']),
      url: result['url'] as String?,
    );
  }

  @override
  Future<void> disconnectStripe(String eventId) =>
      _call('disconnectStripe', {'eventId': eventId});

  @override
  Future<({String url, int amount})> startCheckout({
    required String slug,
    int? amount,
    required String returnTo,
  }) async {
    final result = await _call('startCheckout', {
      'slug': slug,
      'amount': ?amount,
      'returnTo': returnTo,
    });
    return (
      url: result['url'] as String,
      amount: (result['amount'] as num).toInt(),
    );
  }

  @override
  Future<int> setDonation({
    required String slug,
    required int amount,
    bool processingHelp = false,
  }) async {
    final result = await _call('setDonation', {
      'slug': slug,
      'amount': amount,
      'processingHelp': processingHelp,
    });
    return (result['amountToPay'] as num?)?.toInt() ?? 0;
  }

  @override
  Future<({String filename, Uint8List pdf})> getReceipt({
    String? slug,
    String? eventId,
    required String number,
  }) async {
    final result = await _call('getReceipt', {
      'slug': ?slug,
      'eventId': ?eventId,
      'number': number,
    });
    return (
      filename: result['filename'] as String? ?? '$number.pdf',
      pdf: base64Decode(result['pdf'] as String),
    );
  }

  @override
  Future<int?> cancelMyRegistration(String slug) async =>
      ((await _call('cancelRegistration', {'slug': slug}))['refundRequested']
              as num?)
          ?.toInt();

  @override
  Future<void> issueRefund({
    required String eventId,
    required String registrationId,
    required int amount,
    required String method,
    int donationPart = 0,
    String? reference,
    String? reason,
    required String idempotencyKey,
  }) => _call('issueRefund', {
    'eventId': eventId,
    'registrationId': registrationId,
    'amount': amount,
    'method': method,
    'donationPart': donationPart,
    'reference': ?reference,
    'reason': ?reason,
    'idempotencyKey': idempotencyKey,
  });

  @override
  Future<void> dismissRefundRequest({
    required String eventId,
    required String registrationId,
    required String reason,
  }) => _call('dismissRefundRequest', {
    'eventId': eventId,
    'registrationId': registrationId,
    'reason': reason,
  });

  @override
  Future<RefundsDue> getRefundsDue(String eventId) async =>
      RefundsDue.tryParse(await _call('getRefundsDue', {'eventId': eventId}));

  @override
  Future<({int cancelled, int refundsDue})> cancelEvent(String eventId) async {
    final result = await _call('cancelEvent', {'eventId': eventId});
    return (
      cancelled: (result['cancelled'] as num?)?.toInt() ?? 0,
      refundsDue: (result['refundsDue'] as num?)?.toInt() ?? 0,
    );
  }

  @override
  Future<CategoryPreview> previewCategories({
    required String eventId,
    required List<EventCategory> categories,
  }) async => CategoryPreview.fromMap(
    await _call('saveCategories', {
      'eventId': eventId,
      'categories': [for (final c in categories) c.toMap()],
      'preview': true,
    }),
  );

  @override
  Future<int> saveCategories({
    required String eventId,
    required List<EventCategory> categories,
    ExistingPeople existing = ExistingPeople.keep,
    MovedFees fees = MovedFees.keep,
  }) async =>
      ((await _call('saveCategories', {
                'eventId': eventId,
                'categories': [for (final c in categories) c.toMap()],
                'existing': existing.name,
                'fees': fees.name,
              }))['moved']
              as num?)
          ?.toInt() ??
      0;

  @override
  Future<void> reportPayment({
    required String slug,
    required ReportMethod method,
    required int amount,
    required String sentOn,
    String? senderName,
    String? checkNumber,
    required String idempotencyKey,
  }) => _call('reportPayment', {
    'slug': slug,
    'method': method.name,
    'amount': amount,
    'sentOn': sentOn,
    'senderName': ?senderName,
    'checkNumber': ?checkNumber,
    'idempotencyKey': idempotencyKey,
  });

  @override
  Future<void> confirmPaymentReport({
    required String eventId,
    required String reportId,
    required int amount,
    int? donationPart,
  }) => _call('confirmPaymentReport', {
    'eventId': eventId,
    'reportId': reportId,
    'amount': amount,
    'donationPart': ?donationPart,
  });

  @override
  Future<void> rejectPaymentReport({
    required String eventId,
    required String reportId,
    required String reason,
  }) => _call('rejectPaymentReport', {
    'eventId': eventId,
    'reportId': reportId,
    'reason': reason,
  });

  @override
  Future<List<DuplicatePair>> getDuplicates(String eventId) async => [
    for (final raw
        in ((await _call('getDuplicates', {'eventId': eventId}))['pairs']
                as List?) ??
            const [])
      ?DuplicatePair.tryParse(raw),
  ];

  @override
  Future<void> clearDuplicate({
    required String eventId,
    required String pairId,
  }) => _call('clearDuplicate', {'eventId': eventId, 'pairId': pairId});

  @override
  Future<void> mergeRegistrations({
    required String eventId,
    required String keepId,
    required String mergeId,
    required List<({String keep, String merge})> same,
  }) => _call('mergeRegistrations', {
    'eventId': eventId,
    'keepId': keepId,
    'mergeId': mergeId,
    'same': [
      for (final s in same) {'keep': s.keep, 'merge': s.merge},
    ],
  });

  @override
  Future<List<WaitingRegistration>> getMyWaitingRegistrations() async => [
    for (final raw
        in ((await _call('getMyWaitingRegistrations', {}))['registrations']
                as List?) ??
            const [])
      ?WaitingRegistration.tryParse(raw),
  ];

  @override
  Future<void> manageOffer({
    required String eventId,
    required String registrationId,
    required OfferAction action,
    int? hours,
  }) => _call('manageOffer', {
    'eventId': eventId,
    'registrationId': registrationId,
    'action': action.name,
    'hours': ?hours,
  });

  @override
  Future<RsvpView> getRsvp(String token) async =>
      RsvpView.fromMap(await _call('getRsvp', {'token': token}));

  @override
  Future<RsvpSaved> saveRsvp(Map<String, Object?> answers) async {
    final data = await _call('saveRsvp', answers);
    int n(String key) => (data[key] as num?)?.toInt() ?? 0;
    return (yes: n('yes'), maybe: n('maybe'), no: n('no'));
  }

  @override
  Future<RsvpLinkState> getRsvpLink({
    required String eventId,
    required String groupId,
  }) async => RsvpLinkState.fromMap(
    await _call('getRsvpLink', {'eventId': eventId, 'groupId': groupId}),
  );

  @override
  Future<RsvpLinkState> manageRsvpLink({
    required String eventId,
    required String groupId,
    required RsvpLinkAction action,
    int? extraGuests,
  }) async => RsvpLinkState.fromMap(
    await _call('manageRsvpLink', {
      'eventId': eventId,
      'groupId': groupId,
      'action': action.name,
      if (action == RsvpLinkAction.setExtraGuests) 'extraGuests': extraGuests,
    }),
  );

  static RsvpSendResult _sendResult(Map<String, dynamic> data) => (
    sent: (data['sent'] as num?)?.toInt() ?? 0,
    noEmail: (data['noEmail'] as num?)?.toInt() ?? 0,
  );

  @override
  Future<({int created, int kept})> createRsvpLinks(String eventId) async {
    final data = await _call('createRsvpLinks', {'eventId': eventId});
    return (
      created: (data['created'] as num?)?.toInt() ?? 0,
      kept: (data['kept'] as num?)?.toInt() ?? 0,
    );
  }

  @override
  Future<RsvpLinkList> listRsvpLinks(String eventId) async =>
      RsvpLinkList.fromMap(await _call('listRsvpLinks', {'eventId': eventId}));

  @override
  Future<RsvpSendResult> sendRsvpInvitations(
    String eventId, {
    String? groupId,
  }) async => _sendResult(
    await _call('sendRsvpInvitations', {
      'eventId': eventId,
      'groupId': ?groupId,
    }),
  );

  @override
  Future<RsvpSendResult> remindRsvp(String eventId) async =>
      _sendResult(await _call('remindRsvp', {'eventId': eventId}));
}
