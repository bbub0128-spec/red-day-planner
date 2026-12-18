import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../models/special_day.dart';
import '../theme.dart';
import '../widgets/common.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key, required this.state});
  final AppState state;

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  final _today = todayInKorea();
  late DateTime _month = DateTime.utc(_today.year, _today.month);
  late DateTime _selected = _today;

  DateTime get _first => DateTime.utc(_today.year);
  DateTime get _last => DateTime.utc(_today.year + 1, 12);

  void _move(int delta) => setState(() {
    _month = DateTime.utc(_month.year, _month.month + delta);
    _selected = _month.year == _today.year && _month.month == _today.month
        ? _today
        : _month;
  });

  @override
  Widget build(BuildContext context) {
    return PageBody(
      children: [
        _NextHoliday(state: widget.state, today: _today),
        const SizedBox(height: 20),
        Paper(
          child: Column(
            children: [
              Row(
                children: [
                  IconButton(
                    tooltip: '이전 달',
                    icon: const Icon(Icons.chevron_left),
                    onPressed: _month.isAfter(_first) ? () => _move(-1) : null,
                  ),
                  Expanded(
                    child: Text(
                      '${_month.year}년 ${_month.month}월',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: '다음 달',
                    icon: const Icon(Icons.chevron_right),
                    onPressed: _month.isBefore(_last) ? () => _move(1) : null,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              YearLoader(
                state: widget.state,
                year: _month.year,
                builder: (context, data) => _buildMonth(data),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMonth(YearData data) {
    final leading = _month.weekday % 7; // 일요일 시작
    final count = DateTime.utc(_month.year, _month.month + 1, 0).day;
    final rows = ((leading + count) / 7).ceil();
    final selectedDays = data.byDate[_selected] ?? const <SpecialDay>[];

    return LayoutBuilder(
      builder: (context, box) {
        final roomy = box.maxWidth >= 560;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                for (final (i, w)
                    in const ['일', '월', '화', '수', '목', '금', '토'].indexed)
                  Expanded(
                    child: Text(
                      w,
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 13, color: _weekColor(i)),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            for (var r = 0; r < rows; r++)
              Row(
                children: [
                  for (var c = 0; c < 7; c++)
                    Expanded(
                      child: _buildCell(
                        r * 7 + c - leading + 1,
                        count,
                        c,
                        data,
                        roomy,
                      ),
                    ),
                ],
              ),
            const SizedBox(height: 16),
            const Divider(),
            const SizedBox(height: 16),
            Text(
              shortDate(_selected),
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            if (selectedDays.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Text(
                  '이날은 등록된 특일이 없어요.',
                  style: TextStyle(color: AppColors.muted),
                ),
              ),
            for (final day in selectedDays)
              DayRow(state: widget.state, day: day),
          ],
        );
      },
    );
  }

  static Color _weekColor(int column) => switch (column) {
    0 => AppColors.red,
    6 => AppColors.blue,
    _ => AppColors.muted,
  };

  Widget _buildCell(
    int day,
    int count,
    int column,
    YearData data,
    bool roomy,
  ) {
    final height = roomy ? 84.0 : 58.0;
    if (day < 1 || day > count) return SizedBox(height: height);

    final date = DateTime.utc(_month.year, _month.month, day);
    final items = data.byDate[date] ?? const <SpecialDay>[];
    final holiday = items.any((d) => d.isHoliday);
    final selected = date == _selected;
    final color = holiday
        ? AppColors.red
        : column == 0 || column == 6
        ? _weekColor(column)
        : AppColors.ink;
    final names = items.map((d) => d.name).join(', ');

    return Semantics(
      button: true,
      selected: selected,
      label: '${shortDate(date)}${names.isEmpty ? '' : ' $names'}',
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(6),
        onTap: () => setState(() => _selected = date),
        child: Container(
          height: height,
          margin: const EdgeInsets.all(1),
          padding: const EdgeInsets.fromLTRB(4, 6, 4, 4),
          decoration: BoxDecoration(
            color: holiday ? AppColors.redTint : null,
            borderRadius: BorderRadius.circular(6),
            border: selected
                ? Border.all(color: AppColors.ink, width: 1.5)
                : null,
          ),
          child: Column(
            children: [
              Text(
                '$day',
                style: TextStyle(
                  fontSize: 17,
                  height: 1.2,
                  fontWeight: date == _today || holiday
                      ? FontWeight.w700
                      : FontWeight.w400,
                  decoration: date == _today ? TextDecoration.underline : null,
                  color: color,
                ),
              ),
              const SizedBox(height: 4),
              if (items.isNotEmpty && roomy)
                Expanded(
                  child: Text(
                    items.length > 1
                        ? '${items.first.name} 외 ${items.length - 1}'
                        : items.first.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12,
                      height: 1.25,
                      color: AppColors.ofKind(items.first.mainKind),
                    ),
                  ),
                ),
              if (items.isNotEmpty && !roomy)
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (final item in items.take(3))
                      Container(
                        width: 6,
                        height: 6,
                        margin: const EdgeInsets.symmetric(horizontal: 1),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.ofKind(item.mainKind),
                        ),
                      ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 벽걸이 일력처럼 다음 공휴일을 크게 보여준다.
class _NextHoliday extends StatelessWidget {
  const _NextHoliday({required this.state, required this.today});
  final AppState state;
  final DateTime today;

  Future<SpecialDay?> _find() async {
    for (final year in [today.year, today.year + 1]) {
      final data = await state.loadYear(year);
      for (final day in data.days) {
        if (day.isHoliday && !day.date.isBefore(today)) return day;
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<SpecialDay?>(
      future: _find(),
      builder: (context, snapshot) {
        final day = snapshot.data;
        if (day == null) return const SizedBox.shrink();
        return Container(
          decoration: BoxDecoration(
            color: AppColors.red,
            borderRadius: BorderRadius.circular(6),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          child: DefaultTextStyle.merge(
            style: const TextStyle(color: Colors.white),
            child: Row(
              children: [
                Text(
                  '${day.date.day}',
                  style: const TextStyle(
                    fontSize: 84,
                    height: 1,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(width: 24),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '다음 빨간날 ${dDay(day.date)}',
                        style: const TextStyle(fontSize: 15),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        day.name,
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text('${day.date.year}년 ${shortDate(day.date)}'),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
