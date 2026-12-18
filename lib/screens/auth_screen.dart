import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../theme.dart';

/// 로그인 화면을 열고, 로그인에 성공했는지 돌려준다.
Future<bool> openAuth(BuildContext context, AppState state) async {
  final ok = await Navigator.of(context).push<bool>(
    MaterialPageRoute(builder: (_) => AuthScreen(state: state)),
  );
  return ok ?? false;
}

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key, required this.state});
  final AppState state;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _signUp = false;
  bool _hidden = true;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy || !_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final email = _email.text.trim();
    try {
      if (_signUp) {
        await widget.state.signUp(email, _password.text, _name.text.trim());
      } else {
        await widget.state.account!.signIn(
          email: email,
          password: _password.text,
        );
        // 로그인 상태가 앱에 반영된 뒤에 이전 화면의 동작을 이어간다.
        while (widget.state.user == null) {
          await Future<void>.delayed(const Duration(milliseconds: 50));
        }
      }
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = '$e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = _signUp ? '회원가입' : '로그인';
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.desk,
        leading: IconButton(
          tooltip: '뒤로',
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(false),
        ),
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: widget.state.account == null
                ? const Text(
                    'Firebase 설정이 아직 연결되지 않아 로그인을 쓸 수 없어요.',
                    textAlign: TextAlign.center,
                  )
                : _buildForm(title),
          ),
        ),
      ),
    );
  }

  Widget _buildForm(String title) {
    return AutofillGroup(
      child: Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              title,
              style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            const Text(
              '즐겨찾기와 메모, 연휴 계획을 저장하려면 계정이 필요해요.',
              style: TextStyle(color: AppColors.muted, height: 1.5),
            ),
            const SizedBox(height: 24),
            if (_signUp) ...[
              TextFormField(
                controller: _name,
                autofillHints: const [AutofillHints.name],
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(labelText: '이름'),
                validator: (v) =>
                    (v ?? '').trim().isEmpty ? '이름을 입력해 주세요.' : null,
              ),
              const SizedBox(height: 16),
            ],
            TextFormField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [AutofillHints.email],
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: '아이디 (이메일)',
                hintText: 'name@example.com',
              ),
              validator: (v) =>
                  RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(
                    (v ?? '').trim(),
                  )
                  ? null
                  : '이메일 형식으로 입력해 주세요.',
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _password,
              obscureText: _hidden,
              autofillHints: [
                _signUp ? AutofillHints.newPassword : AutofillHints.password,
              ],
              onFieldSubmitted: (_) => _submit(),
              decoration: InputDecoration(
                labelText: '비밀번호',
                helperText: _signUp ? '6자 이상' : null,
                suffixIcon: IconButton(
                  tooltip: _hidden ? '비밀번호 보기' : '비밀번호 숨기기',
                  icon: Icon(
                    _hidden ? Icons.visibility : Icons.visibility_off,
                  ),
                  onPressed: () => setState(() => _hidden = !_hidden),
                ),
              ),
              validator: (v) =>
                  (v ?? '').length < 6 ? '비밀번호를 6자 이상 입력해 주세요.' : null,
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: 16),
                child: Text(
                  _error!,
                  style: const TextStyle(color: AppColors.red),
                ),
              ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _busy ? null : _submit,
              child: Text(_busy ? '잠시만요' : title),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: _busy
                  ? null
                  : () => setState(() {
                      _signUp = !_signUp;
                      _error = null;
                    }),
              child: Text(_signUp ? '이미 계정이 있어요' : '처음이에요, 회원가입하기'),
            ),
          ],
        ),
      ),
    );
  }
}
