import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/special_day.dart';

class ApiException implements Exception {
  ApiException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// 한국천문연구원_특일 정보 (공공데이터포털 15012690).
class HolidayApi {
  HolidayApi({required String serviceKey, http.Client? client})
    : _key = _normalizeKey(serviceKey),
      _client = client ?? http.Client();

  static const _host = 'apis.data.go.kr';
  static const _path = '/B090041/openapi/service/SpcdeInfoService';

  final String _key;
  final http.Client _client;

  /// 포털은 Encoding/Decoding 키를 둘 다 준다. Uri가 다시 인코딩하므로
  /// 어느 쪽을 넣어도 동작하도록 디코딩된 형태로 맞춘다.
  static String _normalizeKey(String key) {
    final trimmed = key.trim();
    return trimmed.contains('%') ? Uri.decodeComponent(trimmed) : trimmed;
  }

  /// 한 해의 공휴일·국경일·기념일·24절기·잡절을 모두 가져와 합친다.
  Future<YearData> fetchYear(int year) async {
    if (_key.isEmpty) {
      throw ApiException('공공데이터포털 인증키가 아직 설정되지 않았어요.');
    }

    // 공휴일은 앱의 핵심이라 실패하면 그대로 오류를 올린다.
    final rest = await _fetch('getRestDeInfo', DayKind.holiday, year);
    if (rest.isEmpty) {
      throw ApiException('$year년 특일 정보는 아직 제공되지 않아요.');
    }

    final missing = <String>[];
    Future<List<SpecialDay>> optional(String operation, DayKind kind) async {
      try {
        return await _fetchWithMonthlyFallback(operation, kind, year);
      } catch (_) {
        missing.add(kind.label);
        return [];
      }
    }

    final others = await Future.wait([
      optional('getHoliDeInfo', DayKind.national),
      optional('getAnniversaryInfo', DayKind.anniversary),
      optional('get24DivisionsInfo', DayKind.solarTerm),
      optional('getSundryDayInfo', DayKind.sundry),
    ]);

    // 같은 날 같은 이름이 여러 목록에 나오면 하나로 합친다.
    final merged = <String, SpecialDay>{};
    for (final day in [...rest, ...others.expand((list) => list)]) {
      merged.update(day.id, (old) => old.merge(day), ifAbsent: () => day);
    }
    final days = merged.values.toList()
      ..sort((a, b) {
        final byDate = a.date.compareTo(b.date);
        return byDate != 0
            ? byDate
            : a.mainKind.index.compareTo(b.mainKind.index);
      });
    return YearData(year: year, days: days, missing: missing);
  }

  /// 명세상 solMonth가 필수인 목록이 있어, 연 단위 결과가 비면 월별로 다시 조회한다.
  Future<List<SpecialDay>> _fetchWithMonthlyFallback(
    String operation,
    DayKind kind,
    int year,
  ) async {
    final yearly = await _fetch(operation, kind, year);
    if (yearly.isNotEmpty) return yearly;
    final months = await Future.wait([
      for (var m = 1; m <= 12; m++) _fetch(operation, kind, year, month: m),
    ]);
    return months.expand((list) => list).toList();
  }

  Future<List<SpecialDay>> _fetch(
    String operation,
    DayKind kind,
    int year, {
    int? month,
  }) async {
    final uri = Uri.https(_host, '$_path/$operation', {
      'ServiceKey': _key,
      'solYear': '$year',
      'solMonth': ?month?.toString().padLeft(2, '0'),
      'numOfRows': '200',
      'pageNo': '1',
      '_type': 'json',
    });

    final http.Response response;
    try {
      response = await _client.get(uri).timeout(const Duration(seconds: 15));
    } on TimeoutException {
      throw ApiException('공공데이터 서버 응답이 늦어지고 있어요. 잠시 후 다시 시도해 주세요.');
    } on http.ClientException {
      throw ApiException('공공데이터 서버에 연결하지 못했어요. 인터넷 연결을 확인해 주세요.');
    }
    return _parse(utf8.decode(response.bodyBytes), kind);
  }

  static List<SpecialDay> _parse(String body, DayKind kind) {
    Object? json;
    try {
      json = jsonDecode(body);
    } on FormatException {
      json = null; // 게이트웨이 오류는 XML이나 일반 문자열로 오기도 한다.
    }
    final response = json is Map ? json['response'] : null;
    final header = response is Map ? response['header'] : null;
    if (header is! Map || header['resultCode'] != '00') {
      throw ApiException(_errorMessage(body));
    }

    // 결과가 없으면 items가 빈 문자열, 한 건이면 item이 배열이 아닌 객체로 온다.
    final payload = response is Map ? response['body'] : null;
    final items = payload is Map ? payload['items'] : null;
    final item = items is Map ? items['item'] : null;
    final rows = switch (item) {
      final List list => list,
      final Map map => [map],
      _ => const [],
    };

    return [
      for (final row in rows.whereType<Map>()) _toDay(row, kind),
    ];
  }

  static SpecialDay _toDay(Map row, DayKind source) {
    final name = '${row['dateName']}'.trim();
    final isHoliday = row['isHoliday'] == 'Y';
    return SpecialDay(
      date: fromLocdate(int.parse('${row['locdate']}')),
      name: name,
      isHoliday: isHoliday,
      kinds: {
        // 국경일 목록에는 일반 공휴일도 섞여 있어 이름으로 구분한다.
        if (source != DayKind.holiday && source != DayKind.national) source,
        if (isHoliday) DayKind.holiday,
        if (nationalDayNames.contains(name)) DayKind.national,
      },
    );
  }

  static String _errorMessage(String body) {
    if (body.contains('SERVICE_KEY_IS_NOT_REGISTERED')) {
      return '등록되지 않은 인증키예요. 발급 직후라면 반영까지 시간이 걸릴 수 있어요.';
    }
    if (body.contains('SERVICE_ACCESS_DENIED')) {
      return '이 인증키로는 특일 정보 활용신청이 확인되지 않아요.';
    }
    if (body.contains('LIMITED_NUMBER_OF_SERVICE_REQUESTS')) {
      return '공공데이터 호출 한도를 넘었어요. 나중에 다시 시도해 주세요.';
    }
    return '공공데이터 서버가 오류를 보냈어요. 잠시 후 다시 시도해 주세요.';
  }
}
