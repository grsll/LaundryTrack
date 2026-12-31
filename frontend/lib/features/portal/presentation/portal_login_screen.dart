import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_theme.dart';
import '../providers/portal_provider.dart';

class PortalLoginScreen extends ConsumerStatefulWidget {
  const PortalLoginScreen({super.key});

  @override
  ConsumerState<PortalLoginScreen> createState() => _PortalLoginScreenState();
}

class _PortalLoginScreenState extends ConsumerState<PortalLoginScreen> {
  bool _isRegister = false;
  final _formKey = GlobalKey<FormState>();

  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  bool _obscurePassword = true;

  @override
  void dispose() {
    _phoneController.dispose();
    _passwordController.dispose();
    _nameController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final notifier = ref.read(portalAuthProvider.notifier);
    bool success;

    if (_isRegister) {
      success = await notifier.register(
        fullName: _nameController.text,
        phone: _phoneController.text,
        email: _emailController.text.isNotEmpty ? _emailController.text : null,
        password: _passwordController.text,
      );
    } else {
      success = await notifier.login(
        _phoneController.text,
        _passwordController.text,
      );
    }

    if (success && mounted) {
      context.go('/portal');
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(portalAuthProvider);

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: const Text('Portal Pelanggan Laundry'),
        backgroundColor: Colors.white,
        elevation: 1,
        actions: [
          TextButton.icon(
            onPressed: () => context.go('/login'),
            icon: const Icon(Icons.storefront_outlined, size: 18),
            label: const Text('Login Staf/Pemilik'),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20.0),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Card(
              elevation: 2,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              child: Padding(
                padding: const EdgeInsets.all(28.0),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Header Brand
                      const Icon(Icons.local_laundry_service_outlined, size: 48, color: AppTheme.primaryBlue),
                      const SizedBox(height: 12),
                      Text(
                        _isRegister ? 'Pendaftaran Pelanggan' : 'Masuk ke Portal Pelanggan',
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppTheme.textPrimary),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _isRegister
                            ? 'Daftarkan nomor WhatsApp untuk memantau semua cucian Anda'
                            : 'Pantau cucian aktif & riwayat nota laundry Anda secara mudah',
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary),
                      ),
                      const SizedBox(height: 20),

                      // Error message banner
                      if (state.errorMessage != null) ...[
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.red.shade50,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.red.shade200),
                          ),
                          child: Text(
                            state.errorMessage!,
                            style: const TextStyle(color: AppTheme.errorRed, fontSize: 13),
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],

                      // Toggle Login / Register
                      SegmentedButton<bool>(
                        segments: const [
                          ButtonSegment(value: false, label: Text('Masuk')),
                          ButtonSegment(value: true, label: Text('Daftar Baru')),
                        ],
                        selected: {_isRegister},
                        onSelectionChanged: (set) {
                          setState(() {
                            _isRegister = set.first;
                          });
                        },
                      ),
                      const SizedBox(height: 20),

                      if (_isRegister) ...[
                        TextFormField(
                          controller: _nameController,
                          decoration: const InputDecoration(
                            labelText: 'Nama Lengkap',
                            prefixIcon: Icon(Icons.person_outline),
                            border: OutlineInputBorder(),
                          ),
                          validator: (v) => (v == null || v.trim().length < 2) ? 'Nama minimal 2 karakter' : null,
                        ),
                        const SizedBox(height: 14),
                      ],

                      TextFormField(
                        controller: _phoneController,
                        decoration: const InputDecoration(
                          labelText: 'Nomor WhatsApp / Telepon',
                          hintText: '081234567890',
                          prefixIcon: Icon(Icons.phone_outlined),
                          border: OutlineInputBorder(),
                        ),
                        keyboardType: TextInputType.phone,
                        validator: (v) => (v == null || v.trim().length < 8) ? 'Nomor telepon tidak valid' : null,
                      ),
                      const SizedBox(height: 14),

                      if (_isRegister) ...[
                        TextFormField(
                          controller: _emailController,
                          decoration: const InputDecoration(
                            labelText: 'Email (Opsional)',
                            prefixIcon: Icon(Icons.email_outlined),
                            border: OutlineInputBorder(),
                          ),
                          keyboardType: TextInputType.emailAddress,
                        ),
                        const SizedBox(height: 14),
                      ],

                      TextFormField(
                        controller: _passwordController,
                        obscureText: _obscurePassword,
                        decoration: InputDecoration(
                          labelText: 'Kata Sandi',
                          prefixIcon: const Icon(Icons.lock_outline),
                          suffixIcon: IconButton(
                            icon: Icon(_obscurePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                            onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                          ),
                          border: const OutlineInputBorder(),
                        ),
                        validator: (v) => (v == null || v.length < 8) ? 'Kata sandi minimal 8 karakter' : null,
                      ),
                      const SizedBox(height: 24),

                      ElevatedButton(
                        onPressed: state.isLoading ? null : _submit,
                        style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
                        child: state.isLoading
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                              )
                            : Text(_isRegister ? 'Buat Akun Pelanggan' : 'Masuk ke Portal'),
                      ),
                      const SizedBox(height: 20),

                      // Public Tracking Shortcut
                      Center(
                        child: TextButton.icon(
                          onPressed: () {
                            showDialog(
                              context: context,
                              builder: (ctx) {
                                final tokenCtrl = TextEditingController();
                                return AlertDialog(
                                  title: const Text('Lacak Pesanan Cepat'),
                                  content: TextField(
                                    controller: tokenCtrl,
                                    decoration: const InputDecoration(
                                      labelText: 'Masukkan Kode Token Tracking',
                                      hintText: 'TRK-xxxx...',
                                      border: OutlineInputBorder(),
                                    ),
                                  ),
                                  actions: [
                                    TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
                                    ElevatedButton(
                                      onPressed: () {
                                        final t = tokenCtrl.text.trim();
                                        if (t.isNotEmpty) {
                                          Navigator.pop(ctx);
                                          context.push('/track/$t');
                                        }
                                      },
                                      child: const Text('Lacak'),
                                    ),
                                  ],
                                );
                              },
                            );
                          },
                          icon: const Icon(Icons.qr_code_scanner, size: 16),
                          label: const Text('Lacak tanpa login pakai token QR', style: TextStyle(fontSize: 12)),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
