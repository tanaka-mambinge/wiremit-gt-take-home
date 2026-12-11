import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_theme.dart';

double topInset(BuildContext context, double design) =>
    math.max(design, MediaQuery.paddingOf(context).top);

class DesignPage extends StatefulWidget {
  const DesignPage({
    super.key,
    required this.children,
    this.footer,
    this.lightIcons = false,
    this.onRefresh,
  });

  final List<Widget> children;
  final Widget? footer;
  final bool lightIcons;
  final Future<void> Function()? onRefresh;

  @override
  State<DesignPage> createState() => _DesignPageState();
}

class _DesignPageState extends State<DesignPage> {
  bool _scrolled = false;

  @override
  Widget build(BuildContext context) {
    final light = widget.lightIcons;
    final statusHeight = MediaQuery.paddingOf(context).top;
    final refresh = widget.onRefresh;
    final list = ListView(
      physics: refresh == null ? null : const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.only(bottom: 20),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      children: widget.children,
    );
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: light ? Brightness.light : Brightness.dark,
        statusBarBrightness: light ? Brightness.dark : Brightness.light,
        systemStatusBarContrastEnforced: false,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarIconBrightness: Brightness.dark,
        systemNavigationBarContrastEnforced: false,
      ),
      child: Stack(
        children: [
          SafeArea(
            top: false,
            child: Column(
              children: [
                Expanded(
                  child: NotificationListener<ScrollNotification>(
                    onNotification: (event) {
                      if (event.depth == 0) {
                        final scrolled = event.metrics.pixels > 0;
                        if (scrolled != _scrolled) {
                          setState(() => _scrolled = scrolled);
                        }
                      }
                      return false;
                    },
                    child: refresh == null
                        ? list
                        : RefreshIndicator(onRefresh: refresh, child: list),
                  ),
                ),
                ?widget.footer,
              ],
            ),
          ),
          if (_scrolled && statusHeight > 0)
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              height: statusHeight,
              child: IgnorePointer(
                child: ColoredBox(color: light ? Palette.deep : Palette.page),
              ),
            ),
        ],
      ),
    );
  }
}

Future<T?> openPage<T>(BuildContext context, Widget page) =>
    Navigator.of(context).push<T>(MaterialPageRoute(builder: (_) => page));
