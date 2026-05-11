
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';
import '../models/menu_item.dart';
import '../config/app_theme.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:cam_menu/l10n/app_localizations.dart';

import 'package:in_app_review/in_app_review.dart';
import '../services/storage_service.dart';

import 'package:flutter/services.dart';
import '../services/analytics_service.dart'; // 📊 Analytics

class OrderingScreen extends StatefulWidget {
  const OrderingScreen({super.key});

  @override
  State<OrderingScreen> createState() => _OrderingScreenState();
}

class _OrderingScreenState extends State<OrderingScreen> {
  final StorageService _storage = StorageService();

  @override
  void initState() {
    super.initState();
    AnalyticsService().logScreen('OrderingScreen'); // 📊 頁面追蹤
    HapticFeedback.lightImpact();
    _checkReview();
  }

  Future<void> _checkReview() async {
    // Wait a bit so the user sees the menu first (UX)
    await Future.delayed(const Duration(seconds: 2));
    
    final count = await _storage.incrementSuccessCount();
    print("Success Count: $count"); // Debug

    if (count == 3 || count == 10) {
      final InAppReview inAppReview = InAppReview.instance;
      if (await inAppReview.isAvailable()) {
        inAppReview.requestReview();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    final menuItems = provider.currentMenuItems;
    final cart = provider.cart;
    final total = provider.totalAmount;
    final currency = provider.currency;

    // Grouping
    final Map<String, List<MenuItem>> groupedItems = {};
    for (var item in menuItems) {
      final cat = item.category.isEmpty ? 'Main' : item.category;
      groupedItems.putIfAbsent(cat, () => []).add(item);
    }
    final categories = groupedItems.keys.toList();

    return Scaffold(
      body: Stack(
        children: [
          CustomScrollView(
            slivers: [
              // Header
              SliverAppBar(
                floating: true,
                pinned: true,
                elevation: 0,
                backgroundColor: Theme.of(context).scaffoldBackgroundColor.withOpacity(0.9),
                leading: IconButton(
                  icon: const Icon(Icons.arrow_back_ios_new_rounded),
                  onPressed: () => provider.resetToHome(),
                ),
                title: Text(
                  AppLocalizations.of(context)!.orderingTitle,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                centerTitle: true,
              ),

              // Grouped List
              SliverPadding(
                padding: const EdgeInsets.only(bottom: 120),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final category = categories[index];
                      final items = groupedItems[category]!;
                      
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Category Header
                          Padding(
                            padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [AppColors.citrus500, AppColors.sun500],
                                ),
                                borderRadius: BorderRadius.circular(20),
                                boxShadow: [
                                  BoxShadow(
                                    color: AppColors.citrus500.withOpacity(0.3),
                                    blurRadius: 8,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: Text(
                                category,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                ),
                              ),
                            ),
                          ),
                          
                          // Items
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

          // Checkout Bar
          if (cart.isNotEmpty)
            Positioned(
              bottom: 30,
              left: 20,
              right: 20,
              child: GestureDetector(
                onTap: () => provider.navigateTo(AppState.review),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                  decoration: BoxDecoration(
                    color: Theme.of(context).textTheme.displayLarge!.color, // Inverse
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                       BoxShadow(
                         color: Colors.black.withOpacity(0.2),
                         blurRadius: 20,
                         offset: const Offset(0, 10),
                       )
                    ],
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: const BoxDecoration(
                          color: AppColors.citrus500,
                          shape: BoxShape.circle,
                        ),
                        child: Center(
                          child: Text(
                            '${cart.fold(0, (sum, i) => sum + i.quantity)}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            AppLocalizations.of(context)!.total.toUpperCase(),
                            style: TextStyle(
                              color: Theme.of(context).scaffoldBackgroundColor.withOpacity(0.6),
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
                          ),
                        ],
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                        decoration: BoxDecoration(
                          color: Theme.of(context).scaffoldBackgroundColor,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Text(
                          AppLocalizations.of(context)!.reviewOrder(cart.fold<int>(0, (sum, i) => sum + i.quantity)),
                          style: TextStyle(
                            color: Theme.of(context).textTheme.displayLarge!.color,
                            fontWeight: FontWeight.bold,
                          ),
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

class _MenuItemCard extends StatelessWidget {
  final MenuItem item;
  const _MenuItemCard({required this.item});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onLongPress: () => _showEditDialog(context),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: Theme.of(context).dividerColor.withOpacity(0.5)),
          boxShadow: [
             if (Theme.of(context).brightness == Brightness.light)
               BoxShadow(
                 color: Colors.black.withOpacity(0.03),
                 blurRadius: 10,
                 offset: const Offset(0, 4),
               )
          ],
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.translatedName,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                  ),
                  Text(
                    item.originalName,
                    style: TextStyle(
                      color: Theme.of(context).disabledColor,
                      fontWeight: FontWeight.w500,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${item.currency}${item.price}',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 20),
                  ),
                ],
              ),
            ),
            
            item.quantity == 0
            ? IconButton.filled(
                style: IconButton.styleFrom(
                  backgroundColor: Theme.of(context).secondaryHeaderColor.withOpacity(0.1),
                  foregroundColor: AppColors.citrus600,
                ),
                icon: const Icon(Icons.add),
                onPressed: () => context.read<AppProvider>().updateQuantity(item.id, 1),
              )
            : Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: Theme.of(context).dividerColor.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(30),
                ),
                child: Row(
                  children: [
                     GestureDetector(
                       onTap: () => context.read<AppProvider>().updateQuantity(item.id, -1),
                       child: Container(
                         width: 36, height: 36,
                         decoration: BoxDecoration(
                           color: Theme.of(context).cardColor,
                           shape: BoxShape.circle,
                         ),
                         child: Icon(Icons.remove, color: Theme.of(context).iconTheme.color, size: 20),
                       ),
                     ),
                     Padding(
                       padding: const EdgeInsets.symmetric(horizontal: 12.0),
                       child: Text('${item.quantity}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                     ),
                     GestureDetector(
                       onTap: () => context.read<AppProvider>().updateQuantity(item.id, 1),
                       child: Container(
                         width: 36, height: 36,
                         decoration: const BoxDecoration(
                           color: AppColors.citrus500,
                           shape: BoxShape.circle,
                         ),
                         child: const Icon(Icons.add, color: Colors.white, size: 20),
                       ),
                     ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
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
          // Delete Button
          TextButton(
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            onPressed: () {
              provider.removeMenuItem(item.id);
              Navigator.pop(ctx);
            },
            child: Text(AppLocalizations.of(context)!.delete ?? 'Delete'),
          ),
          // Cancel
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(AppLocalizations.of(context)!.cancel ?? 'Cancel'),
          ),
          // Save
          FilledButton(
            onPressed: () {
              final newPrice = double.tryParse(priceCtrl.text) ?? item.price;
              final newItem = item.copyWith(
                translatedName: nameCtrl.text,
                originalName: originalCtrl.text,
                price: newPrice,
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
