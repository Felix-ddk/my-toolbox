import 'package:flutter/material.dart';

import '../config/features.dart';
import '../router/app_router.dart';
import '../theme/app_theme.dart';

/// 应用主壳：底部 Tab（固定前 4 项）+ PageView 滑动 + 侧边抽屉（全部功能）
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  final PageController _pageController = PageController();
  int _currentIndex = 0;

  List<FeatureItem> get _tabs => AppFeatures.tabFeatures;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _switchTo(int index) {
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
    );
  }

  void _onDrawerSelect(FeatureItem feature) {
    Navigator.pop(context);
    final tabIndex = _tabs.indexWhere((f) => f.id == feature.id);
    if (tabIndex >= 0) {
      _switchTo(tabIndex);
    } else {
      AppRouter.pushFeature(context, feature.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: Builder(
          builder: (ctx) => IconButton(
            icon: const Icon(Icons.menu),
            tooltip: '全部功能',
            onPressed: () => Scaffold.of(ctx).openDrawer(),
          ),
        ),
        title: Text(_tabs[_currentIndex].name),
      ),
      drawer: _buildDrawer(context),
      body: PageView(
        controller: _pageController,
        onPageChanged: (index) => setState(() => _currentIndex = index),
        children: [for (final f in _tabs) f.builder(context)],
      ),
      bottomNavigationBar: _buildTabBar(),
    );
  }

  Widget _buildDrawer(BuildContext context) {
    return Drawer(
      backgroundColor: AppColors.card,
      width: 280,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.horizontal(right: Radius.circular(AppRadius.lg)),
      ),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.lg,
                AppSpacing.lg,
                AppSpacing.md,
              ),
              child: Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [AppColors.primary, AppColors.primaryDark],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: AppRadius.circular(AppRadius.md),
                    ),
                    child: const Icon(Icons.handyman_outlined, color: Colors.white, size: 24),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  const Text('我的工具箱', style: TextStyle(
                    fontSize: AppTextStyle.sizeLg,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textMain,
                  )),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                children: [
                  for (final f in AppFeatures.all) _buildDrawerItem(context, f),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDrawerItem(BuildContext context, FeatureItem feature) {
    final active = _tabs[_currentIndex].id == feature.id;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: 2),
      child: Material(
        color: active ? AppColors.primaryLight : Colors.transparent,
        borderRadius: AppRadius.circular(AppRadius.md),
        child: ListTile(
          leading: Icon(
            feature.icon,
            color: active ? AppColors.primary : AppColors.textSecondary,
          ),
          title: Text(
            feature.name,
            style: TextStyle(
              fontSize: AppTextStyle.sizeMd,
              fontWeight: active ? FontWeight.w600 : FontWeight.w400,
              color: active ? AppColors.primary : AppColors.textMain,
            ),
          ),
          trailing: active
              ? Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                    color: AppColors.primary,
                    shape: BoxShape.circle,
                  ),
                )
              : null,
          onTap: () => _onDrawerSelect(feature),
        ),
      ),
    );
  }

  Widget _buildTabBar() {
    return BottomNavigationBar(
      currentIndex: _currentIndex,
      selectedFontSize: AppTextStyle.sizeSm,
      unselectedFontSize: AppTextStyle.sizeSm,
      onTap: _switchTo,
      items: [
        for (final f in _tabs)
          BottomNavigationBarItem(
            icon: Icon(f.icon),
            activeIcon: Icon(f.icon, color: AppColors.primary),
            label: f.name,
          ),
      ],
    );
  }
}
