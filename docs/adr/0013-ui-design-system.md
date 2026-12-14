# ADR-0013: A dark-only design system built on ThemeData and a ThemeExtension

- Status: Accepted
- Date: 2026-12-14

## Context

Through M7 every screen worked, but the app used Flutter's default indigo Material 3 theme and each screen
styled itself (list tiles, small posters, ad-hoc paddings). Notifications (M9) and social features (M10) will add
more screens, so the look had to be settled before them, in one place, so new screens get it for free.

Questions to settle:

1. Light, dark, or both.
2. Where colors, spacing and sizes are defined, and how screens read them.
3. Where app-specific values go that Material's `ColorScheme` has no slot for (a color per watch status).
4. How visual regressions are caught.

## Decision

**Dark only**, in the style of TV Time: near-black background, dark grey surfaces, one yellow accent. There is
no light theme and no theme switch.

**Design tokens in one file** (`lib/presentation/theme/app_tokens.dart`): `AppColors`, `AppSpacing`, `AppRadius`
and `AppBreakpoints`. Screens never write a color literal.

**One `ThemeData`** (`buildAppTheme()` in `app_theme.dart`) maps the tokens onto Material's `ColorScheme` and
sets component themes (AppBar, NavigationBar/Rail, Card, Chip, inputs, buttons, Checkbox, progress indicators,
popup menus, snack bars). Screens use plain Material widgets and inherit the look.

**A `ThemeExtension` (`TvColors`)** carries the colors Material has no name for: one per `WatchStatus`, the poster
placeholder, the scrim images fade into, and muted text. Widgets read it with `context.tvColors`, which falls back
to the dark palette when the extension is missing (plain `MaterialApp` in widget tests).

**Shared widgets** in `lib/presentation/common/`: `PosterCard` (and its grid layout), `Poster`, `StatusBadge`,
`ProgressBar`, `SectionHeader`, `MessageView`, `SkeletonBox`/`SkeletonPosterGrid`, `BrandTitle`.

**Responsive by width, not by platform:** poster grids use `SliverGridDelegateWithMaxCrossAxisExtent` (more
columns on wider windows), the home shell switches from a bottom `NavigationBar` to a side `NavigationRail` at
840 px, and detail pages cap their content at 1000 px.

**Golden tests** for the shared components and two screens (`test/presentation/goldens/`).

**Backdrops:** a V8 migration adds `titles.backdrop_path`; the TMDB import fills it and title details return
`backdropUrl` (TMDB `w1280`). Title pages show it as a banner.

## Alternatives considered

- **Light and dark with a switch** (`theme` + `darkTheme` + `ThemeMode`): every color decision made twice and
  tested twice, for a feature nobody asked for. Adding it later is cheap, because all colors already come from
  the theme: write a second `ColorScheme` and `TvColors`.
- **`ColorScheme.fromSeed`:** generates a full palette from one color, but it produced muted tones, not the
  strong black-and-yellow look. We set the scheme explicitly.
- **Constants only, no ThemeExtension** (screens import `AppColors.watching` directly): simpler, but the values
  would bypass the theme, so they could not change with it (a future light theme) or be overridden in a subtree.
- **A third-party UI kit or Google Fonts:** another dependency, and `google_fonts` downloads fonts at runtime.
  The default Roboto with heavier weights is enough for now.
- **Animated (shimmer) skeletons:** nicer, but an endless animation keeps `pumpAndSettle` from settling in widget
  tests. Static grey shapes give the same layout hint.

## Consequences

- New screens look right by using standard widgets plus the shared ones; reviews should reject color literals
  and magic paddings outside `presentation/theme/`.
- Golden images depend on the platform's rendering, so they are generated and checked on Windows (the dev
  machine). After an intended visual change: `flutter test --update-goldens test/presentation/goldens`.
- Titles imported before M8 have no backdrop until re-imported; their banner falls back to a gradient.
- Riverpod retries failed providers before reporting an error. With static skeletons a widget test must advance
  time (`tester.pump(const Duration(minutes: 1))`) to see the error state.
