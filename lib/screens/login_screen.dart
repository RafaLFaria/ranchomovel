import 'dart:convert';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../services/shared_prefs.dart';

class AuthStyles {
  static const Color primaryColor = Color(0xFF2E7D32);
  static const Color textPrimary = Color(0xFF1A202C);
  static const Color textSecondary = Color(0xFF4A5568);
  static const Color screenBackground = Colors.white;
  static const Color borderColor = Color(0xFFD1D5DB);
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  _LoginScreenState createState() => _LoginScreenState();
}

//controllers

class _LoginScreenState extends State<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;
  bool _isPasswordVisible = false;

  @override
  void initState() {
    super.initState();
    _checkIfLoggedIn();
  }

//verifica shared preference 

  Future<void> _checkIfLoggedIn() async {
    String? token = await SharedPrefsService.getToken();
    if (token != null) {
      if (mounted) {
        //se tiver logado vai pra home
        Navigator.pushReplacementNamed(context, '/home');
      }
    }
  }

//login
  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);
    const String apiUrl = "http://127.0.0.1:8000/api/login";
    try {
      final response = await http.post(
        Uri.parse(apiUrl),
        headers: {
          "Content-Type": "application/json",
          "Accept": "application/json"
        },
        body: jsonEncode({
          'email': _emailController.text.trim(),
          'password': _passwordController.text
        }),
      );
      final data = jsonDecode(response.body);
      if (response.statusCode == 200) {
        await SharedPrefsService.saveToken(data['access_token']);
        if (mounted) Navigator.pushReplacementNamed(context, '/home');
      } else {
        _showError(data['message'] ?? 'Credenciais inválidas.');
      }
    } catch (e) {
      _showError('Não foi possível conectar ao servidor.');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.redAccent),
    );
  }

//TELA

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AuthStyles.screenBackground,
      body: SingleChildScrollView(
        child: Column(
          children: [
            ClipPath(
              clipper: AuthBackgroundClipper(),
              child: Container(
                height: 300,
                color: AuthStyles.primaryColor,
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Image.asset('assets/apple-icon.png', scale: 7),
                      const SizedBox(height: 16),
                      const Text('Bem-Vindo',
                          style: TextStyle(
                              fontSize: 32,
                              fontWeight: FontWeight.bold,
                              color: Colors.white)),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24.0),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 24),
                    TextFormField(
                      controller: _emailController,
                      decoration:
                          _inputDecoration('Email', Icons.email_outlined),
                      keyboardType: TextInputType.emailAddress,
                      validator: (value) => (value?.isEmpty ?? true)
                          ? 'Insira seu e-mail.'
                          : null,
                    ),
                    const SizedBox(height: 20),
                    TextFormField(
                      controller: _passwordController,
                      obscureText: !_isPasswordVisible,
                      decoration: _inputDecoration('Senha', Icons.lock_outline)
                          .copyWith(
                        suffixIcon: IconButton(
                          icon: Icon(
                            _isPasswordVisible
                                ? Icons.visibility_off
                                : Icons.visibility,
                            color: AuthStyles.textSecondary,
                          ),
                          onPressed: () {
                            setState(() {
                              _isPasswordVisible = !_isPasswordVisible;
                            });
                          },
                        ),
                      ),
                      validator: (value) =>
                          (value?.isEmpty ?? true) ? 'Insira sua senha.' : null,
                    ),
                    const SizedBox(height: 32),
                    ElevatedButton(
                      onPressed: _isLoading ? null : _login,
                      style: _buttonStyle(),
                      child: _isLoading
                          ? _loadingIndicator()
                          : const Text('Entrar'),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class AuthBackgroundClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    var path = Path();
    path.lineTo(0, size.height * 0.8);
    path.quadraticBezierTo(
        size.width / 2, size.height, size.width, size.height * 0.8);
    path.lineTo(size.width, 0);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(CustomClipper<Path> oldClipper) => false;
}

InputDecoration _inputDecoration(String label, IconData icon) {
  return InputDecoration(
    labelText: label,
    prefixIcon: Icon(icon, color: AuthStyles.textSecondary.withOpacity(0.7)),
    filled: true,
    fillColor: Colors.grey.shade200,
    border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
    enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: AuthStyles.primaryColor, width: 2),
    ),
  );
}

ButtonStyle _buttonStyle() {
  return ElevatedButton.styleFrom(
    backgroundColor: AuthStyles.primaryColor,
    foregroundColor: Colors.white,
    padding: const EdgeInsets.symmetric(vertical: 16),
    textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    elevation: 5,
    shadowColor: AuthStyles.primaryColor.withOpacity(0.4),
  );
}

Widget _loadingIndicator() {
  return const SizedBox(
    width: 24,
    height: 24,
    child: CircularProgressIndicator(color: Colors.white, strokeWidth: 3),
  );
}

Widget _buildFooterLink(
    BuildContext context, String text, String linkText, VoidCallback onTap) {
  return RichText(
    textAlign: TextAlign.center,
    text: TextSpan(
      text: text,
      style: const TextStyle(
          fontFamily: 'NotoSans',
          color: AuthStyles.textSecondary,
          fontSize: 14),
      children: [
        TextSpan(
          text: linkText,
          style: const TextStyle(
              color: AuthStyles.primaryColor, fontWeight: FontWeight.bold),
          recognizer: TapGestureRecognizer()..onTap = onTap,
        ),
      ],
    ),
  );
}
