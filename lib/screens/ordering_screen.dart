
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';
import '../models/menu_item.dart';
import '../config/app_theme.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:cam_menu/l10n/app_localizations.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:in_app_review/in_app_review.dart';
import '../services/storage_service.dart';
import 'package:flutter/services.dart';
import '../services/analytics_service.dart';

class OrderingScreen extends StatefulWidget {
  const OrderingScreen({super.key});

  @override
  State<OrderingScreen> createState() => _OrderingScreenState();
}

class _OrderingScreenState extends State<OrderingScreen> {
  final StorageService _storage = StorageService();
  final TextEditingController _restaurantCtrl = TextEditingController();
  final GlobalKey _shareKey = GlobalKey();
  final Set<String> _activeTagFilters = {};

  @override
  void initState() {
    super.initState();
    AnalyticsService().logScreen('OrderingScreen');
    HapticFeedback.lightImpact();
    _checkReview();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final provider = context.read<AppProvider>();
      final name = provider.restaurantName;
      if (name != null) _restaurantCtrl.text = name;

      // Feature 6: scan quality hint
      final items = provider.currentMenuItems;
      if (!provider.isViewingHistory && items.isNotEmpty && items.length < 3) {
        Future.delayed(const Duration(milliseconds: 600), () {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              content: const Text('Only a few items detected — better lighting or a closer shot may help.'),
              action: SnackBarAction(
                label: 'Rescan',
                onPressed: () => context.read<AppProvider>().resetToHome(),
              ),
              duration: const Duration(seconds: 6),
            ),
          );
        });
      }
    });
  }

  @override
  void dispose() {
    _restaurantCtrl.dispose();
    super.dispose();
  }

  Future<void> _checkReview() async {
    await Future.delayed(const Duration(seconds: 2));
    final count = await _storage.incrementSuccessCount();
    if (count == 3 || count == 10) {
      final InAppReview inAppReview = InAppReview.instance;
      if (await inAppReview.isAvailable()) inAppReview.requestReview();
    }
  }

  void _shareMenu(BuildContext context) {
    final provider = context.read<AppProvider>();
    final items = provider.currentMenuItems;
    final cart = provider.cart;
    final currency = provider.currency;
    final restaurantName = provider.restaurantName;

    final buf = StringBuffer();
    if (restaurantName != null) buf.writeln('🍽️ $restaurantName\n');

    if (cart.isNotEmpty) {
      buf.writeln('✅ Selected Items:');
      for (final item in cart) {
        buf.writeln('• ${item.translatedName} ×${item.quantity}  $currency${(item.price * item.quantity).toStringAsFixed(0)}');
      }
      buf.writeln('\nTotal: $currency${provider.totalAmount.toStringAsFixed(0)}');
    } else {
      buf.writeln('📋 Full Menu (${items.length} items):');
      for (final item in items) {
        buf.writeln('• ${item.translatedName}  $currency${item.price.toStringAsFixed(0)}');
      }
    }

    buf.writeln('\n📱 Shared via CamMenu');
    final RenderBox? box = _shareKey.currentContext?.findRenderObject() as RenderBox?;
    final Rect origin = box != null
        ? box.localToGlobal(Offset.zero) & box.size
        : Rect.fromLTWH(0, 0, 100, 50);
    Share.share(buf.toString(), sharePositionOrigin: origin);
  }

  void _showBudgetDialog(BuildContext context) {
    final provider = context.read<AppProvider>();
    final ctrl = TextEditingController(
      text: provider.budget != null ? provider.budget!.toStringAsFixed(0) : '',
    );

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
        child: Container(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
          decoration: BoxDecoration(
            color: Theme.of(context).scaffoldBackgroundColor,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Set Budget', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              TextField(
                controller: ctrl,
                autofocus: true,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  prefixText: '${provider.currency} ',
                  hintText: '0',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        provider.setBudget(null);
                        Navigator.pop(context);
                      },
                      child: const Text('Clear'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      style: FilledButton.styleFrom(backgroundColor: AppColors.brandPrimary),
                      onPressed: () {
                        final val = double.tryParse(ctrl.text);
                        provider.setBudget(val);
                        Navigator.pop(context);
                      },
                      child: const Text('Set', style: TextStyle(color: Colors.white)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    final menuItems = provider.currentMenuItems;
    final cart = provider.cart;
    final total = provider.totalAmount;
    final currency = provider.currency;
    final budget = provider.budget;
    final bottomPad = MediaQuery.of(context).padding.bottom;

    // Feature 5: compute available tags + apply active filters
    final Set<String> availableTags = {};
    for (final item in menuItems) { availableTags.addAll(item.tags); }

    final List<MenuItem> filteredItems = _activeTagFilters.isEmpty
        ? menuItems
        : menuItems.where((i) => i.tags.any((t) => _activeTagFilters.contains(t))).toList();

    final Map<String, List<MenuItem>> groupedItems = {};
    for (var item in filteredItems) {
      final cat = item.category.isEmpty ? 'Main' : item.category;
      groupedItems.putIfAbsent(cat, () => []).add(item);
    }
    final categories = groupedItems.keys.toList();

    return Scaffold(
      body: Stack(
        children: [
          CustomScrollView(
            slivers: [
              SliverAppBar(
                floating: true,
                pinned: true,
                elevation: 0,
                backgroundColor: Theme.of(context).scaffoldBackgroundColor.withValues(alpha: 0.95),
                leading: IconButton(
                  icon: const Icon(Icons.arrow_back_ios_new_rounded),
                  onPressed: () => provider.resetToHome(),
                ),
                title: _RestaurantNameField(controller: _restaurantCtrl, provider: provider),
                actions: [
                  IconButton(
                    key: _shareKey,
                    icon: const Icon(Icons.ios_share_rounded),
                    tooltip: 'Share Menu',
                    onPressed: () => _shareMenu(context),
                  ),
                  IconButton(
                    icon: Icon(
                      budget != null ? Icons.wallet : Icons.wallet_outlined,
                      color: budget != null ? AppColors.brandPrimary : null,
                    ),
                    tooltip: 'Budget',
                    onPressed: () => _showBudgetDialog(context),
                  ),
                ],
              ),

              // Budget bar
              if (budget != null)
                SliverToBoxAdapter(child: _BudgetBar(total: total, budget: budget)),

              // Feature 5: allergen / dietary filter chips
              if (availableTags.isNotEmpty)
                SliverToBoxAdapter(
                  child: SizedBox(
                    height: 48,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                      children: availableTags.map((tag) {
                        final meta = _MenuItemCard.tagMeta[tag];
                        if (meta == null) return const SizedBox.shrink();
                        final isSelected = _activeTagFilters.contains(tag);
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: FilterChip(
                            label: Text('${meta.icon} ${meta.label}', style: const TextStyle(fontSize: 12)),
                            selected: isSelected,
                            onSelected: (v) => setState(() {
                              if (v) { _activeTagFilters.add(tag); }
                              else { _activeTagFilters.remove(tag); }
                            }),
                            selectedColor: AppColors.citrus500.withValues(alpha: 0.15),
                            checkmarkColor: AppColors.citrus500,
                            side: BorderSide(
                              color: isSelected ? AppColors.citrus500 : Theme.of(context).dividerColor,
                            ),
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ),

              SliverPadding(
                padding: EdgeInsets.only(bottom: bottomPad + 100),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final category = categories[index];
                      final items = groupedItems[category]!;
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [AppColors.citrus500, AppColors.sun500],
                                ),
                                borderRadius: BorderRadius.circular(20),
                                boxShadow: [
                                  BoxShadow(
                                    color: AppColors.citrus500.withValues(alpha: 0.25),
                                    blurRadius: 8,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: Text(
                                category,
                                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                              ),
                            ),
                          ),
                          ...items.map((item) => _MenuItemCard(item: item)),
                        ],
                      );
                    },
                    childCount: categories.length,
                  ),
                ),
              ),
            ],
          ),

          // Checkout bar
          if (cart.isNotEmpty)
            Positioned(
              bottom: bottomPad + 16,
              left: 20,
              right: 20,
              child: GestureDetector(
                onTap: () => provider.navigateTo(AppState.review),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                  decoration: BoxDecoration(
                    color: Theme.of(context).textTheme.displayLarge!.color,
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.18),
                        blurRadius: 20,
                        offset: const Offset(0, 8),
                      )
                    ],
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: const BoxDecoration(color: AppColors.citrus500, shape: BoxShape.circle),
                        child: Center(
                          child: Text(
                            '${cart.fold(0, (sum, i) => sum + i.quantity)}',
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Flexible(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              AppLocalizations.of(context)!.total.toUpperCase(),
                              style: TextStyle(
                                color: Theme.of(context).scaffoldBackgroundColor.withValues(alpha: 0.6),
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 1.2,
                              ),
                            ),
                            Text(
                              '$currency${total.toStringAsFixed(0)}',
                              style: TextStyle(
                                color: Theme.of(context).scaffoldBackgroundColor,
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                        constraints: const BoxConstraints(maxWidth: 140),
                        decoration: BoxDecoration(
                          color: Theme.of(context).scaffoldBackgroundColor,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(
                          AppLocalizations.of(context)!.reviewOrder(cart.fold<int>(0, (sum, i) => sum + i.quantity)),
                          style: TextStyle(
                            color: Theme.of(context).textTheme.displayLarge!.color,
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ],
                  ),
                ).animate().scale(curve: Curves.elasticOut, duration: 400.ms),
              ),
            ),
        ],
      ),
    );
  }
}

// ── Restaurant name field in AppBar ───────────────────────────────────────────

class _RestaurantNameField extends StatelessWidget {
  final TextEditingController controller;
  final AppProvider provider;

  const _RestaurantNameField({required this.controller, required this.provider});

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      onChanged: (v) => provider.setRestaurantName(v),
      textAlign: TextAlign.center,
      style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
      decoration: InputDecoration(
        hintText: AppLocalizations.of(context)!.orderingTitle,
        hintStyle: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color: Theme.of(context).disabledColor,
            ),
        border: InputBorder.none,
        isDense: true,
        contentPadding: EdgeInsets.zero,
      ),
    );
  }
}

