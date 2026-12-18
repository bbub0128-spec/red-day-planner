import '../models/special_day.dart';

class AppUser {
  const AppUser({required this.uid, required this.email, required this.name});
  final String uid;
  final String email;
  final String name;
}

class AccountException implements Exception {
  AccountException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// 회원 관리와 개인 데이터 저장. 화면은 이 인터페이스만 안다.
abstract class AccountService {
  Stream<AppUser?> get userChanges;

  Future<AppUser> signUp({
    required String email,
    required String password,
    required String name,
  });
  Future<void> signIn({required String email, required String password});
  Future<void> signOut();

  Stream<List<Bookmark>> watchBookmarks(String uid);
  Future<void> saveBookmark(String uid, Bookmark bookmark);
  Future<void> deleteBookmark(String uid, String id);

  Stream<List<LeavePlan>> watchPlans(String uid);
  Future<void> savePlan(String uid, LeavePlan plan);
  Future<void> deletePlan(String uid, String id);
}
