import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../logic/leave_planner.dart';
import '../models/special_day.dart';
import '../theme.dart';
import '../widgets/common.dart';

class PlannerScreen extends StatefulWidget {
  const PlannerScreen({super.key, required this.state});
  final AppState state;

  @override
  State<PlannerScreen> createState() => _PlannerScreenState();
}

class _PlannerScreenState extends State<PlannerScreen> {
  final _today = todayInKorea();

  // 12월에는 올해 남은 날이 적으니 내년부터 보여준다.
  late int _year = _today.month == 12 ? _today.year + 1 : _today.year;
  int _leave = 2;

  /// 연말 연휴가 해를 넘겨 이어지도록 다음 해 공휴일을 더한다.
  /// 다음 해 정보가 아직 없으면 올해 것만 쓴다.
  Future<Map<DateTime, String>> _holidays(YearData data) async {
    try {
      final next = await widget.state.loadYear(data.year + 1);
      return {...data.holidayNames, ...next.holidayNames};
    } catch (_) {
      return data.holidayNames;
    }
  }

  @override
  Widget build(BuildContext context) {
    return PageBody(
      children: [
        const PageTitle(
          '연휴 설계',
          subtitle: '쓸 수 있는 연차를 고르면 주말과 공휴일을 이어 가장 길게 쉬는 날짜를 찾아요.',
        ),
        YearChips(year: _year, onChanged: (y) => setState(() => _year = y)),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (var n = 0; n <= 5; n++)
              ChoiceChip(
                label: ChipLabel(n == 0 ? '연차 없이' : '연차 $n일'),
                selected: n == _leave,
                onSelected: (_) => setState(() => _leave = n),
              ),
          ],
        ),
        const SizedBox(height: 20),
        YearLoader(
          state: widget.state,
          year: _year,
          builder: (context, data) => _PlanResults(
            key: ValueKey(data.year),
            holidays: () => _holidays(data),
            builder: (holidays) => _buildResults(
              findBreaks(
                year: _year,
                leaveCount: _leave,
                holidays: holidays,
                notBefore: _today,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildResults(List<LeavePlan> plans) {
    if (plans.isEmpty) {
      return const Paper(
        child: Text('남은 기간에는 만들 수 있는 연휴가 없어요. 연차를 늘리거나 다른 해를 골라 보세요.'),
      );
    }
    final state = widget.state;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          '빨간 칸은 공휴일, 테두리 칸은 연차, 회색 칸은 주말이에요.',
          style: TextStyle(color: AppColors.muted),
        ),
        for (final plan in plans)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: PlanCard(
              plan: plan,
              action: _saveButton(state, plan),
            ),
          ),
      ],
    );
  }

  Widget _saveButton(AppState state, LeavePlan plan) {
    final saved = state.isPlanSaved(plan.id);
    return IconButton(
      tooltip: saved ? '저장 취소' : '내 기록에 저장',
      icon: Icon(
        saved ? Icons.bookmark : Icons.bookmark_border,
        color: saved ? AppColors.red : AppColors.muted,
      ),
      onPressed: () => runSigned(
        context,
        state,
        () => state.togglePlan(plan),
        done: saved ? '저장을 취소했어요' : '내 기록에 저장했어요',
      ),
    );
  }
}

/// 공휴일 목록을 한 번만 준비하고, 연차 수가 바뀌면 계산만 다시 한다.
class _PlanResults extends StatefulWidget {
  const _PlanResults({
    super.key,
    required this.holidays,
    required this.builder,
  });
  final Future<Map<DateTime, String>> Function() holidays;
  final Widget Function(Map<DateTime, String> holidays) builder;

  @override
  State<_PlanResults> createState() => _PlanResultsState();
}

class _PlanResultsState extends State<_PlanResults> {
  late final _future = widget.holidays();

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: _future,
    builder: (context, snapshot) => snapshot.hasData
        ? widget.builder(snapshot.requireData)
        : const Center(child: CircularProgressIndicator()),
  );
}