// ── Budget progress bar ───────────────────────────────────────────────────────

class _BudgetBar extends StatelessWidget {
  final double total;
  final double budget;

  const _BudgetBar({required this.total, required this.budget});

  @override
  Widget build(BuildContext context) {
    final ratio = (total / budget).clamp(0.0, 1.0);
    final over = total > budget;
    final barColor = over ? AppColors.error : (ratio > 0.8 ? AppColors.warning : AppColors.success);
    final remaining = budget - total;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                over ? 'Over budget!' : 'Budget remaining',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: barColor),
              ),
              Text(
                over
                    ? '-${context.watch<AppProvider>().currency}${(-remaining).toStringAsFixed(0)}'
                    : '${context.watch<AppProvider>().currency}${remaining.toStringAsFixed(0)}',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: barColor),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: ratio,
              backgroundColor: Theme.of(context).dividerColor,
              color: barColor,
              minHeight: 6,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Menu item card ────────────────────────────────────────────────────────────

class _MenuItemCard extends StatelessWidget {
  final MenuItem item;
  const _MenuItemCard({required this.item});

  static const tagMeta = {
    'vegetarian': (icon: '🥬', label: 'Veg'),
    'vegan':      (icon: '🌱', label: 'Vegan'),
    'seafood':    (icon: '🐟', label: 'Seafood'),
    'meat':       (icon: '🥩', label: 'Meat'),
    'spicy':      (icon: '🌶️', label: 'Spicy'),
    'dairy':      (icon: '🥛', label: 'Dairy'),
    'gluten':     (icon: '🌾', label: 'Gluten'),
    'nuts':       (icon: '🥜', label: 'Nuts'),
    'egg':        (icon: '🥚', label: 'Egg'),
  };

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return GestureDetector(
      onLongPress: () => _showEditDialog(context),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Theme.of(context).dividerColor.withValues(alpha: 0.5)),
          boxShadow: [
            if (!isDark)
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 10,
                offset: const Offset(0, 4),
              )
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Allergen warning banner (top of card)
            if (item.tags.isNotEmpty) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF3CD),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFFFB300).withValues(alpha: 0.6)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('⚠️ ', style: TextStyle(fontSize: 12)),
                    const Text(
                      '過敏原提示：',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF7A5500)),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Wrap(
                        spacing: 6,
                        runSpacing: 2,
                        children: item.tags.map((tag) {
                          final meta = tagMeta[tag];
                          if (meta == null) return const SizedBox.shrink();
                          return Text(
                            '${meta.icon} ${meta.label}',
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF7A5500)),
                          );
                        }).toList(),
                      ),
                    ),
                  ],
                ),
              ),
            ],

            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.translatedName,
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              item.originalName,
                              style: TextStyle(
                                color: Theme.of(context).disabledColor,
                                fontSize: 13,
                              ),
                            ),
                          ),
                          const SizedBox(width: 4),
                          GestureDetector(
                            onTap: () => _searchImage(item),
                            child: Icon(Icons.image_search_rounded, size: 14, color: Theme.of(context).disabledColor.withValues(alpha: 0.6)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '${item.currency}${item.price % 1 == 0 ? item.price.toStringAsFixed(0) : item.price.toStringAsFixed(1)}',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                      ),
                    ],
                  ),
                ),
                _QuantityControl(item: item),
              ],
            ),

          ],
        ),
      ),
    );
  }

  static Future<void> _searchImage(MenuItem item) async {
    final name = item.originalName.isNotEmpty ? item.originalName : item.translatedName;
    final query = Uri.encodeQueryComponent('$name food');
    final url = Uri.parse('https://www.google.com/search?q=$query&tbm=isch');
    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    }
  }

  void _showEditDialog(BuildContext context) {
    final provider = context.read<AppProvider>();
    final nameCtrl = TextEditingController(text: item.translatedName);
    final originalCtrl = TextEditingController(text: item.originalName);
    final priceCtrl = TextEditingController(text: item.price.toString());

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(AppLocalizations.of(context)!.editItem ?? 'Edit Item'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: InputDecoration(labelText: AppLocalizations.of(context)!.itemName ?? 'Name (Translated)'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: originalCtrl,
                decoration: InputDecoration(labelText: AppLocalizations.of(context)!.originalName ?? 'Name (Original)'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: priceCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(labelText: AppLocalizations.of(context)!.price ?? 'Price'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            onPressed: () { provider.removeMenuItem(item.id); Navigator.pop(ctx); },
            child: Text(AppLocalizations.of(context)!.delete ?? 'Delete'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(AppLocalizations.of(context)!.cancel ?? 'Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final newItem = item.copyWith(
                translatedName: nameCtrl.text,
                originalName: originalCtrl.text,
                price: double.tryParse(priceCtrl.text) ?? item.price,
              );
              provider.updateMenuItem(newItem);
              Navigator.pop(ctx);
            },
            child: Text(AppLocalizations.of(context)!.save ?? 'Save'),
          ),
        ],
      ),
    );
  }
}

