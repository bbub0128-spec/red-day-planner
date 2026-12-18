import 'package:firebase_core/firebase_core.dart';

/// 공공데이터포털 일반 인증키.
/// 저장소에 남기지 않고 GitHub Actions Secret(DATA_GO_KR_KEY)에서 주입한다.
const dataGoKrKey = String.fromEnvironment('DATA_GO_KR_KEY');

/// Firebase 콘솔 > 프로젝트 설정 > 내 앱(웹)의 firebaseConfig 값.
/// 웹 앱에서는 공개되는 식별자이며, 데이터 보호는 firestore.rules가 맡는다.
const firebaseOptions = FirebaseOptions(
  apiKey: 'AIzaSyDuuZQ5ZThpcYsD1QyAk8Clt2s_Z2HDc28',
  authDomain: 'red-day-planner.firebaseapp.com',
  projectId: 'red-day-planner',
  storageBucket: 'red-day-planner.firebasestorage.app',
  messagingSenderId: '776429382003',
  appId: '1:776429382003:web:3fa9f1a6a642647c09bd06',
);

bool get isFirebaseConfigured =>
    firebaseOptions.apiKey.isNotEmpty && firebaseOptions.appId.isNotEmpty;
