import 'package:flutter/material.dart';
import 'theme/app_colors.dart';
import 'theme/app_spacing.dart';
import 'theme/app_typography.dart';
import 'widgets/app_button.dart';
import 'services/auth_api.dart';
import 'main_navigation_screen.dart';

class LoginPage extends StatefulWidget {
  final bool initialIsLogin;
  const LoginPage({super.key, this.initialIsLogin = true});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  bool _isSignUp = false;
  bool _isLoading = false;
  String? _errorMessage;

  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _nameController = TextEditingController();
  bool _obscurePassword = true;

  @override
  void initState() {
    super.initState();
    _isSignUp = !widget.initialIsLogin;
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _handleSubmit() async {
    setState(() => _errorMessage = null);
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final email = _emailController.text.trim();
    final password = _passwordController.text;

    setState(() => _isLoading = true);

    try {
      if (_isSignUp) {
        final name = _nameController.text.trim();
        await AuthApi.register(name, email, password);
      } else {
        await AuthApi.login(email, password);
      }
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => MainNavigationScreen(userName: email.split('@')[0]),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        String msg = e.toString().replaceAll('Exception: ', '');
        setState(() => _errorMessage = msg);
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? AppColors.darkBg : AppColors.lightBg;
    final cardBg = isDark ? AppColors.darkSurface : AppColors.lightSurface;
    final textColor = isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;

    return Scaffold(
      backgroundColor: bg,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.xl24),
            child: Container(
              constraints: const BoxConstraints(maxWidth: 420),
              padding: const EdgeInsets.all(AppSpacing.xl24),
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: AppSpacing.borderRadiusXl,
                border: Border.all(
                  color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.04),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Form(
                key: _formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.1),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.language_rounded,
                          size: 32,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg16),
                    // Segmented Mobile Pill Switcher
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: isDark ? AppColors.darkBg : AppColors.lightBg,
                        borderRadius: AppSpacing.borderRadiusLg,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: InkWell(
                              onTap: () {
                                setState(() {
                                  _isSignUp = false;
                                  _errorMessage = null;
                                });
                              },
                              borderRadius: AppSpacing.borderRadiusMd,
                              child: Container(
                                padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm8),
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: !_isSignUp ? AppColors.primary : Colors.transparent,
                                  borderRadius: AppSpacing.borderRadiusMd,
                                ),
                                child: Text(
                                  'Đăng nhập',
                                  style: AppTypography.labelLarge(
                                    color: !_isSignUp ? Colors.white : (isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          Expanded(
                            child: InkWell(
                              onTap: () {
                                setState(() {
                                  _isSignUp = true;
                                  _errorMessage = null;
                                });
                              },
                              borderRadius: AppSpacing.borderRadiusMd,
                              child: Container(
                                padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm8),
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: _isSignUp ? AppColors.primary : Colors.transparent,
                                  borderRadius: AppSpacing.borderRadiusMd,
                                ),
                                child: Text(
                                  'Đăng ký',
                                  style: AppTypography.labelLarge(
                                    color: _isSignUp ? Colors.white : (isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl24),

                    if (_errorMessage != null) ...[
                      Container(
                        padding: const EdgeInsets.all(AppSpacing.md12),
                        decoration: BoxDecoration(
                          color: AppColors.error.withValues(alpha: 0.1),
                          borderRadius: AppSpacing.borderRadiusSm,
                          border: Border.all(color: AppColors.error.withValues(alpha: 0.3)),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.error_outline_rounded, color: AppColors.error, size: 20),
                            const SizedBox(width: AppSpacing.sm8),
                            Expanded(
                              child: Text(
                                _errorMessage!,
                                style: AppTypography.bodyMedium(color: AppColors.error),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg16),
                    ],

                    if (_isSignUp) ...[
                      TextFormField(
                        controller: _nameController,
                        style: AppTypography.bodyLarge(color: textColor),
                        textInputAction: TextInputAction.next,
                        validator: (val) {
                          if (_isSignUp && (val == null || val.trim().isEmpty)) {
                            return 'Vui lòng nhập họ và tên';
                          }
                          return null;
                        },
                        decoration: _buildInputDecoration(
                          label: 'Họ và tên',
                          icon: Icons.person_outline_rounded,
                          isDark: isDark,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg16),
                    ],

                    TextFormField(
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      style: AppTypography.bodyLarge(color: textColor),
                      textInputAction: TextInputAction.next,
                      validator: (val) {
                        if (val == null || val.trim().isEmpty) {
                          return 'Vui lòng nhập email';
                        }
                        if (!val.contains('@')) {
                          return 'Email không hợp lệ';
                        }
                        return null;
                      },
                      decoration: _buildInputDecoration(
                        label: 'Email',
                        icon: Icons.email_outlined,
                        isDark: isDark,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg16),

                    TextFormField(
                      controller: _passwordController,
                      obscureText: _obscurePassword,
                      style: AppTypography.bodyLarge(color: textColor),
                      textInputAction: TextInputAction.done,
                      onFieldSubmitted: (_) => _handleSubmit(),
                      validator: (val) {
                        if (val == null || val.isEmpty) {
                          return 'Vui lòng nhập mật khẩu';
                        }
                        if (_isSignUp && val.length < 6) {
                          return 'Mật khẩu phải có ít nhất 6 ký tự';
                        }
                        return null;
                      },
                      decoration: _buildInputDecoration(
                        label: 'Mật khẩu',
                        icon: Icons.lock_outline_rounded,
                        isDark: isDark,
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscurePassword
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                            color: isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted,
                            size: 20,
                          ),
                          onPressed: () {
                            setState(() => _obscurePassword = !_obscurePassword);
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl24),

                    AppButton(
                      text: _isSignUp ? 'ĐĂNG KÝ' : 'ĐĂNG NHẬP',
                      isLoading: _isLoading,
                      onPressed: _handleSubmit,
                      variant: AppButtonVariant.primary,
                    ),

                    const SizedBox(height: AppSpacing.xl24),

                    Row(
                      children: [
                        Expanded(child: Divider(color: isDark ? AppColors.darkBorder : AppColors.lightBorder)),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md12),
                          child: Text(
                            'HOẶC',
                            style: AppTypography.labelSmall(
                              color: isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted,
                            ),
                          ),
                        ),
                        Expanded(child: Divider(color: isDark ? AppColors.darkBorder : AppColors.lightBorder)),
                      ],
                    ),

                    const SizedBox(height: AppSpacing.xl24),

                    AppButton(
                      text: 'Tiếp tục với Google',
                      icon: Icons.g_mobiledata_rounded,
                      variant: AppButtonVariant.outlined,
                      onPressed: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Tính năng đăng nhập Google khả dụng trên trình duyệt web')),
                        );
                      },
                    ),

                    const SizedBox(height: AppSpacing.xl24),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          _isSignUp ? 'Đã có tài khoản? ' : 'Chưa có tài khoản? ',
                          style: AppTypography.bodyMedium(
                            color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                          ),
                        ),
                        GestureDetector(
                          onTap: () {
                            setState(() {
                              _isSignUp = !_isSignUp;
                              _errorMessage = null;
                            });
                          },
                          child: Text(
                            _isSignUp ? 'Đăng nhập' : 'Đăng ký ngay',
                            style: AppTypography.labelLarge(color: AppColors.primary),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  InputDecoration _buildInputDecoration({
    required String label,
    required IconData icon,
    required bool isDark,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      labelText: label,
      labelStyle: AppTypography.bodyMedium(
        color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
      ),
      prefixIcon: Icon(
        icon,
        color: isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted,
        size: 20,
      ),
      suffixIcon: suffixIcon,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg16,
        vertical: AppSpacing.md12,
      ),
      border: OutlineInputBorder(
        borderRadius: AppSpacing.borderRadiusLg,
        borderSide: BorderSide(color: isDark ? AppColors.darkBorder : AppColors.lightBorder),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: AppSpacing.borderRadiusLg,
        borderSide: BorderSide(color: isDark ? AppColors.darkBorder : AppColors.lightBorder),
      ),
      focusedBorder: const OutlineInputBorder(
        borderRadius: AppSpacing.borderRadiusLg,
        borderSide: BorderSide(color: AppColors.primary, width: 1.5),
      ),
      errorBorder: const OutlineInputBorder(
        borderRadius: AppSpacing.borderRadiusLg,
        borderSide: BorderSide(color: AppColors.error, width: 1.5),
      ),
    );
  }
}
