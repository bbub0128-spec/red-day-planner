import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../theme.dart';
import 'auth_screen.dart';
import 'calendar_screen.dart';
import 'explore_screen.dart';
import 'my_page_screen.dart';
import 'planner_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.state});
  final AppState state;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  static const _tabs = [
    (Icons.calendar_month, '달력'),
    (Icons.search, '찾아보기'),
    (Icons.beach_access, '연휴 설계'),
    (Icons.star, '내 기록'),
  ];

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 700;
    return ListenableBuilder(
      listenable: widget.state,
      builder: (context, _) {
        final state = widget.state;
        final pages = [
          CalendarScreen(state: state),
          ExploreScreen(state: state),
          PlannerScreen(state: state),
          MyPageScreen(state: state),
        ];
        return Scaffold(
          appBar: AppBar(
            backgroundColor: AppColors.paper,
            surfaceTintColor: Colors.transparent,
            shape: const Border(bottom: BorderSide(color: AppColors.line)),
            titleSpacing: wide ? 32 : 16,
            title: Row(
              children: [
                const Text(
                  '빨간날 플래너',
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w700,
                    color: AppColors.red,
                  ),
                ),
                if (wide) ...[
                  const SizedBox(width: 24),
                  for (final (i, tab) in _tabs.indexed)
                    TextButton(
                      onPressed: () => setState(() => _index = i),
                      style: TextButton.styleFrom(
                        foregroundColor: i == _index
                            ? AppColors.ink
                            : AppColors.muted,
                      ),
                      child: Text(
                        tab.$2,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: i == _index
                              ? FontWeight.w700
                              : FontWeight.w400,
                        ),
                      ),
                    ),
                ],
              ],
            ),
            actions: [
              if (state.user case final user?) ...[
                Flexible(
                  child: Text(
                    '${user.name}님',
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 14),
                  ),
                ),
                TextButton(
                  onPressed: state.account!.signOut,
                  child: const Text('로그아웃'),
                ),
              ] else
                TextButton(
                  onPressed: () => openAuth(context, state),
                  child: const Text('로그인'),
                ),
              SizedBox(width: wide ? 24 : 8),
            ],
          ),
          body: IndexedStack(index: _index, children: pages),
          bottomNavigationBar: wide
              ? null
              : NavigationBar(
                  backgroundColor: AppColors.paper,
                  indicatorColor: AppColors.redTint,
                  selectedIndex: _index,
                  onDestinationSelected: (i) => setState(() => _index = i),
                  destinations: [
                    for (final (icon, label) in _tabs)
                      NavigationDestination(icon: Icon(icon), label: label),
                  ],
                ),
        );
      },
    );
  }
}
