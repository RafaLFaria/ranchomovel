import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'app_styles.dart';

class SaidaFormScreen extends StatefulWidget {
  const SaidaFormScreen({super.key});

  @override
  State<SaidaFormScreen> createState() => _SaidaFormScreenState();
}

class _SaidaFormScreenState extends State<SaidaFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final Dio _dio = Dio();
  bool _isLoading = true;
  bool _isSaving = false;

  List<dynamic> _produtos = [];
  String? _selectedProdutoId;
  final _quantidadeController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _fetchProdutos();
  }

  Future<void> _fetchProdutos() async {
    try {
      final response = await _dio.get('http://127.0.0.1:8000/api/produtos');
      if (mounted) {
        setState(() {
          _produtos = response.data['data'] ?? [];
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Erro ao carregar produtos.'),
              backgroundColor: Colors.red),
        );
      }
    }
  }

  Future<void> _submitForm() async {
    if (_formKey.currentState!.validate()) {
      setState(() => _isSaving = true);
      try {
        await _dio.post(
          'http://127.0.0.1:8000/api/baixar',
          data: {
            'produto_id': _selectedProdutoId,
            'quantidade': _quantidadeController.text,
          },
        );

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
                content: Text('Saída registrada com sucesso!'),
                backgroundColor: AppStyles.primaryColor),
          );
          Navigator.of(context).pop(true);
        }
      } on DioException catch (e) {
        if (mounted) {
          final errorMessage =
              e.response?.data?['message'] ?? 'Ocorreu um erro.';
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
                content: Text('Erro: $errorMessage'),
                backgroundColor: Colors.red),
          );
        }
      } finally {
        if (mounted) setState(() => _isSaving = false);
      }
    }
  }

  @override
  void dispose() {
    _quantidadeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Registrar Nova Saída'),
        backgroundColor: AppStyles.primaryColor,
        foregroundColor: Colors.white,
        bottom: _isLoading
            ? const PreferredSize(
                preferredSize: Size.fromHeight(4.0),
                child: LinearProgressIndicator(
                  backgroundColor: AppStyles.accentColor,
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              )
            : null,
      ),
      backgroundColor: AppStyles.screenBackground,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: AbsorbPointer(
            absorbing: _isLoading,
            child: Opacity(
              opacity: _isLoading ? 0.6 : 1.0,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  DropdownButtonFormField<String>(
                    value: _selectedProdutoId,
                    decoration: InputDecoration(
                      labelText: 'Produto',
                      prefixIcon: const Icon(Icons.inventory_2_outlined,
                          color: AppStyles.primaryColor),
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12.0)),
                      filled: true,
                      fillColor: AppStyles.cardBackground,
                    ),
                    items: _produtos.map<DropdownMenuItem<String>>((item) {
                      return DropdownMenuItem<String>(
                        value: item['id'].toString(),
                        child: Text(item['nome']),
                      );
                    }).toList(),
                    onChanged: (value) =>
                        setState(() => _selectedProdutoId = value),
                    validator: (value) =>
                        value == null ? 'Selecione um produto' : null,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _quantidadeController,
                    decoration: InputDecoration(
                      labelText: 'Quantidade',
                      prefixIcon: const Icon(
                          Icons.production_quantity_limits_outlined,
                          color: AppStyles.primaryColor),
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12.0)),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12.0),
                        borderSide: const BorderSide(
                            color: AppStyles.primaryColor, width: 2.0),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12.0),
                        borderSide: BorderSide(color: Colors.grey.shade400),
                      ),
                      filled: true,
                      fillColor: AppStyles.cardBackground,
                    ),
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    validator: (value) {
                      if (value == null || value.isEmpty)
                        return 'Campo obrigatório';
                      if (double.tryParse(value) == null ||
                          double.parse(value) <= 0)
                        return 'Insira um número válido';
                      return null;
                    },
                  ),
                  const SizedBox(height: 32),
                  ElevatedButton(
                    onPressed: (_isSaving || _isLoading) ? null : _submitForm,
                    style: ElevatedButton.styleFrom(
                        backgroundColor: AppStyles.primaryColor,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12.0))),
                    child: _isSaving
                        ? const SizedBox(
                            height: 24,
                            width: 24,
                            child: CircularProgressIndicator(
                                color: Colors.white, strokeWidth: 3.0))
                        : const Text('CONFIRMAR SAÍDA',
                            style: TextStyle(fontWeight: FontWeight.bold)),
                  )
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}