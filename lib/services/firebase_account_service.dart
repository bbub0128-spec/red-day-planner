import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/special_day.dart';
import 'account_service.dart';

class FirebaseAccountService implements AccountService {
  final _auth = FirebaseAuth.instance;
  final _db = FirebaseFirestore.instance;

  DocumentReference<Map<String, dynamic>> _userDoc(String uid) =>
      _db.collection('users').doc(uid);

  @override
  Stream<AppUser?> get userChanges => _auth.userChanges().map(
    (user) => user == null ? null : _toAppUser(user, user.displayName),
  );

  AppUser _toAppUser(User user, String? name) => AppUser(
    uid: user.uid,
    email: user.email ?? '',
    name: (name == null || name.isEmpty) ? '회원' : name,
  );

  @override
  Future<AppUser> signUp({
    required String email,
    required String password,
    required String name,
  }) async {
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      final user = credential.user!;
      await user.updateDisplayName(name);
      await _userDoc(user.uid).set({
        'email': email,
        'name': name,
        'createdAt': FieldValue.serverTimestamp(),
      });
      return _toAppUser(user, name);
    } on FirebaseException catch (e) {
      throw AccountException(_message(e.code));
    }
  }

  @override
  Future<void> signIn({required String email, required String password}) async {
    try {
      await _auth.signInWithEmailAndPassword(email: email, password: password);
    } on FirebaseException catch (e) {
      throw AccountException(_message(e.code));
    }
  }

  @override
  Future<void> signOut() => _auth.signOut();

  @override
  Stream<List<Bookmark>> watchBookmarks(String uid) => _userDoc(uid)
      .collection('bookmarks')
      .orderBy('date')
      .snapshots()
      .map((s) => [for (final d in s.docs) Bookmark.fromMap(d.id, d.data())]);

  @override
  Future<void> saveBookmark(String uid, Bookmark bookmark) => _guard(
    _userDoc(uid).collection('bookmarks').doc(bookmark.id).set(bookmark.toMap()),
  );

  @override
  Future<void> deleteBookmark(String uid, String id) =>
      _guard(_userDoc(uid).collection('bookmarks').doc(id).delete());

  @override
  Stream<List<LeavePlan>> watchPlans(String uid) => _userDoc(uid)
      .collection('plans')
      .orderBy('start')
      .snapshots()
      .map((s) => [for (final d in s.docs) LeavePlan.fromMap(d.data())]);

  @override
  Future<void> savePlan(String uid, LeavePlan plan) =>
      _guard(_userDoc(uid).collection('plans').doc(plan.id).set(plan.toMap()));

  @override
  Future<void> deletePlan(String uid, String id) =>
      _guard(_userDoc(uid).collection('plans').doc(id).delete());

  Future<void> _guard(Future<void> work) async {
    try {
      await work;
    } on FirebaseException catch (e) {
      throw AccountException(_message(e.code));
    }
  }

  static String _message(String code) => switch (code) {
    'email-already-in-use' => '이미 가입된 이메일이에요. 로그인해 주세요.',
    'invalid-email' => '이메일 형식을 확인해 주세요.',
    'weak-password' => '비밀번호는 6자 이상이어야 해요.',
    'user-not-found' ||
    'wrong-password' ||
    'invalid-credential' => '이메일 또는 비밀번호가 맞지 않아요.',
    'too-many-requests' => '시도가 너무 많았어요. 잠시 후 다시 시도해 주세요.',
    'network-request-failed' => '인터넷 연결을 확인해 주세요.',
    'operation-not-allowed' => 'Firebase에서 이메일/비밀번호 로그인이 꺼져 있어요.',
    'permission-denied' => '저장 권한이 없어요. Firestore 규칙을 확인해 주세요.',
    _ => '요청을 처리하지 못했어요. ($code)',
  };
}
