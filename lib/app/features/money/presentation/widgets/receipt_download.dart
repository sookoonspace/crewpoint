import 'dart:developer';

import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:crewpoint_app/app/core/design/components/components.dart';
import 'package:crewpoint_app/app/core/design/tokens/cp_icons.dart';
import 'package:crewpoint_app/app/core/design/tokens/tokens.dart';
import 'package:crewpoint_app/app/core/i18n/app_strings.dart';
import 'package:crewpoint_app/app/core/providers.dart';

/// Download receipt (Spec #321 Req 37, 45; #332): fetches the receipt's
/// PDF through `getReceipt` (by [slug] for the family, by [eventId] for
/// Finance) and hands it to the device's save or share sheet. Needs a
/// connection; while it runs the button is busy, and a failure shows its
/// reason under it with the button to try again.
class ReceiptDownload extends ConsumerStatefulWidget {
  const ReceiptDownload({
    super.key,
    required this.keyPrefix,
    required this.number,
    this.slug,
    this.eventId,
  }) : assert(slug != null || eventId != null, 'Give a slug or an event.');

  /// Keys: `{keyPrefix}.{number}` for the button, `.error` for a failure.
  final String keyPrefix;
  final String number;
  final String? slug;
  final String? eventId;

  @override
  ConsumerState<ReceiptDownload> createState() => _ReceiptDownloadState();
}

class _ReceiptDownloadState extends ConsumerState<ReceiptDownload> {
  bool _busy = false;
  String? _error;

  Future<void> _download() async {
    if (_busy) return;
    final s = context.strings.money;
    setState(() {
      _busy = true;
      _error = null;
    });
    String? error;
    try {
      if (!await ref.read(connectivityProvider).isOnline()) {
        error = s.receiptOffline;
      } else {
        final receipt = await ref
            .read(memberCallsProvider)
            .getReceipt(
              slug: widget.slug,
              eventId: widget.eventId,
              number: widget.number,
            );
        await ref
            .read(fileExporterProvider)
            .share(
              bytes: receipt.pdf,
              filename: receipt.filename,
              mimeType: 'application/pdf',
            );
      }
    } on FirebaseFunctionsException catch (e, st) {
      log('getReceipt refused', error: e, stackTrace: st, name: 'money');
      error = s.receiptFailed;
    } catch (e, st) {
      log('Receipt download failed', error: e, stackTrace: st, name: 'money');
      error = s.receiptFailed;
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = error;
    });
  }

  @override
  Widget build(BuildContext context) {
    final cp = context.cp;
    final s = context.strings.money;
    final key = '${widget.keyPrefix}.${widget.number}';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        CpButton.text(
          key: Key(key),
          label: s.receiptDownload(widget.number),
          icon: CpIcons.receipt,
          busy: _busy,
          onPressed: _download,
        ),
        if (_error case final error?)
          Padding(
            padding: EdgeInsets.symmetric(horizontal: cp.space.md),
            child: Row(
              spacing: cp.space.xs,
              children: [
                Icon(
                  CpIcons.statusOverdue,
                  size: cp.sizes.iconSm,
                  color: cp.colors.overdue,
                ),
                Expanded(
                  child: Text(
                    error,
                    key: Key('$key.error'),
                    style: cp.type.bodyMedium.copyWith(
                      color: cp.colors.overdue,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
