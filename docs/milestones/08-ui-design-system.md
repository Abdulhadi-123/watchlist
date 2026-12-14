# M8: UI design system

## Goal

Give the app one consistent, dark, TV Time-like look, defined in one place, before more screens arrive
(notifications in M9, social in M10). Behavior does not change: every screen keeps its features and tests.
Decisions are in ADR-0013.

Done when Browse is a poster grid that gains columns on a wider window, a title page has a backdrop banner,
My Library shows poster cards with progress grouped by status, sign-in is branded, and golden tests pass.

## What changed on screen

| Screen | Before | After |
| --- | --- | --- |
| Sign-in | App bar + bare form | Logo, tagline and the form in a card on a soft yellow glow |
| Home | Bottom bar | Bottom bar on narrow windows, side rail from 840 px |
| Browse | List of tiles with tiny posters | Poster grid; loading shows grey skeleton cards; TMDB results use the same cards with a "+" badge |
| Title page | Centered poster, list tiles | Backdrop banner, poster beside kind/year, genre chips, colored status button, season cards with progress bars |
| Season page | Plain list | Progress header and episode cards with a number badge |
| My Library | List with status chips | Poster cards with a status badge and progress bar, grouped by status ("All") or filtered by chip |

Backend: a V8 migration adds `titles.backdrop_path`. The TMDB import fills it, and `GET /api/v1/titles/{id}`
returns `backdropUrl` (for example `https://image.tmdb.org/t/p/w1280/abc.jpg`, or `null`).

## Concepts introduced

### 1. Design tokens

A token is a named design value: `AppColors.accent`, `AppSpacing.lg` (16), `AppRadius.md` (10). All of them live in
`lib/presentation/theme/app_tokens.dart`. Screens say "large spacing", not "16", so changing the rhythm of the
whole app is one edit, and two screens cannot drift apart by using 14 and 16 for the same gap.

### 2. `ThemeData`: styling Material widgets once

`buildAppTheme()` in `app_theme.dart` turns the tokens into a `ColorScheme` (primary = yellow accent,
surface = dark grey...) and component themes: `cardTheme`, `chipTheme`, `inputDecorationTheme`,
`filledButtonTheme`, `checkboxTheme`, `navigationBarTheme`, and so on. A screen writes `FilledButton(...)` or
`Card(...)` with no colors, and the theme decides how it looks. `main.dart` passes it to `MaterialApp(theme: ...)`.

Widgets reach the theme through `Theme.of(context)`, an `InheritedWidget` lookup: the nearest `Theme` above the
widget wins, and widgets rebuild when it changes.

### 3. `ThemeExtension`: app-specific theme values

`ColorScheme` has slots like `primary` and `error`, but no "color for Completed". `TvColors` in `tv_colors.dart`
is a `ThemeExtension<TvColors>` with one color per watch status plus a few others, registered with
`ThemeData(extensions: [TvColors.dark])`. Widgets read it with `context.tvColors.status(WatchStatus.completed)`.

An extension must implement `copyWith` (derive a variant) and `lerp` (blend two themes, so `AnimatedTheme` can
animate between them). Compared with importing constants directly, values in the theme can be overridden for a
subtree with a `Theme` widget and would follow a future light theme automatically.

### 4. A component library

Repeated UI became widgets in `lib/presentation/common/`:

- `PosterCard`: poster, optional badge and progress bar on top, then name and subtitle. Browse, TMDB results and
  My Library all use it, so they look identical. `PosterCard.gridDelegate` is the shared grid layout.
- `Poster`: TMDB image with a placeholder; a fixed width keeps the 2:3 ratio, no width fills the parent.
- `StatusBadge`, `ProgressBar`, `SectionHeader`, `BrandTitle`.
- `MessageView` for empty and error states, `SkeletonBox`/`SkeletonPosterGrid` for loading.

Good components take data and callbacks (`title`, `subtitle`, `onTap`), not providers, so they are easy to test
and reuse. Screens still own state and navigation.

### 5. Responsive layout

Flutter has no CSS media queries; layouts read the available width:

- **Grids:** `SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent: 170)` fits as many ~170 px columns as
  possible, so a maximized window shows 8–10 posters per row and a phone shows 2.
- **Navigation:** `HomePage` checks `MediaQuery.sizeOf(context).width` against `AppBreakpoints.expanded` (840)
  and uses a `NavigationRail` on wide windows, a `NavigationBar` otherwise.
- **Readable width:** title and season pages center their content with `ConstrainedBox(maxWidth: 1000)`.

Inside a card the poster is wrapped in `Expanded`, so it takes whatever height the text leaves: the card can
never overflow its grid cell, whatever the font size.

### 6. Loading, empty and error states

Every async screen handles all three `AsyncValue` cases. Loading shows grey skeleton cards laid out exactly like
the real grid, so nothing jumps when data arrives. Empty and error states use `MessageView` with an icon. The
skeletons are static: an endless shimmer animation would keep `pumpAndSettle` in widget tests from finishing.

### 7. Golden tests

A golden test renders a widget and compares it pixel by pixel with a saved PNG:

```dart
await expectLater(find.byType(AuthPage), matchesGoldenFile('goldens/sign_in.png'));
```

`test/presentation/goldens/golden_test.dart` covers the shared components, the sign-in screen and a title page.
After an intended visual change, regenerate and review the images:

```bash
cd mobile && flutter test --update-goldens test/presentation/goldens
```

Tests render text with Flutter's test font (each letter is a box), so goldens check layout, color and spacing,
not typography. Rendering differs slightly between operating systems, so goldens are generated on Windows, the
dev machine.

### 8. From TMDB backdrop to banner

`backdrop_path` follows the same road as `poster_path` (M6): TMDB JSON (`TmdbModels.Movie/Show.backdropPath`) →
`ImportedTitle` → `CatalogWriter` → `CatalogImportRepository.upsertTitle` (stored in `titles.backdrop_path`) →
`TmdbImages.backdropUrl` (full URL, `w1280`) → `TitleDetailResponse.backdropUrl` → Flutter `TitleDetail.backdropUrl`
→ the `SliverAppBar` banner in `title_detail_page.dart`, with a gradient that fades into the background. Without
a backdrop the banner is a plain gradient.

## Pitfalls

- Never edit V1–V7; V8 adds the column. Existing titles get a backdrop on their next re-import.
- A shrink-wrapped `GridView` inside a `CustomScrollView` is itself a `Scrollable`, and `ensureVisible` stops at
  it. TMDB results use `PosterWrap` (a `Wrap` with the same sizes) instead.
- After `tester.ensureVisible`, pump before tapping: positions are stale until the next layout.
- Riverpod retries a failed provider before reporting the error, so error-state tests advance time first.
- Hard-coded colors creep back easily. Outside `presentation/theme/`, use `Theme.of(context)` or `context.tvColors`.
- The import upsert lists every column in `do update set`. M8 first forgot `backdrop_path` there, so new titles got a backdrop but re-imported ones did not; `TmdbApiTest` now checks the backdrop after a re-import too.

## Testing

- Backend: `TmdbApiTest` checks that an import stores the backdrop, a re-import replaces it, and details return the `w1280` URL.
  61 backend tests.
- Flutter: `app_theme_test.dart` (dark theme, extension, one color per status, `lerp`), three golden tests, and the
  existing widget tests, adjusted only where the layout changed (library card text, scrolling to TMDB results).
  77 Flutter tests.

## What's next

M9: notifications ("a new episode of a show you're watching"), then the generic "Import from other apps"
milestone, M10 social, M11 testing, M12 deployment.
