import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../data/api.dart';
import '../data/cached_request.dart';
import 'app_theme.dart';
import 'surfaces.dart';

class WatchRequests extends StatefulWidget {
  const WatchRequests({
    super.key,
    required this.requests,
    required this.builder,
  });

  final List<CachedRequest<Object>> requests;
  final WidgetBuilder builder;

  @override
  State<WatchRequests> createState() => _WatchRequestsState();
}

class _WatchRequestsState extends State<WatchRequests> {
  late final AppLifecycleListener _lifecycle;
  late Listenable _changes;

  @override
  void initState() {
    super.initState();
    _changes = Listenable.merge(widget.requests);
    _refresh();
    _lifecycle = AppLifecycleListener(onResume: _refresh);
  }

  @override
  void didUpdateWidget(WatchRequests oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!listEquals(widget.requests, oldWidget.requests)) {
      _changes = Listenable.merge(widget.requests);
      _refresh();
    }
  }

  void _refresh() {
    for (final request in widget.requests) {
      unawaited(request.refresh());
    }
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _changes,
    builder: (context, _) => widget.builder(context),
  );
}

class LoadPanel<T extends Object> extends StatelessWidget {
  const LoadPanel({
    super.key,
    required this.data,
    required this.error,
    required this.refresh,
    required this.builder,
    required this.skeleton,
    this.wrapError,
  });

  final T? data;
  final Object? error;
  final Future<void> Function() refresh;
  final Widget skeleton;
  final Widget Function(Widget panel)? wrapError;
  final Widget Function(T data, Widget? warning) builder;

  @override
  Widget build(BuildContext context) {
    final data = this.data;
    final error = this.error;
    if (data != null) {
      return builder(
        data,
        error == null
            ? null
            : Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 4,
                children: [
                  Text(
                    "Couldn't refresh",
                    style: type(13, color: Palette.muted),
                  ),
                  TextButton(onPressed: refresh, child: const Text('Retry')),
                ],
              ),
      );
    }
    if (error == null) return skeleton;
    final panel = Problem(
      error is ApiError ? error.displayMessage : "Couldn't load this.",
      retry: refresh,
    );
    return wrapError?.call(panel) ?? panel;
  }
}
