import 'dart:developer';

import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:crewpoint_app/app/core/design/components/components.dart';
import 'package:crewpoint_app/app/core/design/tokens/cp_icons.dart';
import 'package:crewpoint_app/app/core/design/tokens/tokens.dart';
import 'package:crewpoint_app/app/core/i18n/app_strings.dart';
import 'package:crewpoint_app/app/core/providers.dart';
import 'package:crewpoint_app/app/features/dashboard/domain/models/event.dart';
import 'package:crewpoint_app/app/features/money/domain/money_account.dart';
import 'package:crewpoint_app/app/features/participants/domain/models/phone.dart';

const _k = 'money.settings.stripe';

/// The icon and colour for a Stripe account status (status shown with an
/// icon and colour together).
(IconData, Color) stripeLook(CpTokens cp, StripeStatus status) =>
    switch (status) {
      StripeStatus.ready => (CpIcons.statusDone, cp.colors.done),
      StripeStatus.pending => (CpIcons.statusDue, cp.colors.due),
      StripeStatus.notConnected => (CpIcons.statusInfo, cp.colors.textMuted),
    };

/// A Stripe account status as its icon, colour and name.
class StripeStatusTag extends StatelessWidget {
  const StripeStatusTag({super.key, required this.status});

  final StripeStatus status;

  @override
  Widget build(BuildContext context) {
    final cp = context.cp;
    final s = context.strings.moneySettings;
    final (icon, color) = stripeLook(cp, status);
    final label = switch (status) {
      StripeStatus.ready => s.stripeReady,
      StripeStatus.pending => s.stripePending,
      StripeStatus.notConnected => s.stripeNotConnected,
    };
    return Row(
      key: Key('$_k.status.${status.name}'),
      mainAxisSize: MainAxisSize.min,
      spacing: cp.space.xs,
      children: [
        Icon(icon, size: cp.sizes.iconMd, color: color),
        Flexible(
          child: Text(
            label,
            style: cp.type.titleMedium.copyWith(color: cp.colors.text),
          ),
        ),
      ],
    );
  }
}

/// The event's Stripe account on Fees and payments (Spec #321 Req 5;
/// #329): Not connected, Verification pending or Ready, and for the Owner
/// Connect (or Continue setup) and Disconnect (confirmed). Connect opens
/// Stripe's onboarding page through [IUrlLauncher]; the status follows
/// live from the server, which Stripe updates.
class StripeAccountCard extends ConsumerStatefulWidget {
  const StripeAccountCard({
    super.key,
    required this.event,
    required this.status,
    required this.connected,
  });

  final EventModel event;

  /// The status, or null when the viewer may not read it (no money.read).
  final StripeStatus? status;

  /// Whether an account is connected, Ready or not.
  final bool connected;

  @override
  ConsumerState<StripeAccountCard> createState() => _StripeAccountCardState();
}

class _StripeAccountCardState extends ConsumerState<StripeAccountCard> {
  bool _busy = false;

  String _failure(Object e) {
    final s = context.strings.moneySettings;
    final details = e is FirebaseFunctionsException ? e.details : null;
    return switch (details is Map ? details['reason'] : null) {
      'stripeUnavailable' => s.stripeUnavailable,
      'currencyUnsupported' => s.stripeCurrency,
      'countryRequired' => s.stripeCountryRequired,
      _ => s.stripeFailed,
    };
  }

