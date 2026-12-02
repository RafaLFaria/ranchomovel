import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import 'app_styles.dart';
import 'edit_profile_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final Dio _dio = Dio();
  Map<String, dynamic>? _userData;
  bool _isLoading = true;

  final String _apiUrl = 'http://127.0.0.1:8000/api';

  @override
  void initState() {
    super.initState();
    _fetchProfile();
  }

  Future<void> _fetchProfile() async {
    if (!mounted) return;
    setState(() => _isLoading = true);

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      if (token == null) {
        _handleLogout();
        return;
      }

      final response = await _dio.get(
        '$_apiUrl/profile',
        options: Options(
          headers: {'Authorization': 'Bearer $token'},
        ),
      );

      if (mounted && response.statusCode == 200) {
        setState(() {
          _userData = response.data;
        });
      }
    } on DioException catch (e) {
      print("### ERRO AO CARREGAR PERFIL: ${e.response?.data ?? e.message}");
      if (e.response?.statusCode == 401) {
        _handleError('Sua sessão expirou. Faça login novamente.');
        _handleLogout();
      } else {
        _handleError('Não foi possível carregar o perfil. Verifique sua conexão e o IP da API.');
        setState(() {
          _userData = null;
        });
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // NOVO: Método para preparar e abrir o login na web
  Future<void> _openWebLogin() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      final response = await _dio.get(
        '$_apiUrl/prepare-web-login',
        options: Options(
          headers: {'Authorization': 'Bearer $token'},
        ),
      );

      if (mounted && response.statusCode == 200 && response.data['redirect_url'] != null) {
        final url = Uri.parse(response.data['redirect_url']);
        if (await canLaunchUrl(url)) {
          // Abre a URL no navegador externo
          await launchUrl(url, mode: LaunchMode.externalApplication);
        } else {
          throw Exception('Não foi possível abrir a URL: $url');
        }
      }
    } catch (e) {
      _handleError('Não foi possível gerar o link de acesso.');
      print('Erro ao preparar login web: $e');
    }
  }

  Future<void> _logout() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');
      if (token != null) {
        await _dio.post('$_apiUrl/logout', options: Options(headers: {'Authorization': 'Bearer $token'}));
      }
    } catch (e) {
      print("Erro ao deslogar da API, mas o app fará o logout local: $e");
    } finally {
      _handleLogout();
    }
  }

  void _handleLogout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('token');
    if (mounted) {
      Navigator.of(context).pushNamedAndRemoveUntil('/login', (Route<dynamic> route) => false);
    }
  }

  void _showLogoutConfirmation() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Confirmar Saída'),
        content: const Text('Tem certeza que deseja sair do aplicativo?'),
        actions: [
          TextButton(child: const Text('Cancelar'), onPressed: () => Navigator.of(ctx).pop()),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: Colors.redAccent),
            child: const Text('Sair'),
            onPressed: () {
              Navigator.of(ctx).pop();
              _logout();
            },
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppStyles.screenBackground,
      body: _buildBodyContent(),
    );
  }

  Widget _buildBodyContent() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator(color: AppStyles.primaryColor));
    }

    if (_userData == null) {
      return _buildErrorState();
    }

    return RefreshIndicator(
      onRefresh: _fetchProfile,
      color: AppStyles.primaryColor,
      child: ListView(
        padding: const EdgeInsets.all(16.0),
        children: [
          _buildProfileHeader(),
          const SizedBox(height: 24),
          _buildProfileActions(),
        ],
      ),
    );
  }

  Widget _buildProfileHeader() {
    return Column(
      children: [
        CircleAvatar(
          radius: 50,
          backgroundImage: NetworkImage(_userData?["profile_photo_url"]),
        ),
        const SizedBox(height: 16),
        Text(
          _userData?['name'] ?? 'Nome não encontrado',
          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: AppStyles.textPrimary),
        ),
        const SizedBox(height: 4),
        Text(
          _userData?['email'] ?? 'E-mail não encontrado',
          style: const TextStyle(fontSize: 16, color: AppStyles.textSecondary),
        ),
      ],
    );
  }

  Widget _buildProfileActions() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          elevation: 2,
          shadowColor: Colors.black.withOpacity(0.1),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: ListTile(
            leading: const Icon(Icons.edit_outlined, color: AppStyles.primaryColor),
            title: const Text('Editar Perfil'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () async {
              if (_userData == null) return;
              final result = await Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => EditProfileScreen(user: _userData!)),
              );
              if (result == true) {
                _fetchProfile();
              }
            },
          ),
        ),
        const SizedBox(height: 12),
        Card(
          elevation: 2,
          shadowColor: Colors.black.withOpacity(0.1),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: ListTile(
            leading: const Icon(Icons.language_outlined, color: AppStyles.primaryColor),
            title: const Text('Acessar Versão Web'),
            trailing: const Icon(Icons.chevron_right),
            onTap: _openWebLogin,
          ),
        ),
        const SizedBox(height: 40),
        // Botão de Sair
        ElevatedButton.icon(
          onPressed: _showLogoutConfirmation,
          icon: const Icon(Icons.logout),
          label: const Text('Sair do Aplicativo'),
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.white,
            foregroundColor: Colors.redAccent,
            elevation: 2,
            shadowColor: Colors.black.withOpacity(0.1),
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(color: Colors.grey.shade300)),
          ),
        ),
      ],
    );
  }
  
  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.wifi_off_rounded, size: 60, color: Colors.grey.shade400),
            const SizedBox(height: 16),
            const Text(
              'Falha na Conexão',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            const Text(
              'Não foi possível carregar seus dados. Verifique a conexão e o endereço da API.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppStyles.textSecondary),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              icon: const Icon(Icons.refresh),
              onPressed: _fetchProfile,
              label: const Text('Tentar Novamente'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppStyles.primaryColor,
              ),
            )
          ],
        ),
      ),
    );
  }

  void _handleError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message), backgroundColor: Colors.redAccent));
  }
}