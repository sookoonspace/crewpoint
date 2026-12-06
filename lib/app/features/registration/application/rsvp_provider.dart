import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:crewpoint_app/app/core/providers.dart';
import 'package:crewpoint_app/app/features/registration/domain/rsvp.dart';

/// What a personal link shows (#252), by its token. No automatic retry:
/// opens count against the link's rate limit, as the event page's do.
final rsvpProvider = FutureProvider.autoDispose.family<RsvpView, String>(
  (ref, token) => ref.watch(memberCallsProvider).getRsvp(token),
  retry: (_, _) => null,
);

/// A group's personal link, for `registrations.manage` (#252).
final rsvpLinkProvider = FutureProvider.autoDispose
    .family<RsvpLinkState, ({String eventId, String groupId})>(
      (ref, key) => ref
          .watch(memberCallsProvider)
          .getRsvpLink(eventId: key.eventId, groupId: key.groupId),
      retry: (_, _) => null,
    );

/// Every group's personal link with its delivery state (#253), for
/// `registrations.manage`; refreshed by invalidating it after a change.
final rsvpLinkListProvider = FutureProvider.autoDispose
    .family<RsvpLinkList, String>(
      (ref, eventId) => ref.watch(memberCallsProvider).listRsvpLinks(eventId),
      retry: (_, _) => null,
    );
