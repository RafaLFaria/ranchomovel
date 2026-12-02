import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import 'package:mask_text_input_formatter/mask_text_input_formatter.dart';
import 'app_styles.dart';

class FornecedorFormScreen extends StatefulWidget {
  final Map<String, dynamic>? fornecedor;

  const FornecedorFormScreen({super.key, this.fornecedor});

  @override
  State<FornecedorFormScreen> createState() => _FornecedorFormScreenState();
}

class _FornecedorFormScreenState extends State<FornecedorFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final Dio _dio = Dio();
  bool _isSaving = false;

  late TextEditingController _nomeController;
  late TextEditingController _cnpjController;
  late TextEditingController _emailController;
  late TextEditingController _celularController;

  final _cnpjMaskFormatter = MaskTextInputFormatter(
      mask: '##.###.###/####-##', filter: {"#": RegExp(r'[0-9]')});
  final _celularMaskFormatter = MaskTextInputFormatter(
      mask: '(##) #####-####', filter: {"#": RegExp(r'[0-9]')});

  bool get _isEditing => widget.fornecedor != null;

  @override
  void initState() {
    super.initState();
    _nomeController = TextEditingController(text: widget.fornecedor?['nome']);
    _emailController = TextEditingController(text: widget.fornecedor?['email']);

    final initialCnpj = widget.fornecedor?['cnpj'] ?? '';
    _cnpjController =
        TextEditingController(text: _cnpjMaskFormatter.maskText(initialCnpj));

    final initialCelular = widget.fornecedor?['celular'] ?? '';
    _celularController = TextEditingController(
        text: _celularMaskFormatter.maskText(initialCelular));
  }

  Future<void> _submitForm() async {
    if (_formKey.currentState!.validate()) {
      setState(() => _isSaving = true);

      final data = {
        'nome': _nomeController.text,
        'cnpj': _cnpjController.text.replaceAll(RegExp(r'[^0-9]'), ''),
        'email': _emailController.text,
        'celular': _celularController.text.replaceAll(RegExp(r'[^0-9]'), ''),
      };

      const String apiBaseUrl = 'http://127.0.0.1:8000/api';

      try {
        Response response;
        if (_isEditing) {
          response = await _dio.put(
              '$apiBaseUrl/fornecedores/${widget.fornecedor!['id']}',
              data: data);
        } else {
          response = await _dio.post('$apiBaseUrl/fornecedores', data: data);
        }

        if (mounted &&
            response.statusCode! >= 200 &&
            response.statusCode! < 300) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Fornecedor salvo com sucesso!'),
            backgroundColor: AppStyles.primaryColor,
          ));
          Navigator.of(context).pop(true);
        }
      } on DioException catch (e) {
        final errorMessage =
            e.response?.data['message'] ?? 'Ocorreu um erro ao salvar.';
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              content: Text(errorMessage), backgroundColor: Colors.redAccent));
        }
      } finally {
        if (mounted) setState(() => _isSaving = false);
      }
    }
  }

  @override
  void dispose() {
    _nomeController.dispose();
    _cnpjController.dispose();
    _emailController.dispose();
    _celularController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Editar Fornecedor' : 'Novo Fornecedor'),
        backgroundColor: AppStyles.primaryColor,
        foregroundColor: Colors.white,
      ),
      backgroundColor: AppStyles.screenBackground,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildTextField(
                controller: _nomeController,
                label: 'Nome do Fornecedor',
                icon: Icons.business_center_outlined,
                validator: (v) => v!.isEmpty ? 'Campo obrigatório' : null,
              ),
              const SizedBox(height: 16),
              _buildTextField(
                controller: _cnpjController,
                label: 'CNPJ',
                icon: Icons.badge_outlined,
                keyboardType: TextInputType.number,
                inputFormatters: [_cnpjMaskFormatter],
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Campo obrigatório';
                  }
                  final unmaskedValue = value.replaceAll(RegExp(r'[^0-9]'), '');
                  if (unmaskedValue.length != 14) return 'CNPJ inválido';
                  return null;
                },
              ),
              const SizedBox(height: 16),
              _buildTextField(
                controller: _emailController,
                label: 'E-mail',
                icon: Icons.email_outlined,
                keyboardType: TextInputType.emailAddress,
                validator: (v) {
                  if (v == null || v.isEmpty) return 'Campo obrigatório';
                  if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$')
                      .hasMatch(v)) {
                    return 'Por favor, insira um e-mail válido';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              _buildTextField(
                controller: _celularController,
                label: 'Celular',
                icon: Icons.phone_outlined,
                keyboardType: TextInputType.phone,
                inputFormatters: [_celularMaskFormatter],
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Campo obrigatório';
                  }
                  final unmaskedValue = value.replaceAll(RegExp(r'[^0-9]'), '');
                  if (unmaskedValue.length < 10) return 'Celular inválido';
                  return null;
                },
              ),
              const SizedBox(height: 32),
              ElevatedButton(
                onPressed: _isSaving ? null : _submitForm,
                style: ElevatedButton.styleFrom(
                    backgroundColor: AppStyles.primaryColor,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12.0),
                    )),
                child: _isSaving
                    ? const SizedBox(
                        height: 24,
                        width: 24,
                        child: CircularProgressIndicator(
                            color: Colors.white, strokeWidth: 3.0))
                    : const Text('SALVAR',
                        style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Widget helper para criar os campos de texto e evitar repetição
  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    TextInputType? keyboardType,
    List<dynamic>? inputFormatters,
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
      inputFormatters: inputFormatters?.cast(),
      validator: validator,
    );
  }
}
