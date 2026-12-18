import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../models/special_day.dart';
import '../screens/auth_screen.dart';
import '../theme.dart';

void showMessage(BuildContext context, String text) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));
}

/// 로그인이 필요한 동작을 감싼다. 비로그인이면 로그인 화면을 먼저 연다.
Future<void> runSigned(
  BuildContext context,
  AppState state,
  Future<void> Function() action, {
  String? done,
}) async {
  if (state.user == null) {
    final ok = await openAuth(context, state);
    if (!ok || !context.mounted) return;
  }
  try {
    await action();
    if (done != null && context.mounted) showMessage(context, done);
  } catch (e) {
    if (context.mounted) showMessage(context, '$e');
  }
}

/// 화면 폭에 맞춰 가운데 정렬되는 스크롤 본문.
class PageBody extends StatelessWidget {
  const PageBody({super.key, required this.children, this.maxWidth = 880});
  final List<Widget> children;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 700;
    return SingleChildScrollView(
      primary: false, // 탭마다 스크롤 위치를 따로 둔다
      padding: EdgeInsets.symmetric(
        horizontal: wide ? 32 : 16,
        vertical: wide ? 32 : 20,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: children,
          ),
        ),
      ),
    );
  }
}

class PageTitle extends StatelessWidget {
  const PageTitle(this.title, {super.key, this.subtitle});
  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 20),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700),
        ),
        if (subtitle != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              subtitle!,
              style: const TextStyle(color: AppColors.muted, height: 1.5),
            ),
          ),
      ],
    ),
  );
}

class Paper extends StatelessWidget {
  const Paper({super.key, required this.child, this.padding});
  final Widget child;
  final EdgeInsets? padding;

  @override
  Widget build(BuildContext context) => Material(
    color: AppColors.paper,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(6),
      side: const BorderSide(color: AppColors.line),
    ),
    clipBehavior: Clip.antiAlias,
    child: Padding(padding: padding ?? const EdgeInsets.all(20), child: child),
  );
}

/// 특일 데이터를 불러오는 동안·실패했을 때의 화면을 한곳에서 처리한다.
class YearLoader extends StatefulWidget {
  const YearLoader({
    super.key,
    required this.state,
    required this.year,
    required this.builder,
  });
  final AppState state;
  final int year;
  final Widget Function(BuildContext context, YearData data) builder;

  @override
  State<YearLoader> createState() => _YearLoaderState();
}

class _YearLoaderState extends State<YearLoader> {
  late Future<YearData> _future = widget.state.loadYear(widget.year);

  @override
  void didUpdateWidget(YearLoader old) {
    super.didUpdateWidget(old);
    if (old.year != widget.year) _future = widget.state.loadYear(widget.year);
  }

  void _retry() =>
      setState(() => _future = widget.state.loadYear(widget.year));

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<YearData>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 80),
            child: Center(child: CircularProgressIndicator()),
          );
        }
        if (snapshot.hasError) {
          return Paper(
            child: Column(
              children: [
                Text('${snapshot.error}', textAlign: TextAlign.center),
                const SizedBox(height: 16),
                OutlinedButton(onPressed: _retry, child: const Text('다시 불러오기')),
              ],
            ),
          );
        }
        final data = snapshot.requireData;
        if (data.missing.isEmpty) return widget.builder(context, data);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                '${data.missing.join(', ')} 정보는 지금 불러오지 못했어요.',
                style: const TextStyle(color: AppColors.amber),
              ),
            ),
            widget.builder(context, data),
          ],
        );
      },
    );
  }
}

/// 칩의 기본 글자 흐림(fade) 효과가 한글 아랫부분을 가리지 않게 한다.
class ChipLabel extends StatelessWidget {
  const ChipLabel(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) =>
      Text(text, softWrap: false, overflow: TextOverflow.visible);
}

class YearChips extends StatelessWidget {
  const YearChips({super.key, required this.year, required this.onChanged});
  final int year;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final now = todayInKorea().year;
    return Wrap(
      spacing: 8,
      children: [
        for (final y in [now, now + 1])
          ChoiceChip(
            label: ChipLabel('$y년'),
            selected: y == year,
            onSelected: (_) => onChanged(y),
          ),
      ],
    );
  }
}

