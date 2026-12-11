import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../data/api.dart';
import '../shared/app_theme.dart';
import '../shared/design_page.dart';
import '../shared/page_controls.dart';
import '../shared/request_panel.dart';
import '../shared/skeleton.dart';
import '../shared/surfaces.dart';
import 'receipt.dart';
import 'transfer_sheet.dart';

class TransferDetail extends StatefulWidget {
  const TransferDetail({
    super.key,
    required this.api,
    required this.id,
    required this.customer,
    required this.person,
  });

  final TransfersApi api;
  final int id;
  final Person customer;
  final Person? person;

  @override
  State<TransferDetail> createState() => _TransferDetailState();
}

class _TransferDetailState extends State<TransferDetail> {
  bool _busy = false;
  String? _error;

  Future<void> _cancel() async {
    if (_busy) return;
    final confirmed = await showTransferSheet<bool>(
      context,
      (context) => const _CancelTransferSheet(),
    );
    if (!mounted || confirmed != true || _busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.api.cancel(widget.customer.id, widget.id);
    } on ApiError catch (error) {
      if (mounted) setState(() => _error = error.displayMessage);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final request = widget.api.transfer(widget.customer.id, widget.id);
    return PopScope(
      canPop: !_busy,
      child: Scaffold(
        body: WatchRequests(
          requests: [request],
          builder: (context) => DesignPage(
            footer: request.data?.status == 'PENDING'
                ? PageFoot(
                    PageButton(
                      _busy ? 'Cancelling…' : 'Cancel transfer',
                      outlined: true,
                      onPressed: _busy ? null : _cancel,
                    ),
                  )
                : null,
            children: [
              PageTop(
                () => Navigator.maybePop(context),
                title: 'Transfer details',
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 12,
                  children: [
                    if (_error != null) Problem(_error!),
                    LoadPanel(
                      data: request.data,
                      error: request.error,
                      refresh: request.refresh,
                      skeleton: const Skeleton(child: ReceiptSkeleton()),
                      builder: (transfer, warning) => Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          ?warning,
                          Receipt(
                            transfer: transfer,
                            customer: widget.customer,
                            person: widget.person,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CancelTransferSheet extends StatelessWidget {
  const _CancelTransferSheet();

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    spacing: 16,
    children: [
      const CircleAvatar(
        radius: 28,
        backgroundColor: Palette.errorTint,
        child: Icon(LucideIcons.x, size: 26, color: Palette.error),
      ),
      Column(
        spacing: 6,
        children: [
          Text(
            'Cancel this transfer?',
            style: display(24),
            textAlign: TextAlign.center,
          ),
          Text(
            'The money will no longer be sent.',
            style: type(15, color: Palette.muted),
            textAlign: TextAlign.center,
          ),
        ],
      ),
      Column(
        spacing: 10,
        children: [
          PageButton(
            'Yes, cancel transfer',
            destructive: true,
            onPressed: () => Navigator.pop(context, true),
          ),
          PageButton(
            'Keep transfer',
            outlined: true,
            onPressed: () => Navigator.pop(context),
          ),
        ],
      ),
    ],
  );
}
