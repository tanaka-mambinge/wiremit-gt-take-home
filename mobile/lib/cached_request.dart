import 'dart:async';

import 'package:flutter/foundation.dart';

class CachedRequest<T extends Object> extends ChangeNotifier {
  CachedRequest(this._load);

  final Future<T> Function() _load;
  Future<void>? _pending;
  int _revision = 0;
  T? _data;
  Object? _error;

  T? get data => _data;
  Object? get error => _error;

  Future<void> refresh() => _pending ??= _fetch();

  Future<void> _fetch() async {
    while (true) {
      final revision = _revision;
      try {
        final data = await Future.sync(_load);
        if (revision != _revision) continue;
        _data = data;
        _error = null;
      } catch (error) {
        if (revision != _revision) continue;
        _error = error;
      }
      _pending = null;
      notifyListeners();
      return;
    }
  }

  void revalidateAfterWrite([T? updated]) {
    // A reply from before the write may contain the old data.
    _revision++;
    if (updated != null) {
      _data = updated;
      _error = null;
      notifyListeners();
    }
    unawaited(refresh());
  }
}