class KindTag extends StatelessWidget {
  const KindTag(this.kind, {super.key});
  final DayKind kind;

  @override
  Widget build(BuildContext context) => Text(
    kind.label,
    style: TextStyle(
      fontSize: 13,
      fontWeight: FontWeight.w700,
      color: AppColors.ofKind(kind),
    ),
  );
}

/// 특일 한 줄. 별표로 즐겨찾기를 켜고 끈다.
class DayRow extends StatelessWidget {
  const DayRow({super.key, required this.state, required this.day});
  final AppState state;
  final SpecialDay day;

  @override
  Widget build(BuildContext context) {
    final saved = state.isBookmarked(day.id);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          SizedBox(
            width: 44,
            child: Text(
              '${day.date.day}',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w700,
                color: day.isHoliday ? AppColors.red : AppColors.ink,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  day.name,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Wrap(
                  spacing: 8,
                  children: [
                    Text(
                      '${shortDate(day.date)}  ${dDay(day.date)}',
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.muted,
                      ),
                    ),
                    for (final kind in DayKind.values)
                      if (day.kinds.contains(kind)) KindTag(kind),
                  ],
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: saved ? '즐겨찾기 해제' : '즐겨찾기 추가',
            icon: Icon(
              saved ? Icons.star : Icons.star_border,
              color: saved ? AppColors.red : AppColors.muted,
            ),
            onPressed: () => runSigned(
              context,
              state,
              () => state.toggleBookmark(day),
              done: saved ? '즐겨찾기에서 뺐어요' : '내 기록에 저장했어요',
            ),
          ),
        ],
      ),
    );
  }
}

/// 연휴 하루하루를 칸으로 보여준다. 빨강=공휴일, 테두리=연차, 회색=주말.
class BreakStrip extends StatelessWidget {
  const BreakStrip({super.key, required this.plan});
  final LeavePlan plan;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 4,
    runSpacing: 4,
    children: [for (final date in plan.dates) _cell(date)],
  );

  Widget _cell(DateTime date) {
    final holiday = plan.holidays[date];
    final leave = plan.leaveDays.contains(date);
    final (background, foreground, label) = holiday != null
        ? (AppColors.red, Colors.white, holiday)
        : leave
        ? (AppColors.paper, AppColors.ink, '연차')
        : (AppColors.desk, AppColors.ink, '주말');
    return Tooltip(
      message: '${shortDate(date)} $label',
      child: Container(
        width: 44,
        height: 52,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(4),
          border: leave ? Border.all(color: AppColors.ink, width: 1.5) : null,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              weekdayOf(date),
              style: TextStyle(fontSize: 12, color: foreground),
            ),
            Text(
              '${date.day}',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: foreground,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 연휴 한 건: 총 일수, 기간, 쓰는 연차, 날짜 칸.
class PlanCard extends StatelessWidget {
  const PlanCard({super.key, required this.plan, required this.action});
  final LeavePlan plan;
  final Widget action;

  @override
  Widget build(BuildContext context) {
    final leave = plan.leaveDays.isEmpty
        ? '연차 없이 쉬어요'
        : '연차 ${plan.leaveDays.length}일: '
              '${plan.leaveDays.map(shortDate).join(', ')}';
    return Paper(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${plan.length}일',
                style: const TextStyle(
                  fontSize: 32,
                  height: 1.1,
                  fontWeight: FontWeight.w700,
                  color: AppColors.red,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${shortDate(plan.start)} ~ ${shortDate(plan.end)}',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      plan.holidays.values.toSet().join(', '),
                      style: const TextStyle(color: AppColors.muted),
                    ),
                  ],
                ),
              ),
              action,
            ],
          ),
          const SizedBox(height: 14),
          BreakStrip(plan: plan),
          const SizedBox(height: 12),
          Text(leave, style: const TextStyle(height: 1.4)),
        ],
      ),
    );
  }
}
