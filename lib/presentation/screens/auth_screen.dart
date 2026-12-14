import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../data/auth/auth_service.dart';
import '../providers/app_providers.dart';

class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({super.key});

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  bool _isSignUp = false;
  bool _kvkkAccepted = false;
  bool _analyticsOptIn = false;
  bool _submitting = false;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final email = _emailCtrl.text.trim();
    final password = _passwordCtrl.text;

    if (email.isEmpty || password.length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Geçerli e-posta ve en az 6 karakterlik şifre gir.'),
        ),
      );
      return;
    }

    if (_isSignUp && !_kvkkAccepted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Devam etmek için KVKK Aydınlatma Metni\'ni onaylamalısın.'),
        ),
      );
      return;
    }

    setState(() => _submitting = true);
    try {
      final auth = ref.read(authServiceProvider);
      if (_isSignUp) {
        await auth.signUpWithEmail(email: email, password: password);
        ref
            .read(settingsRepositoryProvider)
            .updateAnalyticsConsent(_analyticsOptIn);
      } else {
        await auth.signInWithEmail(email: email, password: password);
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Hesap oturumu açıldı')),
        );
        context.pop();
      }
    } on AuthExceptionMessage catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message)),
        );
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  void _showProviderSetupHint(String providerName) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '$providerName ile giriş Firebase Console\'da OAuth yapılandırması tamamlandığında aktifleşir.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.dipnotColors;
    final auth = ref.watch(authServiceProvider);
    final summary = auth.currentSummary();

    return Scaffold(
      appBar: AppBar(title: const Text('Bulut Hesabı & Senkronizasyon')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        children: [
          if (!summary.isFirebaseConfigured)
            Card(
              color: palette.secondarySurface,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.cloud_off_outlined, color: palette.accent),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Çevrimdışı Yerel Mod Aktif',
                            style: Theme.of(context)
                                .textTheme
                                .titleSmall
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Tüm notların, kitapların ve alışkanlıkların cihazında güvenle saklanır. Bulut senkronizasyonu için FlutterFire yapılandırması tamamlandığında buradan giriş yapabilirsin.',
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.copyWith(color: palette.textSecondary),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 16),
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: false, label: Text('Giriş Yap')),
              ButtonSegment(value: true, label: Text('Hesap Oluştur')),
            ],
            selected: {_isSignUp},
            onSelectionChanged: (s) => setState(() => _isSignUp = s.first),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _emailCtrl,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
            decoration: const InputDecoration(
              labelText: 'E-posta',
              hintText: 'ornek@eposta.com',
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _passwordCtrl,
            obscureText: true,
            autofillHints: const [AutofillHints.password],
            decoration: const InputDecoration(
              labelText: 'Şifre',
              hintText: 'En az 6 karakter',
            ),
          ),
          if (_isSignUp) ...[
            const SizedBox(height: 12),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              value: _kvkkAccepted,
              onChanged: (v) => setState(() => _kvkkAccepted = v ?? false),
              title: const Text(
                'KVKK Aydınlatma Metni\'ni okudum ve anladım (Zorunlu)',
              ),
              controlAffinity: ListTileControlAffinity.leading,
            ),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              value: _analyticsOptIn,
              onChanged: (v) => setState(() => _analyticsOptIn = v ?? false),
              title: const Text(
                'Anonim kullanım ve çökme istatistiklerini paylaş (İsteğe bağlı, not içeriği gönderilmez)',
              ),
              controlAffinity: ListTileControlAffinity.leading,
            ),
          ],
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _submitting ? null : _submit,
            child: _submitting
                ? const SizedBox(
                    height: 18,
                    width: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(_isSignUp ? 'Kayıt Ol' : 'Giriş Yap'),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              const Expanded(child: Divider()),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text(
                  'veya',
                  style: TextStyle(color: palette.textSecondary),
                ),
              ),
              const Expanded(child: Divider()),
            ],
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: () => _showProviderSetupHint('Google'),
            icon: const Icon(Icons.g_mobiledata, size: 24),
            label: const Text('Google ile Devam Et'),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () => _showProviderSetupHint('Apple'),
            icon: const Icon(Icons.apple, size: 20),
            label: const Text('Apple ile Devam Et'),
          ),
          const SizedBox(height: 16),
          TextButton(
            onPressed: () => context.pop(),
            child: const Text('Hesap olmadan yerel devam et'),
          ),
        ],
      ),
    );
  }
}
