import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../../core/theme/app_theme.dart';
import '../../../providers/auth_providers.dart';
import '../../widgets/common/app_button.dart';
import '../../widgets/common/info_card.dart';
import '../../widgets/common/tabs.dart';

/// Login & daftar warga dalam satu layar (tab).
/// Akun petugas & admin dibuat oleh dinas - tidak ada self-registration.
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  int _tab = 0;
  bool _obscure = true;
  bool _loading = false;
  String? _error;

  final _loginFormKey = GlobalKey<FormState>();
  final _registerFormKey = GlobalKey<FormState>();

  final _identifierController = TextEditingController();
  final _passwordController = TextEditingController();
  final _nameController = TextEditingController();
  final _regPhoneController = TextEditingController();
  final _regPasswordController = TextEditingController();

  @override
  void dispose() {
    _identifierController.dispose();
    _passwordController.dispose();
    _nameController.dispose();
    _regPhoneController.dispose();
    _regPasswordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final formKey = _tab == 0 ? _loginFormKey : _registerFormKey;
    if (!formKey.currentState!.validate()) return;

    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final auth = ref.read(authControllerProvider.notifier);
      if (_tab == 0) {
        await auth.signIn(
          identifier: _identifierController.text,
          password: _passwordController.text,
        );
      } else {
        await auth.register(
          name: _nameController.text,
          phone: _regPhoneController.text,
          password: _regPasswordController.text,
        );
      }
      // Router redirect otomatis sesuai role.
    } catch (e) {
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _fillDemo(String email) {
    setState(() {
      _tab = 0;
      _identifierController.text = email;
      _passwordController.text = 'demo123';
      _error = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.campaign_outlined,
                      size: 16,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Text(
                    'LaporinAja',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primaryDark,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 28),
              Text(
                _tab == 0 ? 'Masuk ke akunmu' : 'Daftar akun warga',
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Laporkan fasilitas umum dan pantau progresnya dari satu aplikasi.',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 13.5,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 22),
              SegmentedTabs(
                labels: const ['Masuk', 'Daftar'],
                selected: _tab,
                onChanged: (value) => setState(() {
                  _tab = value;
                  _error = null;
                }),
              ),
              const SizedBox(height: 18),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                child: _tab == 0 ? _buildLoginForm() : _buildRegisterForm(),
              ),
              if (AppConfig.isDemoMode) ...[
                const SizedBox(height: 16),
                _DemoAccountsCard(onSelect: _fillDemo),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _panel({required Key key, required List<Widget> children}) {
    return Container(
      key: key,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.softBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < children.length; i++) ...[
            children[i],
            if (i != children.length - 1) const SizedBox(height: 12),
          ],
        ],
      ),
    );
  }

  Widget _buildLoginForm() {
    return Form(
      key: _loginFormKey,
      child: _panel(
        key: const ValueKey('login'),
        children: [
          TextFormField(
            controller: _identifierController,
            keyboardType: TextInputType.emailAddress,
            style: const TextStyle(fontSize: 13),
            decoration: const InputDecoration(
              labelText: 'No. HP atau email',
              hintText: '08123456789',
              prefixIcon: Icon(Icons.person_outline, size: 20),
            ),
            validator: (v) =>
                (v == null || v.trim().isEmpty) ? 'Wajib diisi' : null,
          ),
          _passwordField(_passwordController, 'Password'),
          if (_error != null)
            InlineError(
              icon: Icons.error_outline,
              title: 'Gagal masuk',
              description: _error!,
              compact: true,
            ),
          PrimaryButton(label: 'Masuk', loading: _loading, onPressed: _submit),
          const _PrivacyNote(),
        ],
      ),
    );
  }

  Widget _buildRegisterForm() {
    return Form(
      key: _registerFormKey,
      child: _panel(
        key: const ValueKey('register'),
        children: [
          TextFormField(
            controller: _nameController,
            textCapitalization: TextCapitalization.words,
            style: const TextStyle(fontSize: 13),
            decoration: const InputDecoration(
              labelText: 'Nama lengkap',
              hintText: 'Andi Saputra',
              prefixIcon: Icon(Icons.person_outline, size: 20),
            ),
            validator: (v) => (v == null || v.trim().length < 3)
                ? 'Nama minimal 3 karakter'
                : null,
          ),
          TextFormField(
            controller: _regPhoneController,
            keyboardType: TextInputType.phone,
            style: const TextStyle(fontSize: 13),
            decoration: const InputDecoration(
              labelText: 'No. HP',
              hintText: '08123456789',
              prefixIcon: Icon(Icons.phone_outlined, size: 20),
            ),
            validator: (v) {
              final digits = (v ?? '').replaceAll(RegExp(r'[^0-9]'), '');
              return digits.length < 9 ? 'Nomor HP tidak valid' : null;
            },
          ),
          _passwordField(_regPasswordController, 'Password (min. 6 karakter)'),
          if (_error != null)
            InlineError(
              icon: Icons.error_outline,
              title: 'Gagal daftar',
              description: _error!,
              compact: true,
            ),
          PrimaryButton(
            label: 'Daftar dan masuk',
            loading: _loading,
            onPressed: _submit,
          ),
          const _PrivacyNote(),
        ],
      ),
    );
  }

  Widget _passwordField(TextEditingController controller, String label) {
    return TextFormField(
      controller: controller,
      obscureText: _obscure,
      style: const TextStyle(fontSize: 13),
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: const Icon(Icons.lock_outline, size: 20),
        suffixIcon: IconButton(
          onPressed: () => setState(() => _obscure = !_obscure),
          icon: Icon(
            _obscure
                ? Icons.visibility_outlined
                : Icons.visibility_off_outlined,
            size: 20,
          ),
        ),
      ),
      validator: (v) =>
          (v == null || v.length < 6) ? 'Password minimal 6 karakter' : null,
    );
  }
}

class _DemoAccountsCard extends StatelessWidget {
  const _DemoAccountsCard({required this.onSelect});

  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    const accounts = [
      ('Warga', 'warga@demo.id', Icons.person_outline),
      ('Petugas', 'petugas@demo.id', Icons.engineering_outlined),
      ('Admin dinas', 'admin@demo.id', Icons.admin_panel_settings_outlined),
    ];

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.purpleLight,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.science_outlined, color: AppColors.purple, size: 18),
              SizedBox(width: 7),
              Text(
                'Mode demo aktif',
                style: TextStyle(
                  color: AppColors.purple,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          const Text(
            'Supabase belum dikonfigurasi. Ketuk salah satu akun untuk mengisi form (password: demo123).',
            style: TextStyle(
              color: AppColors.purple,
              fontSize: 11.5,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final account in accounts)
                ActionChip(
                  avatar: Icon(account.$3, size: 16, color: AppColors.purple),
                  label: Text(account.$1),
                  labelStyle: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.purple,
                  ),
                  backgroundColor: Colors.white,
                  side: BorderSide.none,
                  onPressed: () => onSelect(account.$2),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PrivacyNote extends StatelessWidget {
  const _PrivacyNote();

  @override
  Widget build(BuildContext context) {
    return const Text(
      'Dengan masuk kamu menyetujui Syarat Layanan dan Kebijakan Privasi LaporinAja.',
      textAlign: TextAlign.center,
      style: TextStyle(
        color: AppColors.textTertiary,
        fontSize: 10.5,
        height: 1.4,
      ),
    );
  }
}
