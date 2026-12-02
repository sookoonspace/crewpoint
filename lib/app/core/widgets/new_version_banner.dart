import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:crewpoint_app/app/core/design/components/components.dart';
import 'package:crewpoint_app/app/core/design/tokens/cp_icons.dart';
import 'package:crewpoint_app/app/core/design/tokens/tokens.dart';
import 'package:crewpoint_app/app/core/i18n/app_strings.dart';
import 'package:crewpoint_app/app/core/providers.dart';
import 'package:crewpoint_app/app/core/version/new_version.dart';
import 'package:crewpoint_app/app/core/widgets/content_max_width.dart';

/// On the web, once a newer build is deployed while the page is open
/// ([newVersionProvider]), a banner at the bottom offers Reload, or Later,
/// which hides it until the page loads again. Sits in
/// `MaterialApp.router`'s `builder`, above the router, like the update gate.
class NewVersionBanner extends ConsumerStatefulWidget {
  const NewVersionBanner({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<NewVersionBanner> createState() => _NewVersionBannerState();
}

class _NewVersionBannerState extends ConsumerState<NewVersionBanner> {
  bool _later = false;

  @override
  Widget build(BuildContext context) {
    final show = ref.watch(newVersionProvider) && !_later;
    if (!show) return widget.child;
    final cp = context.cp;
    final s = context.strings.newVersion;
    return Stack(
      children: [
        widget.child,
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: SafeArea(
            top: false,
            child: Padding(
              padding: EdgeInsets.all(cp.space.md),
              child: ContentMaxWidth(
                maxWidth: cp.sizes.signInColumn,
                // Above the router: no page's Material to draw on.
                child: Material(
                  type: MaterialType.transparency,
                  child: Semantics(
                    liveRegion: true,
                    child: CpCard(
                      key: const Key('app.newVersion.banner'),
                      padding: EdgeInsets.all(cp.space.md),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: cp.space.sm,
                        children: [
                          Row(
                            spacing: cp.space.sm,
                            children: [
                              Icon(
                                CpIcons.appUpdate,
                                color: cp.colors.accent,
                                size: cp.sizes.iconMd,
                              ),
                              Expanded(
                                child: Text(
                                  s.ready,
                                  style: cp.type.bodyMedium.copyWith(
                                    color: cp.colors.text,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          Wrap(
                            alignment: WrapAlignment.end,
                            spacing: cp.space.sm,
                            runSpacing: cp.space.xs,
                            children: [
                              CpButton.text(
                                key: const Key('app.newVersion.later'),
                                label: s.later,
                                onPressed: () => setState(() => _later = true),
                              ),
                              CpButton(
                                key: const Key('app.newVersion.reload'),
                                label: s.reload,
                                icon: CpIcons.actionRetry,
                                onPressed: () =>
                                    ref.read(pageReloaderProvider).reload(),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
