import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:room_rental_app/providers/user_provider.dart';
import '../../providers/auth_provider.dart' as MyAuth;
import 'register_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _rememberMe = false;
  bool _showPassword = false;

  final Color _accent = const Color(0xFFFF7043);
  final Color _accentDark = const Color(0xFFDD4B2B);

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isDesktop = size.width > 800; 

    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [_accent.withAlpha(20), _accentDark],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SafeArea(
          child: isDesktop
              ? Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 420, maxHeight: 550),
                    child: _buildLoginCard(),
                  ),
                )
              : SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
                  child: Column(
                    children: [
                      const SizedBox(height: 10),
                      _buildLogoHeader(),
                      const SizedBox(height: 28),
                      _buildLoginCard(),
                    ],
                  ),
                ),
        ),
      ),
    );
  }

  Widget _buildLogoHeader() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 84,
          height: 84,
          decoration: BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withAlpha(36),
                blurRadius: 12,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Center(
            child: Icon(Icons.home_filled, color: _accent, size: 42),
          ),
        ),
        const SizedBox(width: 16),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Rentify', style: GoogleFonts.montserrat(fontSize: 32, fontWeight: FontWeight.w700, color: Colors.white)),
            const SizedBox(height: 4),
            Text('Tổ ấm của bạn', style: GoogleFonts.montserrat(fontSize: 18, color: Colors.white70)),
          ],
        ),
      ],
    );
  }

  Widget _buildLoginCard() {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      elevation: 8,
      color: Colors.white,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              const SizedBox(height: 8),
              Text(
                'Đăng nhập',
                style: GoogleFonts.montserrat(fontSize: 22, fontWeight: FontWeight.w700, color: Colors.black87),
              ),
              const SizedBox(height: 10),
              Text(
                'Đăng nhập để tiếp tục sử dụng Rentify',
                style: GoogleFonts.montserrat(fontSize: 14, color: Colors.black54),
              ),
              const SizedBox(height: 20),

              TextFormField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: InputDecoration(
                  labelText: "Email",
                  hintText: "Nhập email của bạn",
                  filled: true,
                  fillColor: Colors.grey.shade100,
                  prefixIcon: const Icon(Icons.email_outlined, color: Colors.grey),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                  contentPadding: const EdgeInsets.symmetric(vertical: 18, horizontal: 12),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) return "Vui lòng nhập email";
                  if (!RegExp(r'^[^@]+@[^@]+\.[^@]+').hasMatch(value)) return "Email không hợp lệ";
                  return null;
                },
              ),

              const SizedBox(height: 14),

              TextFormField(
                controller: _passwordController,
                obscureText: !_showPassword,
                decoration: InputDecoration(
                  labelText: "Mật khẩu",
                  hintText: "Nhập mật khẩu",
                  filled: true,
                  fillColor: Colors.grey.shade100,
                  prefixIcon: const Icon(Icons.lock_outline, color: Colors.grey),
                  suffixIcon: IconButton(
                    icon: Icon(_showPassword ? Icons.visibility : Icons.visibility_off, color: Colors.grey),
                    onPressed: () => setState(() => _showPassword = !_showPassword),
                  ),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                  contentPadding: const EdgeInsets.symmetric(vertical: 18, horizontal: 12),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) return "Vui lòng nhập mật khẩu";
                  if (value.length < 6) return "Mật khẩu phải có ít nhất 6 ký tự";
                  return null;
                },
              ),

              const SizedBox(height: 12),

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      GestureDetector(
                        onTap: () => setState(() => _rememberMe = !_rememberMe),
                        child: Container(
                          width: 20,
                          height: 20,
                          decoration: BoxDecoration(
                            color: _rememberMe ? _accent : Colors.transparent,
                            border: Border.all(color: _rememberMe ? _accentDark : Colors.grey.shade400),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: _rememberMe ? const Icon(Icons.check, size: 16, color: Colors.white) : null,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text('Ghi nhớ đăng nhập', style: GoogleFonts.montserrat(fontSize: 14, color: Colors.black87)),
                    ],
                  ),
                  TextButton(
                    onPressed: () {},
                    child: Text('Quên mật khẩu?', style: GoogleFonts.montserrat(fontSize: 14, color: _accentDark)),
                  ),
                ],
              ),

              const SizedBox(height: 18),

              Consumer<MyAuth.AuthProvider>(
                builder: (context, authProvider, child) {
                  return SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: authProvider.isLoading
                          ? null
                          : () async {
                              if (_formKey.currentState!.validate()) {
                                final result = await authProvider.login(
                                  _emailController.text.trim(),
                                  _passwordController.text.trim(),
                                );

                                if (result != null && result["success"] == true && context.mounted) {
                                  final userDoc = await FirebaseFirestore.instance
                                      .collection('users')
                                      .doc(result["uid"])
                                      .get();

                                  if (!userDoc.exists) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(content: Text('Tài khoản không tồn tại')),
                                    );
                                    return;
                                  }

                                  final userData = userDoc.data()!;
                                  final String status = userData['status'] ?? 'active';

                                  if (status == 'blocked' || status == 'inactive') {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          status == 'blocked'
                                              ? 'Tài khoản của bạn đã bị khóa. Liên hệ hỗ trợ.'
                                              : 'Tài khoản chưa được kích hoạt.',
                                        ),
                                        backgroundColor: Colors.red,
                                      ),
                                    );
                                    await FirebaseAuth.instance.signOut();
                                    return;
                                  }

                                  await Provider.of<UserProvider>(context, listen: false).loadUserByUid(result["uid"]);

                                  String role = result["role"] ?? userData['role'] ?? 'user';

                                  if (role == 'user') {
                                    Navigator.pushReplacementNamed(context, '/main');
                                  } else if (role == 'landlord') {
                                    Navigator.pushReplacementNamed(context, '/landlord_main');
                                  } else if (role == 'admin') {
                                    Navigator.pushReplacementNamed(context, '/admin_dashboard');
                                  } else {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(content: Text('Vai trò không xác định')),
                                    );
                                  }
                                } else if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(authProvider.errorMessage ?? 'Đăng nhập thất bại'),
                                      backgroundColor: Colors.red,
                                    ),
                                  );
                                }
                              }
                            },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _accent,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        elevation: 6,
                      ),
                      child: authProvider.isLoading
                          ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                          : Text('Đăng nhập', style: GoogleFonts.montserrat(fontSize: 16, fontWeight: FontWeight.w700)),
                    ),
                  );
                },
              ),

              const SizedBox(height: 18),

              Row(
                children: [
                  Expanded(child: Divider(color: Colors.grey.shade300)),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Text('Hoặc', style: GoogleFonts.montserrat(fontSize: 12, color: Colors.black45)),
                  ),
                  Expanded(child: Divider(color: Colors.grey.shade300)),
                ],
              ),

              const SizedBox(height: 14),

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _socialButton(Icons.phone_android, 'OTP', _accent),
                  _socialButton(Icons.facebook, 'Facebook', Colors.blue.shade800),
                  _socialButton(Icons.g_mobiledata, 'Google', Colors.red.shade700),
                ],
              ),

              const SizedBox(height: 22),

              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('Chưa có tài khoản?', style: GoogleFonts.montserrat(fontSize: 14, color: Colors.black54)),
                  TextButton(
                    onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RegisterScreen())),
                    child: Text('Đăng ký ngay', style: GoogleFonts.montserrat(fontSize: 14, fontWeight: FontWeight.w700, color: _accentDark)),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _socialButton(IconData icon, String label, Color bg) {
    return Column(
      children: [
        Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
            boxShadow: [BoxShadow(color: Colors.black.withAlpha(20), blurRadius: 8, offset: const Offset(0, 4))],
          ),
          child: Center(child: Icon(icon, color: bg, size: 26)),
        ),
        const SizedBox(height: 6),
        Text(label, style: GoogleFonts.montserrat(fontSize: 12, color: Colors.white70)),
      ],
    );
  }
}