class _QuantityControl extends StatelessWidget {
  final MenuItem item;
  const _QuantityControl({required this.item});

  @override
  Widget build(BuildContext context) {
    if (item.quantity == 0) {
      return IconButton.filled(
        style: IconButton.styleFrom(
          backgroundColor: AppColors.citrus500.withValues(alpha: 0.12),
          foregroundColor: AppColors.citrus500,
        ),
        icon: const Icon(Icons.add),
        onPressed: () => context.read<AppProvider>().updateQuantity(item.id, 1),
      );
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Theme.of(context).dividerColor.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _CircleBtn(
            icon: Icons.remove,
            color: Theme.of(context).cardColor,
            iconColor: Theme.of(context).iconTheme.color,
            onTap: () => context.read<AppProvider>().updateQuantity(item.id, -1),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Text('${item.quantity}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          ),
          _CircleBtn(
            icon: Icons.add,
            color: AppColors.citrus500,
            iconColor: Colors.white,
            onTap: () => context.read<AppProvider>().updateQuantity(item.id, 1),
          ),
        ],
      ),
    );
  }
}

class _CircleBtn extends StatelessWidget {
  final IconData icon;
  final Color color;
  final Color? iconColor;
  final VoidCallback onTap;

  const _CircleBtn({required this.icon, required this.color, this.iconColor, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        child: Icon(icon, color: iconColor, size: 18),
      ),
    );
  }
}
