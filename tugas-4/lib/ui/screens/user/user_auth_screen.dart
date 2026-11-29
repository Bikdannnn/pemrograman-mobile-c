import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/advanced_dart/mixins.dart';
import '../../../core/theme/app_theme.dart';
import '../../components/components.dart';
import '../../view_models/foodview_ui_state.dart';
import '../owner/owner_auth_screen.dart';

/// Layar Autentikasi USER (`Masuk` & `Buat Akun`) sesuai 6 frame Auth pada `USER.svg`:
/// - Header oranye `#F0A04B` dengan ilustrasi chef memasak (`user_auth_header.png`)
/// - Validasi real-time & submit (Email, Kata Sandi min. 6 karakter, Nama, Nama Pengguna)
/// - Terintegrasi dengan `FirebaseHybridService` (Firebase Auth + Firestore / Hybrid Local Auth)
/// - Link bawah: `"Masuk sebagai Pemilik Usaha"` / `"Daftar sebagai Pemilik Usaha"`
class UserAuthScreen extends StatefulWidget {
  final bool initialIsRegister;

  const UserAuthScreen({
    super.key,
    this.initialIsRegister = false,
  });

  @override
  State<UserAuthScreen> createState() => _UserAuthScreenState();
}

class _UserAuthScreenState extends State<UserAuthScreen> with ValidationMixin {
  late bool _isRegister;
  bool _showValidationErrors = false;
  bool _isSubmitting = false;
  bool _rememberMe = false;
  String? _authError;

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _isRegister = widget.initialIsRegister;
    if (!_isRegister) {
      _loadRememberedEmail();
    }
  }

  Future<void> _loadRememberedEmail() async {
    final savedEmail = await context
        .read<FoodViewUiState>()
        .getRememberedEmail(role: 'user');
    if (!mounted || _isRegister) return;
    if (savedEmail != null && savedEmail.isNotEmpty) {
      setState(() {
        if (_emailController.text.trim().isEmpty) {
          _emailController.text = savedEmail;
        }
        _rememberMe = true;
      });
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _usernameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  bool get _isFormFilled {
    if (_isRegister) {
      return _nameController.text.trim().isNotEmpty &&
          _usernameController.text.trim().isNotEmpty &&
          _emailController.text.trim().isNotEmpty &&
          _passwordController.text.trim().isNotEmpty;
    }
    return _emailController.text.trim().isNotEmpty &&
        _passwordController.text.trim().isNotEmpty;
  }

  String? get _emailError {
    if (!_showValidationErrors) return null;
    if (_emailController.text.trim().isEmpty) return null;
    return validateEmail(_emailController.text);
  }

  String? get _passwordError {
    if (!_showValidationErrors) return null;
    if (_passwordController.text.trim().isEmpty) return null;
    return validatePassword(_passwordController.text);
  }

  bool _validateForm() {
    if (!_isFormFilled) return false;
    if (validateEmail(_emailController.text) != null) return false;
    if (validatePassword(_passwordController.text) != null) return false;
    if (_isRegister) {
      if (_nameController.text.trim().length < 2) return false;
      if (_usernameController.text.trim().length < 3) return false;
    }
    return true;
  }

  void _fillDemoUser() {
    setState(() {
      _showValidationErrors = false;
      _authError = null;
      if (_isRegister) {
        _nameController.text = 'Jason';
        _usernameController.text = 'JasonUvUWW';
        _emailController.text = 'jason.baru@gmail.com';
      } else {
        _emailController.text = 'jason271@gmail.com';
      }
      _passwordController.text = '12345678';
    });
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;
    FocusScope.of(context).unfocus();

    if (!_validateForm()) {
      setState(() {
        _showValidationErrors = true;
        _authError = null;
      });
      return;
    }

    setState(() {
      _isSubmitting = true;
      _authError = null;
    });

    final state = context.read<FoodViewUiState>();
    final result = _isRegister
        ? await state.registerUser(
            name: _nameController.text.trim(),
            username: _usernameController.text.trim(),
            email: _emailController.text.trim(),
            password: _passwordController.text.trim(),
          )
        : await state.loginUser(
            email: _emailController.text.trim(),
            password: _passwordController.text.trim(),
            rememberMe: _rememberMe,
          );

    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (!result.isSuccess) {
      setState(() {
        _authError = result.errorMessage ?? 'Autentikasi gagal. Coba lagi.';
      });
      return;
    }

    if (_isRegister) {
      await FoodViewDialogs.showStatusPopup(
        context,
        message: 'Akun anda\nberhasil dibuat!',
      );
      if (!mounted) return;
    }

    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            children: [
              // Header Oranye dengan Ilustrasi Chef (persis USER.svg)
              Container(
                width: double.infinity,
                decoration: const BoxDecoration(
                  color: AppColors.primaryOrange,
                  borderRadius: BorderRadius.vertical(
                    bottom: Radius.circular(14),
                  ),
                ),
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(8, 8, 12, 0),
                      child: Row(
                        children: [
                          IconButton(
                            onPressed: () => Navigator.of(context).pop(),
                            icon: const Icon(
                              Icons.arrow_back_rounded,
                              color: Colors.white,
                            ),
                          ),
                          Expanded(
                            child: Text(
                              _isRegister ? 'Buat Akun' : 'Masuk',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          TextButton(
                            onPressed: _isSubmitting ? null : _fillDemoUser,
                            child: const Text(
                              'Isi Demo',
                              style: TextStyle(
                                fontSize: 11,
                                color: Colors.white,
                                decoration: TextDecoration.underline,
                                decorationColor: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    ClipRRect(
                      borderRadius: const BorderRadius.vertical(
                        bottom: Radius.circular(14),
                      ),
                      child: Image.asset(
                        'assets/images/user_auth_header.png',
                        height: _isRegister ? 235 : 290,
                        width: double.infinity,
                        fit: BoxFit.contain,
                      ),
                    ),
                  ],
                ),
              ),

              // Form Input
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 22, 22, 24),
                child: Column(
                  children: [
                    if (_isRegister) ...[
                      FoodViewAuthInputField(
                        key: const ValueKey('user_name'),
                        controller: _nameController,
                        hintText: 'Nama',
                        icon: Icons.person_rounded,
                        showError: _showValidationErrors &&
                            _nameController.text.trim().isEmpty,
                        errorText: _showValidationErrors &&
                                _nameController.text.trim().isNotEmpty &&
                                _nameController.text.trim().length < 2
                            ? 'Nama minimal 2 karakter'
                            : null,
                        onChanged: (_) => setState(() => _authError = null),
                      ),
                      const SizedBox(height: 12),
                      FoodViewAuthInputField(
                        key: const ValueKey('user_username'),
                        controller: _usernameController,
                        hintText: 'Nama Pengguna',
                        icon: Icons.person_outline_rounded,
                        showError: _showValidationErrors &&
                            _usernameController.text.trim().isEmpty,
                        errorText: _showValidationErrors &&
                                _usernameController.text.trim().isNotEmpty &&
                                _usernameController.text.trim().length < 3
                            ? 'Nama pengguna minimal 3 karakter'
                            : null,
                        onChanged: (_) => setState(() => _authError = null),
                      ),
                      const SizedBox(height: 12),
                    ],
                    FoodViewAuthInputField(
                      key: const ValueKey('user_email'),
                      controller: _emailController,
                      hintText: 'Email',
                      icon: Icons.email_outlined,
                      keyboardType: TextInputType.emailAddress,
                      showError: _showValidationErrors &&
                          _emailController.text.trim().isEmpty,
                      errorText: _emailError,
                      onChanged: (_) => setState(() => _authError = null),
                    ),
                    const SizedBox(height: 12),
                    FoodViewAuthInputField(
                      key: const ValueKey('user_password'),
                      controller: _passwordController,
                      hintText: 'Kata Sandi',
                      icon: Icons.lock_rounded,
                      obscureText: true,
                      showError: _showValidationErrors &&
                          _passwordController.text.trim().isEmpty,
                      errorText: _passwordError,
                      onChanged: (_) => setState(() => _authError = null),
                    ),

                    if (!_isRegister) ...[
                      const SizedBox(height: 6),
                      FoodViewRememberMeCheckbox(
                        key: const ValueKey('user_remember_me'),
                        value: _rememberMe,
                        onChanged: _isSubmitting
                            ? null
                            : (val) => setState(() => _rememberMe = val),
                      ),
                    ],

                    if (_authError != null) ...[
                      const SizedBox(height: 12),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 9,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.errorRed.withAlpha(20),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: AppColors.errorRed.withAlpha(110),
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.error_outline_rounded,
                              size: 16,
                              color: AppColors.errorRed,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _authError!,
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  color: AppColors.errorRed,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],

                    const SizedBox(height: 20),

                    // Tombol Utama (Abu-abu saat kosong, Oranye saat terisi)
                    SizedBox(
                      width: double.infinity,
                      height: 42,
                      child: ElevatedButton(
                        onPressed: _isSubmitting ? null : _submit,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _isFormFilled
                              ? AppColors.primaryOrange
                              : AppColors.disabledButtonGray,
                          foregroundColor:
                              _isFormFilled ? Colors.white : AppColors.textDark,
                          disabledBackgroundColor:
                              AppColors.primaryOrange.withAlpha(150),
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: _isSubmitting
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.2,
                                  color: Colors.white,
                                ),
                              )
                            : Text(
                                _isRegister ? 'Buat Akun' : 'Masuk',
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                      ),
                    ),
                    const SizedBox(height: 10),

                    // Tombol Sekunder (berpindah antara Masuk & Buat Akun)
                    FoodViewSecondaryButton(
                      text: _isRegister ? 'Masuk' : 'Buat Akun',
                      onPressed: _isSubmitting
                          ? () {}
                          : () {
                              setState(() {
                                _isRegister = !_isRegister;
                                _showValidationErrors = false;
                                _authError = null;
                              });
                              if (!_isRegister &&
                                  _emailController.text.trim().isEmpty) {
                                _loadRememberedEmail();
                              }
                            },
                    ),

                    const SizedBox(height: 18),

                    // Link berpindah ke Role Pemilik Restoran
                    GestureDetector(
                      onTap: _isSubmitting
                          ? null
                          : () {
                              Navigator.of(context).pushReplacement(
                                MaterialPageRoute(
                                  builder: (_) => OwnerAuthScreen(
                                    initialIsRegister: _isRegister,
                                  ),
                                ),
                              );
                            },
                      child: Text(
                        _isRegister
                            ? 'Daftar sebagai Pemilik Usaha'
                            : 'Masuk sebagai Pemilik Usaha',
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: AppColors.primaryOrange,
                          decoration: TextDecoration.underline,
                          decorationColor: AppColors.primaryOrange,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Komponen TextField ber-border dengan ikon kiri, tombol intip kata sandi,
/// serta state error `*wajib diisi` & pesan validasi di bawah field.
/// Digunakan bersama oleh `UserAuthScreen`, `OwnerAuthScreen`, dan `Tambah/Edit Menu`.
class FoodViewAuthInputField extends StatefulWidget {
  final TextEditingController controller;
  final String hintText;
  final IconData icon;
  final bool obscureText;
  final bool showError;
  final String? errorText;
  final TextInputType? keyboardType;
  final ValueChanged<String>? onChanged;

  const FoodViewAuthInputField({
    super.key,
    required this.controller,
    required this.hintText,
    required this.icon,
    this.obscureText = false,
    this.showError = false,
    this.errorText,
    this.keyboardType,
    this.onChanged,
  });

  @override
  State<FoodViewAuthInputField> createState() => _FoodViewAuthInputFieldState();
}

class _FoodViewAuthInputFieldState extends State<FoodViewAuthInputField> {
  late bool _isObscured;

  @override
  void initState() {
    super.initState();
    _isObscured = widget.obscureText;
  }

  @override
  void didUpdateWidget(covariant FoodViewAuthInputField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.obscureText != widget.obscureText) {
      _isObscured = widget.obscureText;
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasError = widget.showError || widget.errorText != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          height: 44,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: hasError ? AppColors.errorRed : AppColors.borderGray,
              width: hasError ? 1.1 : 0.9,
            ),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            children: [
              Icon(
                widget.icon,
                size: 18,
                color: hasError ? AppColors.errorRed : AppColors.primaryGreen,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: widget.controller,
                  obscureText: widget.obscureText && _isObscured,
                  keyboardType: widget.keyboardType,
                  onChanged: widget.onChanged,
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppColors.textDark,
                  ),
                  decoration: InputDecoration(
                    hintText: widget.showError ? '*wajib diisi' : widget.hintText,
                    hintStyle: TextStyle(
                      fontSize: 11.5,
                      color: widget.showError
                          ? AppColors.errorRed
                          : AppColors.textGray,
                    ),
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    filled: false,
                    isDense: true,
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              ),
              if (widget.obscureText)
                GestureDetector(
                  onTap: () => setState(() => _isObscured = !_isObscured),
                  child: Padding(
                    padding: const EdgeInsets.only(left: 6),
                    child: Icon(
                      _isObscured
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      size: 18,
                      color: AppColors.textGray,
                    ),
                  ),
                ),
            ],
          ),
        ),
        if (widget.errorText != null)
          Padding(
            padding: const EdgeInsets.only(left: 6, top: 4),
            child: Text(
              widget.errorText!,
              style: const TextStyle(
                fontSize: 10.5,
                color: AppColors.errorRed,
              ),
            ),
          ),
      ],
    );
  }
}

/// Checkbox "Ingat saya" untuk menyimpan email login secara lokal (tanpa menyimpan kata sandi).
class FoodViewRememberMeCheckbox extends StatelessWidget {
  final bool value;
  final ValueChanged<bool>? onChanged;

  const FoodViewRememberMeCheckbox({
    super.key,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onChanged == null ? null : () => onChanged!(!value),
      borderRadius: BorderRadius.circular(6),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          children: [
            SizedBox(
              width: 22,
              height: 22,
              child: Checkbox(
                value: value,
                onChanged: onChanged == null
                    ? null
                    : (checked) => onChanged!(checked ?? false),
                activeColor: AppColors.primaryOrange,
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                visualDensity: VisualDensity.compact,
                side: const BorderSide(color: AppColors.borderGray, width: 1.2),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(width: 8),
            const Text(
              'Ingat saya (simpan email)',
              style: TextStyle(
                fontSize: 11.5,
                color: AppColors.textDark,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
