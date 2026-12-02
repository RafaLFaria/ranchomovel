import 'package:flutter/material.dart';
import 'package:ranchofundo/screens/home_screen.dart';
import '/screens/fornecedores_screen.dart';
import '/screens/produtos_screen.dart';
import '/screens/relatorio_screen.dart';
import '/screens/profile_screen.dart';
import 'app_styles.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _currentIndex = 0;

  final List<String> _pageTitles = [
    'Início',
    'Produtos',
    'Relatório',
    'Fornecedores',
    'Meu Perfil'
  ];

  void _navigateToPage(int index) {
    if (index >= 0 && index < _pages.length) {
      setState(() {
        _currentIndex = index;
      });
    }
  }

  late final List<Widget> _pages;

  @override
  void initState() {
    super.initState();
    _pages = [
      HomeScreen(onNavigate: _navigateToPage),
      const ProdutosScreen(),
      const RelatorioScreen(),
      const FornecedoresScreen(),
      const ProfileScreen(), 
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppStyles.screenBackground,
      appBar: AppBar(
        backgroundColor: AppStyles.cardBackground,
        elevation: 1,
        scrolledUnderElevation: 2,
        shadowColor: Colors.black.withOpacity(0.1),
        centerTitle: true,
        automaticallyImplyLeading: false,
        title: Text(
          _pageTitles[_currentIndex],
          style: const TextStyle(
            color: AppStyles.textPrimary,
            fontWeight: FontWeight.bold,
            fontSize: 20,
          ),
        ),
      ),
      body: _pages[_currentIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: _navigateToPage,
        type: BottomNavigationBarType.fixed,
        backgroundColor: AppStyles.cardBackground,
        selectedItemColor: AppStyles.primaryColor,
        unselectedItemColor: AppStyles.textSecondary.withOpacity(0.8),
        selectedLabelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
        unselectedLabelStyle: const TextStyle(fontSize: 12),
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home_filled), label: 'Início'),
          BottomNavigationBarItem(icon: Icon(Icons.inventory_2_outlined), label: 'Produtos'),
          BottomNavigationBarItem(icon: Icon(Icons.bar_chart_outlined), label: 'Relatório'),
          BottomNavigationBarItem(icon: Icon(Icons.groups_outlined), label: 'Fornecedores'),
          BottomNavigationBarItem(icon: Icon(Icons.person_outline), label: 'Perfil'),
        ],
      ),
    );
  }
}