  Future<void> _connect() async {
    final s = context.strings.moneySettings;
    // A new account asks the country first: Stripe can never change it.
    String? country;
    if (!widget.connected) {
      country = await showCpSheet<String>(
        context: context,
        title: s.stripeCountryTitle,
        builder: (_) => StripeCountrySheet(
          initial: countryForTimeZone(widget.event.timeZone).code,
        ),
      );
      if (country == null || !mounted) return;
    }
    final messenger = ScaffoldMessenger.of(context)..hideCurrentSnackBar();
    setState(() => _busy = true);
    try {
      final result = await ref
          .read(memberCallsProvider)
          .startStripeOnboarding(widget.event.id, country: country);
      final url = result.url;
      if (url != null) {
        await ref.read(urlLauncherProvider).launch(Uri.parse(url));
        messenger.showSnackBar(SnackBar(content: Text(s.stripeOpened)));
      }
    } on Object catch (e, st) {
      log('startStripeOnboarding failed', error: e, stackTrace: st);
      messenger.showSnackBar(SnackBar(content: Text(_failure(e))));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _disconnect() async {
    final s = context.strings.moneySettings;
    final sure = await showDialog<bool>(
      context: context,
      builder: (dialog) => CpDialog(
        title: s.stripeDisconnectTitle,
        message: s.stripeDisconnectBody,
        actions: [
          CpButton.text(
            key: const Key('$_k.disconnect.cancel'),
            label: context.strings.money.cancel,
            onPressed: () => Navigator.of(dialog).pop(false),
          ),
          CpButton.destructive(
            key: const Key('$_k.disconnect.confirm'),
            label: s.stripeDisconnect,
            onPressed: () => Navigator.of(dialog).pop(true),
          ),
        ],
      ),
    );
    if (sure != true || !mounted) return;
    final messenger = ScaffoldMessenger.of(context)..hideCurrentSnackBar();
    setState(() => _busy = true);
    try {
      await ref.read(memberCallsProvider).disconnectStripe(widget.event.id);
      messenger.showSnackBar(SnackBar(content: Text(s.stripeDisconnected)));
    } on Object catch (e, st) {
      log('disconnectStripe failed', error: e, stackTrace: st);
      messenger.showSnackBar(SnackBar(content: Text(_failure(e))));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.strings.moneySettings;
    final cp = context.cp;
    final me = ref.watch(currentUserIdProvider) ?? '';
    final owner = widget.event.can(me, 'event.transfer');
    final status = widget.status;
    final groups = widget.event.wordsIn(context.languageCode).other('group');
    final help = switch (status) {
      StripeStatus.ready => s.stripeReadyHelp(groups),
      StripeStatus.pending => s.stripePendingHelp,
      _ => s.stripeHelp,
    };
    final muted = cp.type.bodyMedium.copyWith(color: cp.colors.textMuted);
    return CpCard(
      key: const Key('$_k.card'),
      padding: EdgeInsets.all(cp.space.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: cp.space.md,
        children: [
          if (status != null)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: StripeStatusTag(status: status),
            ),
          Text(help, style: muted),
          if (owner) ...[
            if (status != StripeStatus.ready)
              CpButton(
                key: const Key('$_k.connect'),
                label: widget.connected ? s.stripeContinue : s.stripeConnect,
                icon: CpIcons.paymentRecord,
                busy: _busy,
                expand: true,
                onPressed: _busy ? null : _connect,
              ),
            if (widget.connected)
              CpButton.secondary(
                key: const Key('$_k.disconnect'),
                label: s.stripeDisconnect,
                expand: true,
                onPressed: _busy ? null : _disconnect,
              ),
          ] else
            Text(
              s.stripeOwnerOnly,
              key: const Key('$_k.ownerOnly'),
              style: muted,
            ),
        ],
      ),
    );
  }
}

/// Asks the country of a new Stripe account (owner decision Dec 10, 2026):
/// US, Canada or UK, starting from the event's time zone, with a note that
/// Stripe can never change it. Pops the chosen code.
class StripeCountrySheet extends StatefulWidget {
  const StripeCountrySheet({super.key, required this.initial});

  /// `US`, `CA` or `GB`.
  final String initial;

  static const codes = ['US', 'CA', 'GB'];

  @override
  State<StripeCountrySheet> createState() => _StripeCountrySheetState();
}

class _StripeCountrySheetState extends State<StripeCountrySheet> {
  late String _chosen = widget.initial;

  @override
  Widget build(BuildContext context) {
    final s = context.strings.moneySettings;
    final cp = context.cp;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: cp.space.md,
      children: [
        Text(
          s.stripeCountryHelp,
          style: cp.type.bodyMedium.copyWith(color: cp.colors.textMuted),
        ),
        CpRowGroup(
          children: [
            for (final code in StripeCountrySheet.codes)
              CpListRow(
                key: Key('$_k.country.$code'),
                title: s.stripeCountry(code),
                selected: code == _chosen,
                onTap: () => setState(() => _chosen = code),
              ),
          ],
        ),
        CpButton(
          key: const Key('$_k.country.continue'),
          label: s.stripeCountryContinue,
          expand: true,
          onPressed: () => Navigator.of(context).pop(_chosen),
        ),
      ],
    );
  }
}
