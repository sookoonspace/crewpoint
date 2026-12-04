import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../harness/sign_in_harness.dart';

/// Drives a personal RSVP link (#252) over [SignInHarness]: each guest's
/// answer and questions, extra guests, and Save.
class RsvpRobot {
  RsvpRobot(this.tester, this.h);

  final WidgetTester tester;
  final SignInHarness h;

  static const k = 'rsvp';

  Future<void> tap(Key key) => h.tap(tester, key);

  /// Answers `yes`, `no` or `maybe` for [guestId].
  Future<void> answer(String guestId, String answer) =>
      tap(Key('$k.guest.$guestId.$answer'));

  /// Picks [option] for one guest's choice question.
  Future<void> choose(String guestId, String fieldId, String option) =>
      tap(Key('$k.guest.$guestId.answer.$fieldId.$option'));

  /// Adds an extra guest; with several guests coming, picks [hostId].
  Future<void> addExtra({String? hostId}) async {
    await tap(const Key('$k.extras.add'));
    if (hostId != null) await tap(Key('$k.extras.host.$hostId'));
  }

  Future<void> nameExtra(int index, String name) =>
      h.type(tester, Key('$k.extra.$index.name'), name);

  Future<void> chooseForExtra(int index, String fieldId, String option) =>
      tap(Key('$k.extra.$index.answer.$fieldId.$option'));

  Future<void> chooseForGroup(String fieldId, String option) =>
      tap(Key('$k.group.answer.$fieldId.$option'));

  Future<void> save() => tap(const Key('$k.save'));
}
