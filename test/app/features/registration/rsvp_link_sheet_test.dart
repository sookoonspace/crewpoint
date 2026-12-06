import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:crewpoint_app/app/core/design/theme/cp_theme.dart';
import 'package:crewpoint_app/app/core/design/tokens/cp_icons.dart';
import 'package:crewpoint_app/app/core/providers.dart';
import 'package:crewpoint_app/app/features/registration/domain/rsvp.dart';
import 'package:crewpoint_app/app/features/registration/presentation/widgets/rsvp_link_sheet.dart';

import '../../../harness/fake_member_calls.dart';

/// #252 (Spec #233 Req 13, 49): the committee makes, copies, replaces and
/// turns off a group's personal link, and sets its extra guests.
void main() {
  const k = 'rsvp.link';

  Future<FakeMemberCalls> pump(
    WidgetTester tester, {
    RsvpLinkState? link,
    Size size = const Size(400, 1600),
    bool dark = false,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final calls = FakeMemberCalls();
    if (link != null) calls.rsvpLinks['e1/g1'] = link;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [memberCallsProvider.overrideWithValue(calls)],
        child: MaterialApp(
          theme: CpTheme.light(),
          darkTheme: CpTheme.dark(),
          themeMode: dark ? ThemeMode.dark : ThemeMode.light,
          home: const Scaffold(
            body: SingleChildScrollView(
              child: RsvpLinkSheet(
                eventId: 'e1',
                groupId: 'g1',
                groupWord: 'Guest party',
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return calls;
  }

  Future<void> tap(WidgetTester tester, String key) async {
    await tester.ensureVisible(find.byKey(Key(key)));
    await tester.tap(find.byKey(Key(key)));
    await tester.pumpAndSettle();
  }

  testWidgets('a group with no link gets one, which can be copied', (
    tester,
  ) async {
    final copied = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied.add((call.arguments as Map)['text'] as String);
        }
        return null;
      },
    );
    final calls = await pump(tester);
    // The event's own word for a group.
    expect(find.textContaining("this guest party's guests"), findsOneWidget);
    expect(find.byKey(const Key('$k.none')), findsOneWidget);
    await tap(tester, '$k.create');
    expect(calls.rsvpLinkActions, ['create:g1']);
    expect(find.text('https://crewpoint-dev.web.app/r/token1'), findsOneWidget);
    expect(find.text('Not sent · Not opened yet'), findsOneWidget);
    await tap(tester, '$k.copy');
    expect(copied, ['https://crewpoint-dev.web.app/r/token1']);
  });

  testWidgets('replacing and turning off ask first', (tester) async {
    final calls = await pump(
      tester,
      link: RsvpLinkState(
        active: true,
        link: 'https://crewpoint-dev.web.app/r/old',
        answeredAt: DateTime.utc(2026, 12, 3),
      ),
    );
    expect(find.textContaining('Answered'), findsOneWidget);
    await tap(tester, '$k.replace');
    await tap(tester, '$k.confirm.cancel');
    expect(calls.rsvpLinkActions, isEmpty);
    await tap(tester, '$k.replace');
    await tap(tester, '$k.confirm.ok');
    expect(calls.rsvpLinkActions, ['replace:g1']);
    expect(find.text('https://crewpoint-dev.web.app/r/token1'), findsOneWidget);
    await tap(tester, '$k.turnOff');
    await tap(tester, '$k.confirm.ok');
    expect(calls.rsvpLinkActions, ['replace:g1', 'turnOff:g1']);
    expect(find.byKey(const Key('$k.none')), findsOneWidget);
  });

  testWidgets('extra guests follow the event until set for the group', (
    tester,
  ) async {
    final calls = await pump(
      tester,
      link: const RsvpLinkState(
        active: true,
        link: 'https://crewpoint-dev.web.app/r/x',
        defaultExtraGuests: 1,
      ),
    );
    expect(find.text("Event's number (1)"), findsOneWidget);
    await tap(tester, '$k.extraGuests');
    // Numbers are choices, not pages: a tick on the chosen one, no arrows.
    expect(
      find.descendant(
        of: find.byKey(const Key('$k.extraGuests.2')),
        matching: find.byIcon(CpIcons.chevronRight),
      ),
      findsNothing,
    );
    await tap(tester, '$k.extraGuests.2');
    expect(calls.rsvpLinkActions, ['setExtraGuests:g1:2']);
    await tap(tester, '$k.extraGuests');
    await tap(tester, '$k.extraGuests.event');
    expect(calls.rsvpLinkActions.last, 'setExtraGuests:g1:null');
  });

  testWidgets('Req 71: fits 320 px at 200% text in dark mode', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pump(
      tester,
      size: const Size(320, 2000),
      dark: true,
      link: RsvpLinkState(
        active: true,
        link: 'https://crewpoint-dev.web.app/r/Tok3nTok3nTok3nTok3n12',
        openedAt: DateTime.utc(2026, 12, 3),
      ),
    );
    expect(tester.takeException(), isNull);
  });
}
