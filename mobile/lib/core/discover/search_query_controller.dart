import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The search text that results are based on. The field calls [update] on every keystroke, but the state only
/// changes once the user pauses for [debounce] (debouncing): typing "breaking" sends one request, not eight.
class SearchQueryController extends Notifier<String> {
  static const debounce = Duration(milliseconds: 400);

  Timer? _timer;

  @override
  String build() {
    ref.onDispose(() => _timer?.cancel());
    return '';
  }

  void update(String text) {
    _timer?.cancel();
    final query = text.trim();
    if (query.isEmpty) {
      state = '';
      return;
    }
    _timer = Timer(debounce, () => state = query);
  }

  /// Enter key: search now instead of waiting for the pause.
  void submit(String text) {
    _timer?.cancel();
    state = text.trim();
  }
}
