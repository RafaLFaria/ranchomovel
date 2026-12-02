import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import 'app_styles.dart';

class ProdutoFormScreen extends StatefulWidget {
  final Map<String, dynamic>? produto;

  const ProdutoFormScreen({super.key, this.produto});

  @override
  State<ProdutoFormScreen> createState() => _ProdutoFormScreenState();
}

class _ProdutoFormScreenState extends State<ProdutoFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final Dio _dio = Dio();
  bool _isSaving = false;

//controlers

  late TextEditingController _nomeController;
  late TextEditingController _descricaoController;
  late TextEditingController _codBarrasController;
  String? _unidadeIdSelecionada;

  List<dynamic> _unidades = [];
  bool _isLoadingUnidades = true;

  bool get _isEditing => widget.produto != null;

  @override
  void initState() {
    super.initState();
    _nomeController = TextEditingController(text: widget.produto?['nome']);
    _descricaoController =
        TextEditingController(text: widget.produto?['descricao']);
    _codBarrasController =
        TextEditingController(text: widget.produto?['cod_barras']);
    _unidadeIdSelecionada = widget.produto?['unidade_id']?.toString();
    _fetchUnidades();
  }


//pega unidades para crud de produtos
  Future<void> _fetchUnidades() async {
    try {
      final response = await _dio.get('http://127.0.0.1:8000/api/unidades');
      if (mounted && response.statusCode == 200 && response.data['success']) {
        setState(() {
          _unidades = response.data['data'];
          if (_isEditing) {
            final exists = _unidades
                .any((u) => u['id'].toString() == _unidadeIdSelecionada);
            if (!exists) {
              _unidadeIdSelecionada = null;
            }
          }
          _isLoadingUnidades = false;
        });
      } else {
        throw Exception('Falha ao carregar unidades.');
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoadingUnidades = false);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Não foi possível carregar as unidades de medida.'),
          backgroundColor: Colors.redAccent,
        ));
      }
    }
  }

  Future<void> _submitForm() async {
    if (_formKey.currentState!.validate()) {
      setState(() => _isSaving = true);

      final data = {
        'nome': _nomeController.text,
        'descricao': _descricaoController.text,
        'cod_barras': _codBarrasController.text,
        'unidade_id': _unidadeIdSelecionada,
      };


//dio pra mandar
      try {
        Response response;
        if (_isEditing) {
          //se editar put
          response = await _dio.put(
              'http://127.0.0.1:8000/api/produtos/${widget.produto!['id']}',
              data: data);
        } else {
          //se n, post
          response =
              await _dio.post('http://127.0.0.1:8000/api/produtos', data: data);
        }

      //verifica os erros
        if (mounted &&
            response.statusCode! >= 200 &&
            response.statusCode! < 300) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Produto salvo com sucesso!'),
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
    _descricaoController.dispose();
    _codBarrasController.dispose();
    super.dispose();
  }


//opção para editar
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Editar Produto' : 'Novo Produto'),
        backgroundColor: AppStyles.primaryColor,
        foregroundColor: Colors.white,
        bottom: _isLoadingUnidades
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
            absorbing: _isLoadingUnidades,
            child: Opacity(
              opacity: _isLoadingUnidades ? 0.6 : 1.0,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  //entradas
                  _buildTextField(
                      controller: _nomeController,
                      label: 'Nome do Produto',
                      icon: Icons.label_outline,
                      validator: (v) => (v == null || v.isEmpty)
                          ? 'Campo obrigatório'
                          : null),
                  const SizedBox(height: 16),
                  _buildTextField(
                    controller: _descricaoController,
                    label: 'Descrição (Opcional)',
                    icon: Icons.description_outlined,
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    value: _unidadeIdSelecionada,
                    decoration: InputDecoration(
                      labelText: 'Unidade de Medida',
                      prefixIcon: const Icon(Icons.scale_outlined,
                          color: AppStyles.primaryColor),
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12.0)),
                      filled: true,
                      fillColor: AppStyles.cardBackground,
                    ),
                    items: _unidades
                    //mapeamento vindo da api
                        .map<DropdownMenuItem<String>>((u) =>
                            DropdownMenuItem<String>(
                                value: u['id'].toString(),
                                child: Text(u['nome'])))
                        .toList(),
                    onChanged: (value) =>
                        setState(() => _unidadeIdSelecionada = value),
                    validator: (v) =>
                        v == null ? 'Selecione uma unidade' : null,
                  ),
                  const SizedBox(height: 16),
                  _buildTextField(
                    controller: _codBarrasController,
                    label: 'Código de Barras (Opcional)',
                    icon: Icons.qr_code_scanner_outlined,
                  ),
                  const SizedBox(height: 32),
                  ElevatedButton(
                    onPressed:
                        (_isSaving || _isLoadingUnidades) ? null : _submitForm,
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
                        : const Text('SALVAR',
                            style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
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
      validator: validator,
    );
  }
}
