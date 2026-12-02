import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'app_styles.dart';

class EntradaFormScreen extends StatefulWidget {
  const EntradaFormScreen({super.key});

  @override
  State<EntradaFormScreen> createState() => _EntradaFormScreenState();
}

class _EntradaFormScreenState extends State<EntradaFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final Dio _dio = Dio();
  bool _isLoading = true;
  bool _isSaving = false;

  List<dynamic> _produtos = [];
  List<dynamic> _fornecedores = [];

  String? _selectedProdutoId;
  String? _selectedFornecedorId;
  final _quantidadeController = TextEditingController();
  final _valorController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _fetchDropdownData();
  }

  Future<void> _fetchDropdownData() async {
    try {
      final responses = await Future.wait([
        _dio.get('http://127.0.0.1:8000/api/produtos'),
        _dio.get('http://127.0.0.1:8000/api/fornecedores'),
      ]);

      if (mounted) {
        setState(() {
          // Assumindo que sua API retorna a lista dentro de uma chave 'data'
          _produtos = responses[0].data['data'] ?? [];
          _fornecedores = responses[1].data['data'] ?? [];
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Erro ao carregar dados necessários.'),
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
          'http://127.0.0.1:8000/api/comprar',
          data: {
            'produto_id': _selectedProdutoId,
            'fornecedor_id': _selectedFornecedorId,
            'quantidade': _quantidadeController.text,
            'valor': _valorController.text,
          },
        );

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
                content: Text('Entrada registrada com sucesso!'),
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
    _valorController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Registrar Nova Entrada'),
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
                  _buildDropdown(
                    label: 'Produto',
                    icon: Icons.inventory_2_outlined,
                    items: _produtos,
                    selectedValue: _selectedProdutoId,
                    onChanged: (value) =>
                        setState(() => _selectedProdutoId = value),
                  ),
                  const SizedBox(height: 16),
                  _buildDropdown(
                    label: 'Fornecedor',
                    icon: Icons.business_center_outlined,
                    items: _fornecedores,
                    selectedValue: _selectedFornecedorId,
                    onChanged: (value) =>
                        setState(() => _selectedFornecedorId = value),
                  ),
                  const SizedBox(height: 16),
                  _buildTextField(
                    controller: _quantidadeController,
                    label: 'Quantidade',
                    icon: Icons.production_quantity_limits_outlined,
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
                  const SizedBox(height: 16),
                  _buildTextField(
                    controller: _valorController,
                    label: 'Valor Unitário (R\$)',
                    icon: Icons.attach_money_outlined,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    validator: (value) {
                      if (value == null || value.isEmpty)
                        return 'Campo obrigatório';
                      if (double.tryParse(value) == null ||
                          double.parse(value) <= 0)
                        return 'Insira um valor válido';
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
                        : const Text('SALVAR ENTRADA',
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

  Widget _buildDropdown({
    required String label,
    required IconData icon,
    required List<dynamic> items,
    required String? selectedValue,
    required ValueChanged<String?> onChanged,
  }) {
    return DropdownButtonFormField<String>(
      value: selectedValue,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: AppStyles.primaryColor),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12.0)),
        filled: true,
        fillColor: AppStyles.cardBackground,
      ),
      items: items.map<DropdownMenuItem<String>>((item) {
        return DropdownMenuItem<String>(
          value: item['id'].toString(),
          child: Text(item['nome']),
        );
      }).toList(),
      onChanged: onChanged,
      validator: (value) => value == null ? 'Selecione uma opção' : null,
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: AppStyles.primaryColor),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12.0)),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12.0),
          borderSide:
              const BorderSide(color: AppStyles.primaryColor, width: 2.0),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12.0),
          borderSide: BorderSide(color: Colors.grey.shade400),
        ),
        filled: true,
        fillColor: AppStyles.cardBackground,
      ),
      keyboardType: keyboardType,
      validator: validator,
    );
  }
}