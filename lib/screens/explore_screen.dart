import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../models/special_day.dart';
import '../theme.dart';
import '../widgets/common.dart';

class ExploreScreen extends StatefulWidget {
  const ExploreScreen({super.key, required this.state});
  final AppState state;

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  final _today = todayInKorea();
  final _query = TextEditingController();
  late int _year = _today.year;
  DayKind? _kind;
  bool _upcomingOnly = false;

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  bool _visible(SpecialDay day) =>
      (_kind == null || day.kinds.contains(_kind)) &&
      (!_upcomingOnly || !day.date.isBefore(_today)) &&
      day.matches(_query.text);

  @override
  Widget build(BuildContext context) {
    return PageBody(
      children: [
        const PageTitle('찾아보기', subtitle: '이름으로 검색하거나 분류를 골라 보세요.'),
        TextField(
          controller: _query,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            hintText: '예: 추석, 크리스마스, 동지',
            prefixIcon: const Icon(Icons.search),
            suffixIcon: _query.text.isEmpty
                ? null
                : IconButton(
                    tooltip: '검색어 지우기',
                    icon: const Icon(Icons.close),
                    onPressed: () => setState(_query.clear),
                  ),
          ),
        ),
        const SizedBox(height: 16),
        YearChips(year: _year, onChanged: (y) => setState(() => _year = y)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ChoiceChip(
              label: const ChipLabel('전체'),
              selected: _kind == null,
              onSelected: (_) => setState(() => _kind = null),
            ),
            for (final kind in DayKind.values)
              ChoiceChip(
                label: ChipLabel(kind.label),
                selected: _kind == kind,
                onSelected: (_) => setState(() => _kind = kind),
              ),
            FilterChip(
              label: const ChipLabel('지난 날 숨기기'),
              selected: _upcomingOnly,
              onSelected: (v) => setState(() => _upcomingOnly = v),
            ),
          ],
        ),
        const SizedBox(height: 20),
        YearLoader(
          state: widget.state,
          year: _year,
          builder: (context, data) =>
              _buildList(data.days.where(_visible).toList()),
        ),
      ],
    );
  }

  Widget _buildList(List<SpecialDay> days) {
    if (days.isEmpty) {
      return const Paper(
        child: Text('조건에 맞는 날이 없어요. 검색어나 분류를 바꿔 보세요.'),
      );
    }
    final months = <int, List<SpecialDay>>{};
    for (final day in days) {
      months.putIfAbsent(day.date.month, () => []).add(day);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('${days.length}건', style: const TextStyle(color: AppColors.muted)),
        for (final MapEntry(key: month, value: list) in months.entries) ...[
          Padding(
            padding: const EdgeInsets.only(top: 16, bottom: 8),
            child: Text(
              '$month월',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
          ),
          Paper(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: Column(
              children: [
                for (final (i, day) in list.indexed) ...[
                  if (i > 0) const Divider(),
                  DayRow(state: widget.state, day: day),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}
