import '../models/special_day.dart';

/// 연차 [leaveCount]일로 만들 수 있는 가장 긴 연휴들을 찾는다.
///
/// 1. 시작일마다 평일이 [leaveCount]개를 넘지 않을 때까지 뒤로 늘린다.
/// 2. 공휴일이 하나도 없는 구간(평범한 주말)은 버린다.
/// 3. 긴 순서로 정렬하고, 이미 고른 연휴와 겹치면 건너뛴다.
///
/// [holidays]에 다음 해 공휴일까지 넣으면 연말연시 연휴도 이어서 계산한다.
List<LeavePlan> findBreaks({
  required int year,
  required int leaveCount,
  required Map<DateTime, String> holidays,
  DateTime? notBefore,
  int limit = 8,
}) {
  bool isOff(DateTime d) =>
      d.weekday >= DateTime.saturday || holidays.containsKey(d);
  const oneDay = Duration(days: 1);

  final candidates = <LeavePlan>[];
  final lastStart = DateTime.utc(year, 12, 31);
  for (
    var start = DateTime.utc(year);
    !start.isAfter(lastStart);
    start = start.add(oneDay)
  ) {
    if (notBefore != null && start.isBefore(notBefore)) continue;

    final leave = <DateTime>[];
    final included = <DateTime, String>{};
    var cursor = start;
    while (true) {
      if (!isOff(cursor)) {
        if (leave.length == leaveCount) break;
        leave.add(cursor);
      } else if (holidays[cursor] case final name?) {
        included[cursor] = name;
      }
      cursor = cursor.add(oneDay);
    }

    final end = cursor.subtract(oneDay);
    final length = end.difference(start).inDays + 1;
    if (included.isEmpty || length < 3) continue;
    candidates.add(
      LeavePlan(start: start, end: end, leaveDays: leave, holidays: included),
    );
  }

  candidates.sort((a, b) {
    final byLength = b.length.compareTo(a.length);
    if (byLength != 0) return byLength;
    final byLeave = a.leaveDays.length.compareTo(b.leaveDays.length);
    return byLeave != 0 ? byLeave : a.start.compareTo(b.start);
  });

  final picked = <LeavePlan>[];
  for (final plan in candidates) {
    final overlaps = picked.any(
      (p) => !plan.start.isAfter(p.end) && !plan.end.isBefore(p.start),
    );
    if (overlaps) continue;
    picked.add(plan);
    if (picked.length == limit) break;
  }
  return picked;
}
