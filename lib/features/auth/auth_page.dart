// Flutter 3.50 deprecates the legacy umbrella import; keep the stable Material API.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../core/services/auth_service.dart';

class AuthPage extends StatefulWidget {
  const AuthPage({required this.authService, super.key});

  final AuthService? authService;

  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  final _formKey = GlobalKey<FormState>();
  final _account = TextEditingController();
  final _password = TextEditingController();
  final _displayName = TextEditingController();
  bool _isRegister = false;
  bool _obscurePassword = true;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _account.dispose();
    _password.dispose();
    _displayName.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (widget.authService == null) return;
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (_isRegister) {
        await widget.authService!.signUp(
          account: _account.text.trim(),
          password: _password.text,
          displayName: _displayName.text.trim(),
        );
      } else {
        await widget.authService!.signIn(
          account: _account.text.trim(),
          password: _password.text,
        );
      }
      final profile = await widget.authService!.fetchCurrentProfile();
      if (!mounted) return;
      Navigator.of(context).pop(profile);
    } on AuthFailure catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = '目前無法連線，請稍後再試。請確認服務已部署。');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String? _validateAccount(String? value) {
    final account = value?.trim() ?? '';
    if (account.length < 4 || account.length > 32) {
      return '帳號需為 4 至 32 個字元';
    }
    if (!RegExp(r'^[a-zA-Z0-9_]+$').hasMatch(account)) {
      return '僅可使用英文字母、數字及底線';
    }
    return null;
  }

  String? _validatePassword(String? value) {
    final password = value ?? '';
    if (_isRegister && password.length < 8) return '密碼至少需要 8 個字元';
    if (password.isEmpty) return '請輸入密碼';
    if (password.length > 128) return '密碼不可超過 128 個字元';
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final available = widget.authService != null;
    return Scaffold(
      appBar: AppBar(title: Text(_isRegister ? '建立 StarJoy 帳號' : '登入 StarJoy')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(22),
          children: [
            const SizedBox(height: 18),
            const Icon(Icons.auto_awesome, size: 54, color: Color(0xFF7657D5)),
            const SizedBox(height: 12),
            Text(
              _isRegister ? '加入星樂派對' : '歡迎回到星樂派對',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              '帳號資料由 StarJoy 伺服器驗證，登入憑證會安全保存於裝置。',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            if (!available)
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Text(
                    '登入服務尚未部署，因此目前不能建立或登入真實帳號。'
                    '待後端 HTTPS 網址設定完成後，這裡就能連線使用。',
                  ),
                ),
              ),
            Form(
              key: _formKey,
              child: Column(
                children: [
                  if (_isRegister) ...[
                    TextFormField(
                      controller: _displayName,
                      textInputAction: TextInputAction.next,
                      maxLength: 24,
                      decoration: const InputDecoration(
                        labelText: '玩家暱稱',
                        prefixIcon: Icon(Icons.badge_outlined),
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) {
                        if (_isRegister && (value?.trim().isEmpty ?? true)) {
                          return '請輸入玩家暱稱';
                        }
                        if ((value?.trim().length ?? 0) > 24) return '暱稱最多 24 個字';
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                  ],
                  TextFormField(
                    controller: _account,
                    enabled: available && !_busy,
                    textInputAction: TextInputAction.next,
                    autocorrect: false,
                    decoration: const InputDecoration(
                      labelText: '帳號',
                      hintText: '4 至 32 個英文字母、數字或底線',
                      prefixIcon: Icon(Icons.person_outline),
                      border: OutlineInputBorder(),
                    ),
                    validator: _validateAccount,
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _password,
                    enabled: available && !_busy,
                    obscureText: _obscurePassword,
                    textInputAction: TextInputAction.done,
                    onFieldSubmitted: (_) => _submit(),
                    decoration: InputDecoration(
                      labelText: '密碼',
                      prefixIcon: const Icon(Icons.lock_outline),
                      border: const OutlineInputBorder(),
                      suffixIcon: IconButton(
                        onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                        icon: Icon(_obscurePassword ? Icons.visibility : Icons.visibility_off),
                      ),
                    ),
                    validator: _validatePassword,
                  ),
                ],
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
            ],
            const SizedBox(height: 20),
            FilledButton(
              onPressed: available && !_busy ? _submit : null,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 13),
                child: _busy
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(_isRegister ? '註冊帳號' : '登入'),
              ),
            ),
            TextButton(
              onPressed: _busy
                  ? null
                  : () => setState(() {
                        _isRegister = !_isRegister;
                        _error = null;
                      }),
              child: Text(_isRegister ? '已有帳號？返回登入' : '還沒有帳號？立即註冊'),
            ),
          ],
        ),
      ),
    );
  }
}
