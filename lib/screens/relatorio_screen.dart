import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import 'package:intl/intl.dart';
import 'package:shimmer/shimmer.dart';
import 'app_styles.dart';

class RelatorioScreen extends StatefulWidget {
  const RelatorioScreen({super.key});

  @override
  State<RelatorioScreen> createState() => _RelatorioScreenState();
}

class _RelatorioScreenState extends State<RelatorioScreen> {
  final Dio _dio = Dio();
  List<dynamic> _movimentacoes = [];
  bool _isLoading = true;

  final TextEditingController _searchController = TextEditingController();
  String? _tipoSelecionado;
  String? _ordenacaoSelecionada = 'data_desc';
  DateTime? _dataInicio;
  DateTime? _dataFim;

  @override
  void initState() {
    super.initState();
    _fetchRelatorio();
  }

  Future<void> _fetchRelatorio() async {
    if (!mounted) return;
    setState(() => _isLoading = true);

    final Map<String, dynamic> queryParams = {
      'search': _searchController.text,
      'tipo': _tipoSelecionado,
      'ordenar_por': _ordenacaoSelecionada,
      'data_inicio': _dataInicio != null ? DateFormat('yyyy-MM-dd').format(_dataInicio!) : null,
      'data_fim': _dataFim != null ? DateFormat('yyyy-MM-dd').format(_dataFim!) : null,
    };
    
    queryParams.removeWhere((key, value) => value == null || value == '' || value.isEmpty);

    const String apiUrl = 'http://127.0.0.1:8000/api/relatorio';
    
    try {
      final response = await _dio.get(apiUrl, queryParameters: queryParams);
      
      if (mounted && response.statusCode == 200 && response.data['success']) {
        setState(() {
          _movimentacoes = response.data['data'];
        });
      } else {
        throw Exception('Falha ao carregar os dados do relatório.');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erro ao buscar relatório: ${e.toString()}'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    } finally {
       if(mounted) {
         setState(() => _isLoading = false);
       }
    }
  }

  void _limparFiltros() {
    setState(() {
      _searchController.clear();
      _tipoSelecionado = null;
      _dataInicio = null;
      _dataFim = null;
      _ordenacaoSelecionada = 'data_desc';
    });
    _fetchRelatorio();
  }

  Future<void> _selecionarData(BuildContext context, bool isInicio) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2101),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppStyles.primaryColor,
              onPrimary: Colors.white,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() {
        if (isInicio) {
          _dataInicio = picked;
        } else {
          _dataFim = picked;
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppStyles.screenBackground,
      body: Column(
        children: [
          _buildFiltros(),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _fetchRelatorio,
              color: AppStyles.primaryColor,
              child: _buildBody(),
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildBody() {
     if (_isLoading) {
      return _buildShimmerEffect();
    }
    if (_movimentacoes.isEmpty) {
      return _buildEmptyState();
    }
    return _buildRelatorioList();
  }

  Widget _buildFiltros() {
    return Theme( // Remove a borda padrão do ExpansionTile quando fechado
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        title: const Text('Filtros e Ordenação',
            style: TextStyle(fontWeight: FontWeight.bold, color: AppStyles.textPrimary)),
        backgroundColor: AppStyles.cardBackground.withAlpha(240),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16.0, 0, 16.0, 16.0),
            child: Column(
              children: [
                TextField(
                  controller: _searchController,
                  decoration: const InputDecoration(
                      labelText: 'Buscar por Produto',
                      prefixIcon: Icon(Icons.search)),
                  onSubmitted: (_) => _fetchRelatorio(),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        value: _tipoSelecionado,
                        decoration: const InputDecoration(labelText: 'Tipo'),
                        items: const [
                          DropdownMenuItem(value: null, child: Text('Todos')),
                          DropdownMenuItem(value: '1', child: Text('Entrada')),
                          DropdownMenuItem(value: '2', child: Text('Saída')),
                        ],
                        onChanged: (value) =>
                            setState(() => _tipoSelecionado = value),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        value: _ordenacaoSelecionada,
                        decoration:
                            const InputDecoration(labelText: 'Ordenar por'),
                        items: const [
                          DropdownMenuItem(
                              value: 'data_desc',
                              child: Text('Data (Mais Recente)')),
                          DropdownMenuItem(
                              value: 'data_asc',
                              child: Text('Data (Mais Antiga)')),
                          DropdownMenuItem(
                              value: 'nome_asc', child: Text('Nome (A-Z)')),
                          DropdownMenuItem(
                              value: 'nome_desc', child: Text('Nome (Z-A)')),
                        ],
                        onChanged: (value) =>
                            setState(() => _ordenacaoSelecionada = value),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                        child: OutlinedButton.icon(
                            onPressed: () => _selecionarData(context, true),
                            icon: const Icon(Icons.calendar_today, size: 18),
                            label: Text(_dataInicio == null
                                ? 'Data Início'
                                : DateFormat('dd/MM/yy').format(_dataInicio!)))),
                    const SizedBox(width: 10),
                    Expanded(
                        child: OutlinedButton.icon(
                            onPressed: () => _selecionarData(context, false),
                            icon: const Icon(Icons.calendar_today, size: 18),
                            label: Text(_dataFim == null
                                ? 'Data Fim'
                                : DateFormat('dd/MM/yy').format(_dataFim!)))),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                        onPressed: _limparFiltros,
                        child: const Text('Limpar Filtros')),
                    const SizedBox(width: 8),
                    ElevatedButton.icon(
                      onPressed: _fetchRelatorio,
                      icon: const Icon(Icons.filter_list),
                      label: const Text('Aplicar'),
                      style: ElevatedButton.styleFrom(
                          foregroundColor: Colors.white,
                          backgroundColor: AppStyles.primaryColor,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))),
                    ),
                  ],
                )
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRelatorioList() {
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      itemCount: _movimentacoes.length,
      itemBuilder: (context, index) {
        return _buildMovimentacaoCard(_movimentacoes[index]);
      },
    );
  }

  Widget _buildMovimentacaoCard(Map<String, dynamic> mov) {
    final produto = mov['estoque']?['produto'];
    final bool isEntrada = int.tryParse(mov['tipo'].toString()) == 1;
    final Color color = isEntrada ? AppStyles.primaryColor : Colors.redAccent;
    final IconData icon = isEntrada ? Icons.arrow_upward : Icons.arrow_downward;
    final String prefix = isEntrada ? '+' : '-';

    return Card(
       elevation: 2,
       shadowColor: Colors.black.withOpacity(0.1),
       margin: const EdgeInsets.only(bottom: 12.0),
       shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.0)),
       child: ListTile(
         contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
         leading: CircleAvatar(
           backgroundColor: color.withOpacity(0.1),
           foregroundColor: color,
           child: Icon(icon),
         ),
         title: Text(
           produto?['nome'] ?? 'Produto não identificado',
            style: const TextStyle(fontWeight: FontWeight.bold, color: AppStyles.textPrimary),
         ),
         subtitle: Text(
            DateFormat('dd/MM/yyyy \'às\' HH:mm').format(DateTime.parse(mov['data'])),
            style: const TextStyle(color: AppStyles.textSecondary, fontSize: 13),
         ),
         trailing: Text(
           '$prefix ${mov['quantidade']}',
           style: TextStyle(
             color: color,
             fontWeight: FontWeight.bold,
             fontSize: 16
           ),
         ),
       ),
    );
  }
  
  Widget _buildEmptyState() {
     return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.receipt_long_outlined,
            size: 80,
            color: Colors.grey.shade400,
          ),
          const SizedBox(height: 16),
          const Text(
            'Nenhuma movimentação encontrada',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppStyles.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Tente ajustar os filtros para ver os resultados.',
            style: TextStyle(color: Colors.grey.shade600),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildShimmerEffect() {
    return Shimmer.fromColors(
      baseColor: AppStyles.shimmerBaseColor,
      highlightColor: AppStyles.shimmerHighlightColor,
      child: ListView.builder(
        padding: const EdgeInsets.all(16.0),
        itemCount: 8,
        itemBuilder: (_, __) => Padding(
          padding: const EdgeInsets.only(bottom: 12.0),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const CircleAvatar(radius: 28, backgroundColor: Colors.white),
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
              ),
              Container(width: 50, height: 16.0, color: Colors.white),
            ],
          ),
        ),
      ),
    );
  }
}