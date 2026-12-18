/// 화면에서 쓰는 특일 분류.
enum DayKind {
  holiday('공휴일'),
  national('국경일'),
  anniversary('기념일'),
  solarTerm('24절기'),
  sundry('잡절');

  const DayKind(this.label);
  final String label;
}

/// 「국경일에 관한 법률」이 정한 5대 국경일.
const nationalDayNames = {'삼일절', '제헌절', '광복절', '개천절', '한글날'};

/// API가 주는 공식 명칭과 평소 부르는 이름이 다른 경우의 검색어.
const _searchAliases = {
  '1월1일': '신정 새해 설',
  '기독탄신일': '크리스마스 성탄절',
  '부처님오신날': '석가탄신일',
  '삼일절': '3.1절 3·1절',
  '추석': '한가위',
};

class SpecialDay {
  SpecialDay({
    required this.date,
    required this.name,
    required this.kinds,
    required this.isHoliday,
  });

  /// 시간대 영향을 받지 않도록 UTC 자정으로 다룬다.
  final DateTime date;
  final String name;
  final Set<DayKind> kinds;

  /// 공공기관이 쉬는 날인지 여부 (API의 isHoliday == 'Y').
  final bool isHoliday;

  /// Firestore 문서 ID로도 쓰기 때문에 '/'를 없앤다.
  String get id => '${toLocdate(date)}_${name.replaceAll('/', '-')}';

  DayKind get mainKind =>
      DayKind.values.firstWhere(kinds.contains, orElse: () => DayKind.sundry);

  bool matches(String query) {
    final q = query.replaceAll(' ', '').toLowerCase();
    if (q.isEmpty) return true;
    final target = '$name${_searchAliases[name] ?? ''}'
        .replaceAll(' ', '')
        .toLowerCase();
    return target.contains(q);
  }

  SpecialDay merge(SpecialDay other) => SpecialDay(
    date: date,
    name: name,
    kinds: {...kinds, ...other.kinds},
    isHoliday: isHoliday || other.isHoliday,
  );
}

/// 한 해 치 특일 묶음.
class YearData {
  YearData({required this.year, required this.days, this.missing = const []}) {
    for (final day in days) {
      byDate.putIfAbsent(day.date, () => []).add(day);
    }
  }

  final int year;
  final List<SpecialDay> days;

  /// 불러오지 못한 분류 이름. 비어 있으면 전부 정상.
  final List<String> missing;
  final Map<DateTime, List<SpecialDay>> byDate = {};

  Map<DateTime, String> get holidayNames => {
    for (final day in days)
      if (day.isHoliday) day.date: day.name,
  };
}

/// 즐겨찾기한 특일과 한 줄 메모.
class Bookmark {
  Bookmark({
    required this.id,
    required this.date,
    required this.name,
    required this.kind,
    required this.isHoliday,
    this.memo = '',
  });

  factory Bookmark.fromDay(SpecialDay day) => Bookmark(
    id: day.id,
    date: day.date,
    name: day.name,
    kind: day.mainKind,
    isHoliday: day.isHoliday,
  );

  factory Bookmark.fromMap(String id, Map<String, dynamic> map) => Bookmark(
    id: id,
    date: fromLocdate((map['date'] as num).toInt()),
    name: map['name'] as String? ?? '',
    kind: DayKind.values.firstWhere(
      (k) => k.name == map['kind'],
      orElse: () => DayKind.sundry,
    ),
    isHoliday: map['isHoliday'] as bool? ?? false,
    memo: map['memo'] as String? ?? '',
  );

  final String id;
  final DateTime date;
  final String name;
  final DayKind kind;
  final bool isHoliday;
  final String memo;

  Bookmark withMemo(String value) => Bookmark(
    id: id,
    date: date,
    name: name,
    kind: kind,
    isHoliday: isHoliday,
    memo: value,
  );

  Map<String, dynamic> toMap() => {
    'date': toLocdate(date),
    'name': name,
    'kind': kind.name,
    'isHoliday': isHoliday,
    'memo': memo,
  };
}

/// 연차를 붙여 만든 연휴 한 건.
class LeavePlan {
  LeavePlan({
    required this.start,
    required this.end,
    required this.leaveDays,
    required this.holidays,
  });

  factory LeavePlan.fromMap(Map<String, dynamic> map) => LeavePlan(
    start: fromLocdate((map['start'] as num).toInt()),
    end: fromLocdate((map['end'] as num).toInt()),
    leaveDays: [
      for (final d in map['leaveDays'] as List? ?? const [])
        fromLocdate((d as num).toInt()),
    ],
    holidays: {
      for (final e in (map['holidays'] as Map? ?? const {}).entries)
        fromLocdate(int.parse(e.key as String)): e.value as String,
    },
  );

  final DateTime start;
  final DateTime end;
  final List<DateTime> leaveDays;

  /// 기간 안에 들어 있는 공휴일 (날짜 → 이름).
  final Map<DateTime, String> holidays;

  int get length => end.difference(start).inDays + 1;
  String get id => '${toLocdate(start)}_${toLocdate(end)}';
  List<DateTime> get dates => [
    for (var i = 0; i < length; i++) start.add(Duration(days: i)),
  ];

  Map<String, dynamic> toMap() => {
    'start': toLocdate(start),
    'end': toLocdate(end),
    'leaveDays': [for (final d in leaveDays) toLocdate(d)],
    'holidays': {for (final e in holidays.entries) '${toLocdate(e.key)}': e.value},
  };
}

// ── 날짜 도우미 ───────────────────────────────────────────────

/// 20270101 형태의 정수를 날짜로 바꾼다.
DateTime fromLocdate(int v) =>
    DateTime.utc(v ~/ 10000, v ~/ 100 % 100, v % 100);

int toLocdate(DateTime d) => d.year * 10000 + d.month * 100 + d.day;

/// 보는 사람의 시간대와 상관없이 한국 기준 오늘.
DateTime todayInKorea() {
  final kst = DateTime.now().toUtc().add(const Duration(hours: 9));
  return DateTime.utc(kst.year, kst.month, kst.day);
}

const _weekdays = ['월', '화', '수', '목', '금', '토', '일'];
String weekdayOf(DateTime d) => _weekdays[d.weekday - 1];
String shortDate(DateTime d) => '${d.month}월 ${d.day}일 (${weekdayOf(d)})';

String dDay(DateTime date) {
  final diff = date.difference(todayInKorea()).inDays;
  if (diff == 0) return '오늘';
  return diff > 0 ? 'D-$diff' : '${-diff}일 지남';
}
