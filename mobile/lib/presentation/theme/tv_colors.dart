import 'package:material_ui/material_ui.dart';

import '../../domain/library/watch_status.dart';
import 'app_tokens.dart';

/// App-specific colors that Material's ColorScheme has no slot for. A ThemeExtension travels with ThemeData, so
/// widgets get it from the theme like any built-in color, and it animates (lerp) when the theme changes.
@immutable
class TvColors extends ThemeExtension<TvColors> {
  const TvColors({
    required this.watchlist,
    required this.watching,
    required this.completed,
    required this.dropped,
    required this.posterPlaceholder,
    required this.scrim,
    required this.mutedText,
  });

  static const dark = TvColors(
    watchlist: AppColors.watchlist,
    watching: AppColors.watching,
    completed: AppColors.completed,
    dropped: AppColors.dropped,
    posterPlaceholder: AppColors.surfaceHighest,
    scrim: AppColors.background,
    mutedText: AppColors.textSecondary,
  );

  final Color watchlist;
  final Color watching;
  final Color completed;
  final Color dropped;
  final Color posterPlaceholder;

  /// The color images fade into (backdrop gradient).
  final Color scrim;
  final Color mutedText;

  Color status(WatchStatus status) => switch (status) {
        WatchStatus.watchlist => watchlist,
        WatchStatus.watching => watching,
        WatchStatus.completed => completed,
        WatchStatus.dropped => dropped,
      };

  @override
  TvColors copyWith({
    Color? watchlist,
    Color? watching,
    Color? completed,
    Color? dropped,
    Color? posterPlaceholder,
    Color? scrim,
    Color? mutedText,
  }) =>
      TvColors(
        watchlist: watchlist ?? this.watchlist,
        watching: watching ?? this.watching,
        completed: completed ?? this.completed,
        dropped: dropped ?? this.dropped,
        posterPlaceholder: posterPlaceholder ?? this.posterPlaceholder,
        scrim: scrim ?? this.scrim,
        mutedText: mutedText ?? this.mutedText,
      );

  @override
  TvColors lerp(TvColors? other, double t) {
    if (other == null) {
      return this;
    }
    return TvColors(
      watchlist: Color.lerp(watchlist, other.watchlist, t)!,
      watching: Color.lerp(watching, other.watching, t)!,
      completed: Color.lerp(completed, other.completed, t)!,
      dropped: Color.lerp(dropped, other.dropped, t)!,
      posterPlaceholder: Color.lerp(posterPlaceholder, other.posterPlaceholder, t)!,
      scrim: Color.lerp(scrim, other.scrim, t)!,
      mutedText: Color.lerp(mutedText, other.mutedText, t)!,
    );
  }
}

extension TvColorsContext on BuildContext {
  /// Falls back to the dark palette so widgets also work under a plain MaterialApp (as in most widget tests).
  TvColors get tvColors => Theme.of(this).extension<TvColors>() ?? TvColors.dark;
}
