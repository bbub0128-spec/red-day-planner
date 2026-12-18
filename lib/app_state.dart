import 'dart:async';

import 'package:flutter/foundation.dart';

import 'models/special_day.dart';
import 'services/account_service.dart';
import 'services/holiday_api.dart';

/// 앱 전체가 공유하는 상태: 연도별 특일, 로그인 사용자, 저장한 항목.
class AppState extends ChangeNotifier {
  AppState({required this.api, required this.account}) {
    _userSub = account?.userChanges.listen(_onUserChanged);
  }

  final HolidayApi api;

  /// Firebase 설정이 없으면 null이고, 조회 기능만 동작한다.
  final AccountService? account;

  AppUser? user;
  List<Bookmark> bookmarks = [];
  List<LeavePlan> plans = [];
  String? savedError;

  final _years = <int, Future<YearData>>{};
  StreamSubscription<AppUser?>? _userSub;
  final _savedSubs = <StreamSubscription<Object?>>[];

  /// 한 번 받은 연도는 다시 호출하지 않는다. 실패한 연도는 다시 시도할 수 있다.
  Future<YearData> loadYear(int year) {
    return _years[year] ??= api.fetchYear(year).onError<Object>((e, st) {
      _years.remove(year);
      Error.throwWithStackTrace(e, st);
    });
  }

  void _onUserChanged(AppUser? next) {
    final sameAccount = next?.uid == user?.uid;
    user = next;
    if (!sameAccount) _watchSaved(next);
    notifyListeners();
  }

  void _watchSaved(AppUser? next) {
    for (final sub in _savedSubs) {
      sub.cancel();
    }
    _savedSubs.clear();
    bookmarks = [];
    plans = [];
    savedError = null;
    if (next == null) return;

    void onError(Object _) {
      savedError = '저장한 항목을 불러오지 못했어요. 새로고침해 주세요.';
      notifyListeners();
    }

    _savedSubs
      ..add(
        account!.watchBookmarks(next.uid).listen((list) {
          bookmarks = list;
          notifyListeners();
        }, onError: onError),
      )
      ..add(
        account!.watchPlans(next.uid).listen((list) {
          plans = list;
          notifyListeners();
        }, onError: onError),
      );
  }

  Future<void> signUp(String email, String password, String name) async {
    final created = await account!.signUp(
      email: email,
      password: password,
      name: name,
    );
    _onUserChanged(created); // 이름이 바로 보이도록 먼저 반영
  }

  bool isBookmarked(String id) => bookmarks.any((b) => b.id == id);
  bool isPlanSaved(String id) => plans.any((p) => p.id == id);

  Future<void> toggleBookmark(SpecialDay day) => isBookmarked(day.id)
      ? account!.deleteBookmark(user!.uid, day.id)
      : account!.saveBookmark(user!.uid, Bookmark.fromDay(day));

  Future<void> saveMemo(Bookmark bookmark, String memo) =>
      account!.saveBookmark(user!.uid, bookmark.withMemo(memo));

  Future<void> removeBookmark(String id) =>
      account!.deleteBookmark(user!.uid, id);

  Future<void> togglePlan(LeavePlan plan) => isPlanSaved(plan.id)
      ? account!.deletePlan(user!.uid, plan.id)
      : account!.savePlan(user!.uid, plan);

  @override
  void dispose() {
    _userSub?.cancel();
    for (final sub in _savedSubs) {
      sub.cancel();
    }
    super.dispose();
  }
}
