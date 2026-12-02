import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import 'package:intl/intl.dart';
import 'package:ranchofundo/screens/entrada_form_screen.dart';
import 'package:ranchofundo/screens/saida_form_screen.dart';
import 'package:shimmer/shimmer.dart';
import 'app_styles.dart';
import 'fornecedor_form_screen.dart';
import 'produto_form_screen.dart';

class HomeScreen extends StatefulWidget {
  final void Function(int) onNavigate;

  const HomeScreen({super.key, required this.onNavigate});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final Dio _dio = Dio();

  List<dynamic> _recentMovements = [];
  bool _isLoadingMovements = true;

  @override
  void initState() {
    super.initState();
    _fetchData();
  }

  Future<void> _fetchData() async {
    setState(() {
     
      _isLoadingMovements = true;
    });

    await Future.wait([
     
      _fetchRecentMovements(),
    ]);
  }


  Future<void> _fetchRecentMovements() async {
    const String apiUrl = 'http://127.0.0.1:8000/api/relatorio';
    try {
      final response = await _dio.get(apiUrl, queryParameters: {
        'ordenar_por': 'data_desc',
        'limite': 5,
      });
      if (mounted && response.statusCode == 200 && response.data['success']) {
        setState(() {
          _recentMovements = response.data['data'];
          _isLoadingMovements = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoadingMovements = false);
    }
  }

  void _navigateToAndRefresh(Widget screen) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => screen),
    );

    if (result == true) {
      _fetchData();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppStyles.screenBackground,
      body: RefreshIndicator(
        onRefresh: _fetchData,
        color: AppStyles.primaryColor,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildWelcomeHeader(),
              _buildQuickActionsGrid(),
              _buildSection(
                title: 'Últimas Movimentações',
                child: _isLoadingMovements
                    ? _buildShimmerList()
                    : _buildRecentMovementsList(),
                onSeeAll: () => widget.onNavigate(2),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildWelcomeHeader() {
    return const Padding(
      padding: EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Visão Geral do Estoque',
            style: TextStyle(
              color: AppStyles.textPrimary,
              fontSize: 28,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: 8),
          Text(
            'Acompanhe suas principais métricas e ações rápidas.',
            style: TextStyle(
              color: AppStyles.textSecondary,
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActionsGrid() {
    final actions = [
      {
        'icon': Icons.add_shopping_cart_outlined,
        'label': 'Nova Entrada',
        'onTap': () => _navigateToAndRefresh(const EntradaFormScreen())
      },
      {
        'icon': Icons.shopping_cart_checkout_outlined,
        'label': 'Nova Saída',
        'onTap': () => _navigateToAndRefresh(const SaidaFormScreen())
      },
      {
        'icon': Icons.inventory_2_outlined,
        'label': 'Novo Produto',
        'onTap': () => _navigateToAndRefresh(const ProdutoFormScreen())
      },
      {
        'icon': Icons.business_center_outlined,
        'label': 'Novo Fornecedor',
        'onTap': () => _navigateToAndRefresh(const FornecedorFormScreen())
      },
    ];

    return GridView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 2.5,
      ),
      itemCount: actions.length,
      itemBuilder: (context, index) {
        final action = actions[index];
        return Material(
          color: AppStyles.cardBackground,
          borderRadius: BorderRadius.circular(12),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: action['onTap'] as VoidCallback,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12.0),
              child: Row(
                children: [
                  Icon(action['icon'] as IconData,
                      color: AppStyles.primaryColor),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      action['label'] as String,
                      style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: AppStyles.textPrimary),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildSection({
    required String title,
    required Widget child,
    VoidCallback? onSeeAll,
  }) {
    return Padding(
      padding: const EdgeInsets.only(top: 24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(title,
                    style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: AppStyles.textPrimary)),
                if (onSeeAll != null)
                  TextButton(
                    onPressed: onSeeAll,
                    child: const Text('Ver todos',
                        style: TextStyle(color: AppStyles.primaryColor)),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }

  Widget _buildRecentMovementsList() {
    if (_recentMovements.isEmpty) {
      return const _EmptyState(message: "Nenhuma movimentação recente.");
    }
    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      itemCount: _recentMovements.length,
      itemBuilder: (context, index) {
        //vermelho ou verde
        final mov = _recentMovements[index];
        final bool isEntrada = int.tryParse(mov['tipo'].toString()) == 1;
        final Color color =
            isEntrada ? AppStyles.primaryColor : Colors.redAccent;
        final IconData icon =
            isEntrada ? Icons.arrow_upward : Icons.arrow_downward;

        return Card(
          elevation: 0,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          margin: const EdgeInsets.only(bottom: 8),
          child: ListTile(
            leading: CircleAvatar(
                backgroundColor: color.withOpacity(0.1),
                foregroundColor: color,
                child: Icon(icon, size: 20)),
            title: Text(mov['estoque']?['produto']?['nome'] ?? 'N/A',
                style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Text(DateFormat("dd/MM/yy 'às' HH:mm")
                .format(DateTime.parse(mov['data']))),
            trailing: Text(
              '${isEntrada ? '+' : '-'} ${mov['quantidade']}',
              style: TextStyle(
                  color: color, fontWeight: FontWeight.bold, fontSize: 16),
            ),
          ),
        );
      },
    );
  }

  Widget _buildShimmerList() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Shimmer.fromColors(
        baseColor: AppStyles.shimmerBaseColor,
        highlightColor: AppStyles.shimmerHighlightColor,
        child: Column(
          children: List.generate(
              3,
              (index) => Card(
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                    margin: const EdgeInsets.only(bottom: 8),
                    child: const ListTile(
                      leading: CircleAvatar(),
                      title: SizedBox(height: 16, width: 150),
                      subtitle: SizedBox(height: 12, width: 100),
                    ),
                  )),
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final String message;
  const _EmptyState({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
          color: Colors.grey.withOpacity(0.05),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.withOpacity(0.1))),
      child: Text(
        message,
        textAlign: TextAlign.center,
        style: const TextStyle(color: AppStyles.textSecondary, fontSize: 15),
      ),
    );
  }
}
