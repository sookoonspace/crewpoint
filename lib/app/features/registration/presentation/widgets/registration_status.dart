import 'package:flutter/material.dart';

import 'package:crewpoint_app/app/core/design/components/components.dart';
import 'package:crewpoint_app/app/core/design/tokens/cp_icons.dart';
import 'package:crewpoint_app/app/core/design/tokens/tokens.dart';
import 'package:crewpoint_app/app/core/i18n/app_strings.dart';
import 'package:crewpoint_app/app/features/registration/domain/rsvp.dart'
    show RsvpDelivery;

/// The icon and colour for a registration status (Req 71: status shown
/// with an icon and colour together), with its name for screen readers.
(IconData, Color) _look(CpTokens cp, String status) => switch (status) {
  'submitted' => (CpIcons.statusDone, cp.colors.done),
  'pending' => (CpIcons.statusDoing, cp.colors.due),
  'waitlisted' => (CpIcons.placesFull, cp.colors.due),
  'cancelled' => (CpIcons.blocked, cp.colors.overdue),
  _ => (CpIcons.statusTodo, cp.colors.textMuted),
};

class RegistrationStatusIcon extends StatelessWidget {
  const RegistrationStatusIcon({super.key, required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final cp = context.cp;
    final (icon, color) = _look(cp, status);
    return Icon(
      icon,
      size: cp.sizes.iconMd,
      color: color,
      semanticLabel: context.strings.committee.status(status),
    );
  }
}

/// A registration status as a tag, with its icon.
class RegistrationStatusTag extends StatelessWidget {
  const RegistrationStatusTag({super.key, required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final (icon, _) = _look(context.cp, status);
    return CpTag(
      label: context.strings.committee.status(status),
      icon: icon,
      tone: status == 'submitted' ? CpTagTone.accent : CpTagTone.quiet,
    );
  }
}

/// A person's answer on a personal link (#252) with its icon and colour,
/// so No and Maybe never look like a confirmed registration (Req 71).
class RsvpAnswerIcon extends StatelessWidget {
  const RsvpAnswerIcon({super.key, required this.answer});

  /// `yes`, `no`, `maybe` or `notAnswered`.
  final String answer;

  @override
  Widget build(BuildContext context) {
    final cp = context.cp;
    final (icon, color) = switch (answer) {
      'yes' => (CpIcons.statusDone, cp.colors.done),
      'maybe' => (CpIcons.statusDoing, cp.colors.due),
      'no' => (CpIcons.blocked, cp.colors.overdue),
      _ => (CpIcons.statusTodo, cp.colors.textMuted),
    };
    return Icon(
      icon,
      size: cp.sizes.iconMd,
      color: color,
      semanticLabel: context.strings.rsvp.rosterAnswer(answer),
    );
  }
}

/// How far a personal link has got (#253), with an icon and colour
/// together (Req 71): Not sent, Sent, Opened or Answered.
class RsvpDeliveryIcon extends StatelessWidget {
  const RsvpDeliveryIcon({super.key, required this.state});

  final RsvpDelivery state;

  @override
  Widget build(BuildContext context) {
    final cp = context.cp;
    final (icon, color) = switch (state) {
      RsvpDelivery.notSent => (CpIcons.statusTodo, cp.colors.textMuted),
      RsvpDelivery.sent => (CpIcons.actionSend, cp.colors.accent),
      RsvpDelivery.opened => (CpIcons.statusDoing, cp.colors.due),
      RsvpDelivery.answered => (CpIcons.statusDone, cp.colors.done),
    };
    return Icon(
      icon,
      size: cp.sizes.iconMd,
      color: color,
      semanticLabel: context.strings.rsvp.delivery(state),
    );
  }
}
