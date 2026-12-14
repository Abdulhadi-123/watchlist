import 'package:material_ui/material_ui.dart';

import 'library/library_page.dart';
import 'theme/app_tokens.dart';
import 'title/titles_page.dart';

/// Signed-in shell with two tabs: a bottom bar on narrow windows, a side rail on wide ones.
/// IndexedStack keeps both tabs alive, so switching keeps scroll position and state.
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _index = 0;

  static const _tabs = [
    (icon: Icons.explore_outlined, selected: Icons.explore, label: 'Browse'),
    (icon: Icons.video_library_outlined, selected: Icons.video_library, label: 'My Library'),
  ];

  void _select(int index) => setState(() => _index = index);

  @override
  Widget build(BuildContext context) {
    final body = IndexedStack(index: _index, children: const [TitlesPage(), LibraryPage()]);
    final wide = MediaQuery.sizeOf(context).width >= AppBreakpoints.expanded;
    if (wide) {
      return Scaffold(
        body: Row(
          children: [
            NavigationRail(
              selectedIndex: _index,
              onDestinationSelected: _select,
              labelType: NavigationRailLabelType.all,
              leading: const Padding(
                padding: EdgeInsets.symmetric(vertical: AppSpacing.lg),
                child: Icon(Icons.live_tv_rounded, color: AppColors.accent, size: 32),
              ),
              destinations: [
                for (final tab in _tabs)
                  NavigationRailDestination(
                    icon: Icon(tab.icon),
                    selectedIcon: Icon(tab.selected),
                    label: Text(tab.label),
                  ),
              ],
            ),
            Expanded(child: body),
          ],
        ),
      );
    }
    return Scaffold(
      body: body,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: _select,
        destinations: [
          for (final tab in _tabs)
            NavigationDestination(icon: Icon(tab.icon), selectedIcon: Icon(tab.selected), label: tab.label),
        ],
      ),
    );
  }
}
