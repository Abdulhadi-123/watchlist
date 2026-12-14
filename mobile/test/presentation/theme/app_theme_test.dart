import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tv_time_mobile/domain/library/watch_status.dart';
import 'package:tv_time_mobile/presentation/theme/app_theme.dart';
import 'package:tv_time_mobile/presentation/theme/app_tokens.dart';
import 'package:tv_time_mobile/presentation/theme/tv_colors.dart';

void main() {
  test('the app theme is dark and carries the TV Time colors', () {
    final theme = buildAppTheme();

    expect(theme.brightness, Brightness.dark);
    expect(theme.colorScheme.primary, AppColors.accent);
    expect(theme.scaffoldBackgroundColor, AppColors.background);
    expect(theme.extension<TvColors>(), TvColors.dark);
  });

  test('every watch status has its own color', () {
    final colors = WatchStatus.values.map(TvColors.dark.status).toSet();

    expect(colors, hasLength(WatchStatus.values.length));
  });

  test('lerp blends colors so theme changes can animate', () {
    final white = TvColors.dark.copyWith(watchlist: const Color(0xFFFFFFFF));
    final black = TvColors.dark.copyWith(watchlist: const Color(0xFF000000));

    expect(black.lerp(white, 0).watchlist, const Color(0xFF000000));
    expect(black.lerp(white, 1).watchlist, const Color(0xFFFFFFFF));
    expect(black.lerp(null, 0.5), black);
  });

  testWidgets('tvColors falls back to the dark palette without the extension', (tester) async {
    late TvColors colors;
    await tester.pumpWidget(MaterialApp(home: Builder(builder: (context) {
      colors = context.tvColors;
      return const SizedBox();
    })));

    expect(colors, TvColors.dark);
  });
}
