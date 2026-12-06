import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:crewpoint_app/app/core/providers.dart';
import 'package:crewpoint_app/app/features/registration/domain/committee.dart';
import 'package:crewpoint_app/app/features/registration/domain/rsvp.dart';

import 'package:crewpoint_app/app/features/registration/presentation/widgets/registration_status.dart';

import '../harness/fake_qr.dart';
import '../harness/fake_share_sheet.dart';
import '../harness/recording_file_exporter.dart';
import '../harness/roles_harness.dart';
import '../robots/roles_robot.dart';

/// #253 (Spec #233 Req 13b, 50, 64; WE-02): the committee gets personal
/// links to guests. The Registration summary shows links by Not sent, Sent,
/// Opened and Answered, each opening the list filtered to it; the list
/// makes links for every invited group, emails the invitations, reminds
/// those who haven't answered and exports a CSV; a group's sheet copies,
/// shares, shows the QR code and emails its link. The server side is in
/// `functions/test/registration/rsvpDelivery.test.ts`.
void main() {
  late RolesHarness harness;
  late FakeShareSheet share;
  late RecordingFileExporter exporter;
  const base = '/dashboard/event/${RolesHarness.eventId}';
  const k = 'registration.links';
  const e = 'events/${RolesHarness.eventId}';

  const shah = RsvpLinkRow(
    groupId: 'shah',
    groupName: 'Shah',
    link: 'https://crewpoint-dev.web.app/r/shahToken',
    delivery: RsvpDelivery.answered,
    contactName: 'Anil Shah',
    hasEmail: true,
    email: 'shah@example.com',
  );
  const patel = RsvpLinkRow(
    groupId: 'patel',
    groupName: 'Patel',
    link: 'https://crewpoint-dev.web.app/r/patelToken',
    contactName: 'Raj Patel',
    phone: '+13125550100',
  );
  const rao = RsvpLinkRow(
    groupId: 'rao',
    groupName: 'Rao, "Sr."',
    link: 'https://crewpoint-dev.web.app/r/raoToken',
    delivery: RsvpDelivery.sent,
    hasEmail: true,
  );

  Future<RolesRobot> open(
    WidgetTester tester, {
    required String location,
    String as = 'owner',
    RsvpLinkList links = const RsvpLinkList(
      groups: [patel, rao, shah],
      withoutLink: 2,
    ),
    Size size = const Size(375, 2600),
    bool dark = false,
    double textScale = 1,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    harness = RolesHarness(signedInAs: as, initialLocation: location);
    addTearDown(() async => harness.database.close());
    await harness.seed(
      roles: const {
        'owner': ['owner'],
        'sam': ['participant'],
      },
    );
    await harness.firestore.doc('$e/groups/patel').set({
      'name': 'Patel',
      'sortName': 'patel',
      'adultUids': <String>[],
    });
    harness.calls.summaries[RolesHarness.eventId] = const RegistrationSummary(
      byStatus: {'submitted': (groups: 1, people: 2)},
      timeZone: 'America/Chicago',
    );
    harness.calls.rsvpLinkLists[RolesHarness.eventId] = links;
    harness.calls.rsvpLinks['${RolesHarness.eventId}/patel'] = RsvpLinkState(
      active: true,
      link: patel.link,
      createdAt: DateTime.utc(2026, 12, 4),
    );
    share = FakeShareSheet();
    exporter = RecordingFileExporter();
    await tester.pumpWidget(
      harness.buildApp(
        overrides: [
          qrRendererProvider.overrideWithValue(FakeQrRenderer()),
          shareSheetProvider.overrideWithValue(share),
          fileExporterProvider.overrideWithValue(exporter),
        ],
        themeMode: dark ? ThemeMode.dark : null,
      ),
    );
    final robot = RolesRobot(tester);
    await robot.settle();
    return robot;
  }

  testWidgets('the summary shows links by state, each opening the list '
      'filtered to it', (tester) async {
    final robot = await open(tester, location: '$base/registration');
    const s = 'registration.summary.links';
    expect(find.byKey(const Key('$s.notSent')), findsOneWidget);
    // One of each here, so the singular word.
    expect(
      find.descendant(
        of: find.byKey(const Key('$s.answered')),
        matching: find.text('1 group'),
      ),
      findsOneWidget,
    );
    expect(find.text('2 without a link yet'), findsOneWidget);
    await robot.tap(const Key('$s.sent'));
    expect(find.byKey(const Key('$k.row.rao')), findsOneWidget);
    expect(find.byKey(const Key('$k.row.shah')), findsNothing);
    expect(find.byKey(const Key('$k.row.patel')), findsNothing);
    await robot.finish();
  });

  testWidgets('each group shows its state with an icon and colour, and the '
      'filter narrows the list', (tester) async {
    final robot = await open(tester, location: '$base/registration/links');
    expect(find.text('Answered · Anil Shah'), findsOneWidget);
    expect(find.text('Not sent · Raj Patel'), findsOneWidget);
    expect(find.text('Sent · No email or phone'), findsOneWidget);
    expect(
      tester
          .widgetList<RsvpDeliveryIcon>(find.byType(RsvpDeliveryIcon))
          .map((i) => i.state),
      containsAll(RsvpDelivery.values.where((s) => s != RsvpDelivery.opened)),
    );
    await robot.tap(const Key('$k.filter.notSent'));
    expect(find.byKey(const Key('$k.row.patel')), findsOneWidget);
    expect(find.byKey(const Key('$k.row.shah')), findsNothing);
    await robot.tap(const Key('$k.filter.all'));
    expect(find.byKey(const Key('$k.row.shah')), findsOneWidget);
    await robot.finish();
  });

  testWidgets('Create links for all invited groups makes the missing ones', (
    tester,
  ) async {
    final robot = await open(tester, location: '$base/registration/links');
    await robot.tap(const Key('$k.createAll'));
    expect(harness.calls.rsvpDeliveryActions, ['createAll']);
    expect(find.text('2 links made.'), findsOneWidget);
    // The list reloads with the new links and nothing left to make.
    expect(find.byKey(const Key('$k.createAll')), findsNothing);
    expect(find.byKey(const Key('$k.row.new0')), findsOneWidget);
    await robot.finish();
  });

  testWidgets('emailing the invitations asks first, then says how many '
      'went and how many had no email', (tester) async {
    final robot = await open(tester, location: '$base/registration/links');
    await robot.tap(const Key('$k.emailAll'));
    expect(find.text('Email the invitations?'), findsOneWidget);
    await robot.tap(const Key('$k.emailAll.cancel'));
    expect(harness.calls.rsvpDeliveryActions, isEmpty);
    harness.calls.nextSendResult = (sent: 3, noEmail: 1);
    await robot.tap(const Key('$k.emailAll'));
    await robot.tap(const Key('$k.emailAll.confirm'));
    expect(harness.calls.rsvpDeliveryActions, ['invite:all']);
    expect(find.text('Sent to 3. 1 has no email address.'), findsOneWidget);
    await robot.finish();
  });

  testWidgets('WE-02: Remind those who haven\'t answered asks first, then '
      'sends', (tester) async {
    final robot = await open(tester, location: '$base/registration/links');
    await robot.tap(const Key('$k.remind'));
    expect(find.text('Send reminders?'), findsOneWidget);
    await robot.tap(const Key('$k.remind.confirm'));
    expect(harness.calls.rsvpDeliveryActions, ['remind']);
    expect(find.text('Sent to 1.'), findsOneWidget);
    await robot.finish();
  });

  testWidgets('the CSV lists group, contact, email, phone, link and state, '
      'with cells made safe', (tester) async {
    final robot = await open(tester, location: '$base/registration/links');
    await robot.tap(const Key('$k.export'));
    final file = exporter.lastShare!;
    expect(file.mimeType, 'text/csv');
    expect(file.filename, endsWith('.csv'));
    expect(file.filename, contains('personal-links'));
    expect(utf8.decode(file.bytes).split('\r\n'), [
      'Group,Contact,Email,Phone,Link,Status',
      "Patel,Raj Patel,,'+13125550100,https://crewpoint-dev.web.app/r/patelToken,Not sent",
      '"Rao, ""Sr.""",,,,https://crewpoint-dev.web.app/r/raoToken,Sent',
      'Shah,Anil Shah,shah@example.com,,https://crewpoint-dev.web.app/r/shahToken,Answered',
      '',
    ]);
    expect(find.text('Links exported.'), findsOneWidget);
    await robot.finish();
  });

  testWidgets('a group\'s sheet shares the link, shows its QR code and '
      'emails it', (tester) async {
    final robot = await open(tester, location: '$base/registration/links');
    await robot.tap(const Key('$k.row.patel'));
    await robot.tap(const Key('rsvp.link.share'));
    expect(share.shared.single.text, contains(patel.link));
    expect(share.shared.single.text, startsWith("You're invited to"));
    expect(
      find.byKey(
        const Key('qr:${'https://crewpoint-dev.web.app/r/patelToken'}'),
      ),
      findsNothing,
    );
    await robot.tap(const Key('rsvp.link.qr'));
    expect(
      find.byKey(const Key('qr:https://crewpoint-dev.web.app/r/patelToken')),
      findsOneWidget,
    );
    // No one has an email: it says so and suggests sharing.
    harness.calls.inviteRefusal = 'noEmail';
    await robot.tap(const Key('rsvp.link.email'));
    expect(
      find.textContaining('No one in this group has an email'),
      findsOneWidget,
    );
    await robot.tap(const Key('rsvp.link.email'));
    expect(harness.calls.rsvpDeliveryActions, ['invite:patel']);
    expect(find.text('Invitation emailed.'), findsOneWidget);
    expect(find.textContaining("doesn't send texts"), findsWidgets);
    await robot.finish();
  });

  testWidgets('needs registrations.manage', (tester) async {
    final robot = await open(
      tester,
      as: 'sam',
      location: '$base/registration/links',
    );
    expect(find.byKey(const Key('roles.noAccess')), findsOneWidget);
    expect(harness.calls.calls, isNot(contains('listRsvpLinks')));
    await robot.finish();
  });

  testWidgets('an event with no links shows the empty state', (tester) async {
    final robot = await open(
      tester,
      location: '$base/registration/links',
      links: const RsvpLinkList(),
    );
    expect(find.byKey(const Key('$k.empty')), findsOneWidget);
    await robot.finish();
  });

  testWidgets('Req 71: fits 320 px at 200% text in dark mode', (tester) async {
    final robot = await open(
      tester,
      location: '$base/registration/links',
      size: const Size(320, 4000),
      dark: true,
      textScale: 2,
    );
    expect(tester.takeException(), isNull);
    await robot.tap(const Key('$k.row.patel'));
    expect(tester.takeException(), isNull);
    await robot.finish();
  });
}
