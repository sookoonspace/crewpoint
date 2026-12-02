import 'dart:developer';

import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:crewpoint_app/app/core/design/components/components.dart';
import 'package:crewpoint_app/app/core/design/tokens/cp_icons.dart';
import 'package:crewpoint_app/app/core/design/tokens/tokens.dart';
import 'package:crewpoint_app/app/core/i18n/app_strings.dart';
import 'package:crewpoint_app/app/core/providers.dart';
import 'package:crewpoint_app/app/core/widgets/content_max_width.dart';
import 'package:crewpoint_app/app/features/registration/application/my_waiting_provider.dart';
import 'package:crewpoint_app/app/features/registration/presentation/my_registration_screen.dart';

const _k = 'registration.acceptInvite';

/// `/e/:eventSlug/registration?invite=ID` (Spec #233 Req 44; #251), behind
/// the sign-in gate: accepts the invite through `acceptGroupInvite` once
/// signed in, then opens "my registration" without the invite in the
/// address. A refused invite says why, with another account for one sent
/// to a different email or phone.
class AcceptGroupInviteScreen extends ConsumerStatefulWidget {
  const AcceptGroupInviteScreen({
    super.key,
    required this.slug,
    required this.inviteId,
  });

  final String slug;
  final String inviteId;

  @override
  ConsumerState<AcceptGroupInviteScreen> createState() =>
      _AcceptGroupInviteScreenState();
}

class _AcceptGroupInviteScreenState
    extends ConsumerState<AcceptGroupInviteScreen> {
  /// The refusal's reason, `failed` for anything else, or null while
  /// accepting.
  String? _refused;

  @override
  void initState() {
    super.initState();
    // After the first frame, as it reads the messenger and the strings.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _accept();
    });
  }

  Future<void> _accept() async {
    if (_refused != null) setState(() => _refused = null);
    final s = context.strings.myRegistration;
    final messenger = ScaffoldMessenger.of(context);
    try {
      final group = await ref
          .read(memberCallsProvider)
          .acceptGroupInvite(slug: widget.slug, inviteId: widget.inviteId);
      if (!mounted) return;
      ref
        ..invalidate(myRegistrationProvider(widget.slug.toLowerCase()))
        ..invalidate(myRegistrationStatusProvider(widget.slug.toLowerCase()))
        ..invalidate(myWaitingRegistrationsProvider);
      messenger
        ..removeCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(s.inviteAccepted(group))));
      context.go('/e/${widget.slug}/registration');
    } on FirebaseFunctionsException catch (e, st) {
      final reason = (e.details as Map?)?['reason'] as String?;
      if (reason == null) {
        log('acceptGroupInvite failed', error: e, stackTrace: st);
      }
      if (mounted) setState(() => _refused = reason ?? 'failed');
    } on Object catch (e, st) {
      log('acceptGroupInvite failed', error: e, stackTrace: st);
      if (mounted) setState(() => _refused = 'failed');
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.strings.myRegistration;
    final form = context.strings.registerForm;
    final cp = context.cp;
    final refused = _refused;
    final message = switch (refused) {
      'inviteUsed' => s.inviteUsed,
      'inviteExpired' => s.inviteExpired,
      'inviteWrongAccount' => s.inviteWrongAccount,
      'closed' => s.inviteClosed,
      'failed' => s.acceptInviteFailed,
      _ => s.inviteNotFound,
    };
    return Scaffold(
      backgroundColor: cp.colors.background,
      appBar: CpTopBar(
        title: s.title,
        leadingTooltip: MaterialLocalizations.of(context).backButtonTooltip,
        onLeading: () => context.go('/e/${widget.slug}'),
      ),
      body: ListView(
        key: const Key('$_k.body'),
        padding: EdgeInsets.fromLTRB(
          cp.space.lg,
          cp.space.md,
          cp.space.lg,
          cp.space.xxl,
        ),
        children: [
          ContentMaxWidth(
            maxWidth: cp.sizes.phoneColumn,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: cp.space.lg,
              children: [
                if (refused == null)
                  CpLoadingState.rows(
                    key: const Key('$_k.loading'),
                    semanticLabel: s.accepting,
                  )
                else if (refused == 'failed')
                  CpErrorState(
                    key: const Key('$_k.failed'),
                    title: message,
                    message: form.failedHelp,
                    retryLabel: form.retry,
                    retryKey: const Key('$_k.retry'),
                    onRetry: _accept,
                  )
                else ...[
                  CpEmptyState(
                    key: Key('$_k.refused.$refused'),
                    icon: CpIcons.inviteOff,
                    title: message,
                  ),
                  if (refused == 'inviteWrongAccount')
                    CpButton(
                      key: const Key('$_k.anotherAccount'),
                      label: s.useAnotherAccount,
                      expand: true,
                      // The gate offers sign-in again, back to this link.
                      onPressed: () =>
                          ref.read(authProvider.notifier).signOut(),
                    ),
                  CpButton.secondary(
                    key: const Key('$_k.openEvent'),
                    label: s.openEvent,
                    expand: true,
                    onPressed: () => context.go('/e/${widget.slug}'),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
