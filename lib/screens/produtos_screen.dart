import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import 'package:shimmer/shimmer.dart';
import 'app_styles.dart';
import 'produto_form_screen.dart'; 

class ProdutosScreen extends StatefulWidget {
  const ProdutosScreen({super.key});

  @override
  State<ProdutosScreen> createState() => _ProdutosScreenState();
}

class _ProdutosScreenState extends State<ProdutosScreen> {
  final Dio _dio = Dio();
  List<dynamic> _produtos = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchProdutos();
  }

  Future<void> _fetchProdutos() async {
    if (!mounted) return;
    setState(() => _isLoading = true);

    const String apiUrl = 'http://127.0.0.1:8000/api/produtos';
    try {
      final response = await _dio.get(apiUrl);
      if (mounted && response.statusCode == 200 && response.data['success']) {
        setState(() {
          _produtos = response.data['data'];
        });
      }
    } catch (e) {
      _handleError('Não foi possível buscar os produtos.');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }


//função para deletar
  Future<void> _deleteProduto(int id) async {
    try {
      await _dio.delete('http://127.0.0.1:8000/api/produtos/$id');
      if (mounted) {
        _showSuccessSnackBar('Produto deletado com sucesso!');
        _fetchProdutos(); 
      }
    } on DioException catch (e) {
      final errorMessage = e.response?.data['message'] ?? 'Não foi possível deletar o produto.';
      _handleError(errorMessage);
    } catch (e) {
      _handleError('Ocorreu um erro inesperado.');
    }
  }

  void _navigateToForm({Map<String, dynamic>? produto}) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => ProdutoFormScreen(produto: produto)),
    );

    if (result == true) {
      _fetchProdutos();
    }
  }

  void _showDeleteConfirmation(int id) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Confirmar Exclusão'),
          content: const Text('Tem certeza que deseja excluir este produto? Esta ação não pode ser desfeita.'),
          actions: <Widget>[
            TextButton(child: const Text('Cancelar'), onPressed: () => Navigator.of(context).pop()),
            TextButton(
              style: TextButton.styleFrom(foregroundColor: Colors.redAccent),
              child: const Text('Excluir'),
              onPressed: () {
                Navigator.of(context).pop();
                _deleteProduto(id);
              },
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppStyles.screenBackground,
      body: RefreshIndicator(
        onRefresh: _fetchProdutos,
        color: AppStyles.primaryColor,
        child: _buildBody(),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _navigateToForm,
        backgroundColor: AppStyles.primaryColor,
        child: const Icon(Icons.add),
      ),
    );
  }

  // MÉTODOS AUXILIARES DE UI
  //mouted garante que o widget ainda está na tela antes de tentar mostrar algo.

  //sucesso
  void _showSuccessSnackBar(String message) {
    if (!mounted) return; 
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message), backgroundColor: Colors.green));
  }

  //erro
  void _handleError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message), backgroundColor: Colors.redAccent));
  }

  Widget _buildBody() {
    if (_isLoading) return _buildShimmerEffect();
    if (_produtos.isEmpty) return _buildEmptyState();
    return _buildProductList();
  }

  Widget _buildProductList() {
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 80), // Espaço para o FAB
      itemCount: _produtos.length,
      itemBuilder: (context, index) {
        return _buildProdutoCard(_produtos[index]);
      },
    );
  }

  Widget _buildProdutoCard(Map<String, dynamic> produto) {
    final estoque = produto['estoque'];
    final unidade = produto['unidade'];

    return Card(
      elevation: 2,
      shadowColor: Colors.black.withOpacity(0.1),
      margin: const EdgeInsets.only(bottom: 16.0),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.0)),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 10.0),
        leading: const CircleAvatar(
          backgroundColor: AppStyles.primaryColor,
          foregroundColor: Colors.white,
          child: Icon(Icons.inventory_2_outlined),
        ),
        title: Text(produto['nome'] ?? 'Produto sem nome', style: const TextStyle(fontWeight: FontWeight.bold, color: AppStyles.textPrimary)),
        subtitle: Text('Em estoque: ${estoque != null ? estoque['quantidade'] : '0'} ${unidade != null ? unidade['nome'] : ''}', style: const TextStyle(color: AppStyles.textSecondary)),
        trailing: PopupMenuButton<String>(
          onSelected: (value) {
            if (value == 'edit') {
              _navigateToForm(produto: produto);
            } else if (value == 'delete') {
              _showDeleteConfirmation(produto['id']);
            }
          },
          itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
            const PopupMenuItem<String>(value: 'edit', child: ListTile(leading: Icon(Icons.edit_outlined), title: Text('Editar'))),
            const PopupMenuItem<String>(value: 'delete', child: ListTile(leading: Icon(Icons.delete_outline, color: Colors.redAccent), title: Text('Excluir', style: TextStyle(color: Colors.redAccent)))),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() => const Center(child: Text('Nenhum produto cadastrado.'));
  
  Widget _buildShimmerEffect() {
    return Shimmer.fromColors(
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
                    Container(width: double.infinity, height: 16.0, color: Colors.white),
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
}