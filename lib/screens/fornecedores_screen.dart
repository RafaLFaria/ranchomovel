import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import 'package:shimmer/shimmer.dart';
import 'package:mask_text_input_formatter/mask_text_input_formatter.dart';
import 'app_styles.dart';
import 'fornecedor_form_screen.dart';

class FornecedoresScreen extends StatefulWidget {
  const FornecedoresScreen({super.key});

  @override
  State<FornecedoresScreen> createState() => _FornecedoresScreenState();
}

class _FornecedoresScreenState extends State<FornecedoresScreen> {
  final String _apiBaseUrl = 'http://127.0.0.1:8000/api';

  final Dio _dio = Dio();
  List<dynamic> _fornecedores = [];
  bool _isLoading = true;

  final _cnpjMaskFormatter = MaskTextInputFormatter(
      mask: '##.###.###/####-##', filter: {"#": RegExp(r'[0-9]')});

  @override
  void initState() {
    super.initState();
    _fetchFornecedores();
  }

  Future<void> _fetchFornecedores() async {
    if (!mounted) return;
    setState(() => _isLoading = true);

    final String apiUrl = '$_apiBaseUrl/fornecedores';

    try {
      final response = await _dio.get(apiUrl);
      if (mounted && response.statusCode == 200 && response.data['success']) {
        setState(() {
          _fornecedores = response.data['data'];
        });
      }
    } on DioException catch (e) {
      print('Erro de conexão ao buscar fornecedores: ${e.message}');
      _handleError('Erro de conexão. Verifique o IP e se a API está rodando.');
    } catch (e) {
      print('Erro desconhecido ao buscar fornecedores: ${e.toString()}');
      _handleError('Ocorreu um erro inesperado.');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _deleteFornecedor(int id) async {
    final String deleteUrl = '$_apiBaseUrl/fornecedores/$id';
    
    try {
      await _dio.delete(deleteUrl);
      if (mounted) {
        _showSuccessSnackBar('Fornecedor deletado com sucesso!');
        _fetchFornecedores();
      }
    } catch (e) {
      _handleError('Não foi possível deletar o fornecedor.');
    }
  }

  void _navigateToForm({Map<String, dynamic>? fornecedor}) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
          builder: (context) => FornecedorFormScreen(fornecedor: fornecedor)),
    );
    if (result == true) {
      _fetchFornecedores();
    }
  }

  void _showDeleteConfirmation(int id) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Confirmar Exclusão'),
        content: const Text('Tem certeza que deseja excluir este fornecedor?'),
        actions: [
          TextButton(
              child: const Text('Cancelar'),
              onPressed: () => Navigator.of(ctx).pop()),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: Colors.redAccent),
            child: const Text('Excluir'),
            onPressed: () {
              Navigator.of(ctx).pop();
              _deleteFornecedor(id);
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
      body: RefreshIndicator(
        onRefresh: _fetchFornecedores,
        color: AppStyles.primaryColor,
        child: _buildBody(),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _navigateToForm(),
        backgroundColor: AppStyles.primaryColor,
        // AJUSTE: Adicionado heroTag para evitar conflito de animação.
        heroTag: 'fab-fornecedores', 
        child: const Icon(Icons.add),
      ),
    );
  }

  // MÉTODOS AUXILIARES DE UI E WIDGETS DE BUILD...
  void _showSuccessSnackBar(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message), backgroundColor: Colors.green));
  }

  void _handleError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message), backgroundColor: Colors.redAccent));
  }

  Widget _buildBody() {
    if (_isLoading) return _buildShimmerEffect();
    if (_fornecedores.isEmpty) return _buildEmptyState();
    return _buildFornecedorList();
  }

  Widget _buildFornecedorList() {
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 80),
      itemCount: _fornecedores.length,
      itemBuilder: (context, index) {
        return _buildFornecedorCard(_fornecedores[index]);
      },
    );
  }

  Widget _buildFornecedorCard(Map<String, dynamic> fornecedor) {
    final cnpjFormatado =
        _cnpjMaskFormatter.maskText(fornecedor['cnpj'] ?? '');

    return Card(
      elevation: 2,
      shadowColor: Colors.black.withOpacity(0.1),
      margin: const EdgeInsets.only(bottom: 16.0),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.0)),
      child: ListTile(
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16.0, vertical: 10.0),
        leading: const CircleAvatar(
            backgroundColor: AppStyles.primaryColor,
            foregroundColor: Colors.white,
            child: Icon(Icons.business_center_outlined)),
        title: Text(fornecedor['nome'] ?? 'Nome não informado',
            style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(cnpjFormatado),
        trailing: PopupMenuButton<String>(
          onSelected: (value) {
            if (value == 'edit') {
              _navigateToForm(fornecedor: fornecedor);
            } else if (value == 'delete') {
              _showDeleteConfirmation(fornecedor['id']);
            }
          },
          itemBuilder: (ctx) => [
            const PopupMenuItem(
                value: 'edit',
                child: ListTile(
                    leading: Icon(Icons.edit_outlined),
                    title: Text('Editar'))),
            const PopupMenuItem(
                value: 'delete',
                child: ListTile(
                    leading:
                        Icon(Icons.delete_outline, color: Colors.redAccent),
                    title: Text('Excluir',
                        style: TextStyle(color: Colors.redAccent)))),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.people_outline, size: 80, color: Colors.grey.shade400),
          const SizedBox(height: 16),
          const Text('Nenhum fornecedor encontrado',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Widget _buildShimmerEffect() => Shimmer.fromColors(
        baseColor: Colors.grey.shade300,
        highlightColor: Colors.grey.shade100,
        child: ListView.builder(
          padding: const EdgeInsets.all(16.0),
          itemCount: 8,
          itemBuilder: (_, __) => Padding(
            padding: const EdgeInsets.only(bottom: 16.0),
            child: Row(
              children: [
                const CircleAvatar(radius: 28),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                          width: double.infinity,
                          height: 16.0,
                          color: Colors.white),
                      const SizedBox(height: 8.0),
                      Container(width: 150, height: 14.0, color: Colors.white),
                    ],
                  ),
                )
              ],
            ),
          ),
        ),
      );
}