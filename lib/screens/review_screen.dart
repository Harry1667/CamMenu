import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import 'waiter_screen.dart';
import '../providers/app_provider.dart';
import '../models/menu_item.dart';
import '../config/app_theme.dart';
import 'package:cam_menu/l10n/app_localizations.dart';
import 'paywall_screen.dart';

class ReviewScreen extends StatefulWidget {
  const ReviewScreen({super.key});

  @override
  State<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends State<ReviewScreen> {
  final GlobalKey _shareKey = GlobalKey();
  int _tipPercent = 0;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    final cart = provider.cart;
    final total = provider.totalAmount;
    final currency = provider.currency;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => provider.isViewingHistory
              ? provider.navigateTo(AppState.home)
              : provider.navigateTo(AppState.ordering),
        ),
        title: Text(
          provider.isViewingHistory
              ? AppLocalizations.of(context)!.orderDetails
              : AppLocalizations.of(context)!.reviewTitle,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            key: _shareKey,
            icon: const Icon(Icons.share_rounded),
            onPressed: () => _shareOrder(context, provider),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                 // Header
                 Padding(
                   padding: const EdgeInsets.fromLTRB(8, 0, 8, 16),
                   child: Text(
                     AppLocalizations.of(context)!.yourOrder ?? "Your Order",
                     style: Theme.of(context).textTheme.titleLarge?.copyWith(
                       fontWeight: FontWeight.bold,
                       color: Theme.of(context).textTheme.bodyLarge?.color, // Ensure visible color
                     ),
                   ),
                 ),

                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Theme.of(context).cardColor,
                    borderRadius: BorderRadius.circular(32),
                     boxShadow: [
                       BoxShadow(
                         color: Colors.black.withValues(alpha:0.05),
                         blurRadius: 20,
                         offset: const Offset(0, 10),
                       )
                    ],
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Container(width: 8, height: 8, decoration: BoxDecoration(color: Theme.of(context).iconTheme.color, shape: BoxShape.circle)),
                          const SizedBox(width: 8),
                          Text(
                            (provider.isViewingHistory
                                ? AppLocalizations.of(context)!.orderDetails
                                : AppLocalizations.of(context)!.reviewTitle).toUpperCase(),
                            style: const TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1.5, fontSize: 12),
                          ),
                        ],
                      ),
                      if (provider.restaurantName != null && provider.restaurantName!.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            const Icon(Icons.storefront_rounded, size: 16, color: AppColors.citrus500),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                provider.restaurantName!,
                                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 24),
                          ...cart.map((item) {
                            final converted = context.read<AppProvider>().convertPrice(item.price, item.currency);
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 24.0),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  // Quantity Badge
                                  Container(
                                    width: 32, height: 32,
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color: AppColors.sun100,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text('${item.quantity}x', style: const TextStyle(color: AppColors.citrus900, fontWeight: FontWeight.bold, fontSize: 12)),
                                  ),
                                  const SizedBox(width: 16),
                                  
                                  // Details
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(item.translatedName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                                        Row(
                                          children: [
                                            Expanded(child: Text(item.originalName, style: TextStyle(color: Theme.of(context).disabledColor, fontSize: 14))),
                                            IconButton(
                                              icon: Icon(Icons.volume_up, 
                                                size: 20, 
                                                color: provider.isPro ? AppColors.citrus500 : Colors.grey.withValues(alpha:0.5)
                                              ),
                                              padding: EdgeInsets.zero,
                                              constraints: const BoxConstraints(),
                                              onPressed: () {
                                                if (provider.isPro) {
                                                   context.read<AppProvider>().playTts(item);
                                                } else {
                                                   _showUpgradeDialog(context);
                                                }
                                              },
                                            ),
                                          ],
                                        ),
                                        // Converted Price Logic
                                        if (converted != null)
                                          GestureDetector(
                                            onTap: () {
                                               if (!provider.isPro) _showUpgradeDialog(context);
                                            },
                                            child: Container(
                                              padding: provider.isPro ? EdgeInsets.zero : const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                              decoration: provider.isPro ? null : BoxDecoration(
                                                color: Colors.grey.withValues(alpha:0.1),
                                                borderRadius: BorderRadius.circular(4),
                                              ),
                                              child: Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  Text(
                                                    provider.isPro 
                                                      ? '(~${context.read<AppProvider>().targetCurrency} ${(converted * item.quantity).toStringAsFixed(0)})'
                                                      : '(~${context.read<AppProvider>().targetCurrency} ???)',
                                                    style: TextStyle(
                                                      fontSize: 12, 
                                                      color: Colors.grey, 
                                                      fontWeight: FontWeight.bold,
                                                      decoration: provider.isPro ? null : TextDecoration.none
                                                    ),
                                                  ),
                                                  if (!provider.isPro) 
                                                     Padding(
                                                       padding: const EdgeInsets.only(left: 4.0),
                                                       child: Icon(Icons.lock, size: 10, color: Colors.grey),
                                                     )
                                                ],
                                              ),
                                            ),
                                          )
                                      ],
                                    ),
                                  ),
                                  
                                  // Price
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Text('$currency${(item.price * item.quantity).toStringAsFixed(0)}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                                    ],
                                  ),
                                ],
                              ),
                            );
                          }),
                          
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 24),
                            child: Divider(), 
                          ),
                          
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(AppLocalizations.of(context)!.total, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.grey)),
                              Builder(
                                builder: (context) {
                                  final converted = provider.convertPrice(total, currency);
                                  
                                    if (converted != null) {
                                      return Row(
                                        mainAxisSize: MainAxisSize.min,
                                        crossAxisAlignment: CrossAxisAlignment.baseline,
                                        textBaseline: TextBaseline.alphabetic,
                                        children: [
                                          Text(
                                            "$currency${total.toStringAsFixed(0)}", 
                                            style: TextStyle(
                                              fontSize: 20, 
                                              fontWeight: FontWeight.bold, 
                                              color: Theme.of(context).disabledColor,
                                            )
                                          ),
                                          Padding(
                                            padding: const EdgeInsets.symmetric(horizontal: 8.0),
                                            child: Text("=", style: TextStyle(fontSize: 20, color: Theme.of(context).disabledColor)),
                                          ),
                                          GestureDetector(
                                            onTap: () {
                                               if (!provider.isPro) _showUpgradeDialog(context);
                                            },
                                            child: Opacity(
                                              opacity: provider.isPro ? 1.0 : 0.5,
                                              child: Row(
                                                children: [
                                                  Text(
                                                    provider.isPro 
                                                      ? "${provider.targetCurrency}${converted.toStringAsFixed(0)}"
                                                      : "${provider.targetCurrency} ???", 
                                                    style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold)
                                                  ),
                                                  if (!provider.isPro)
                                                     const Padding(
                                                       padding: EdgeInsets.only(left: 8.0),
                                                       child: Icon(Icons.lock, size: 20, color: Colors.grey),
                                                     )
                                                ],
                                              ),
                                            ),
                                          ),
                                        ],
                                      );
                                    } else {
                                          return GestureDetector(
                                            onTap: () {
                                               if (!provider.isPro) _showUpgradeDialog(context);
                                            },
                                            child: Opacity(
                                              opacity: provider.isPro ? 1.0 : 0.5,
                                              child: Row(
                                                children: [
                                                  Text(
                                                    "$currency${total.toStringAsFixed(0)}", 
                                                    style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold)
                                                  ),
                                                  if (!provider.isPro)
                                                     const Padding(
                                                       padding: EdgeInsets.only(left: 8.0),
                                                       child: Icon(Icons.lock, size: 20, color: Colors.grey),
                                                     )
                                                ],
                                              ),
                                            ),
                                          );
                                  }
                                }
                              ),
                            ],
                          ),

                          // Tip calculator
                          const SizedBox(height: 16),
                          const Divider(),
                          const SizedBox(height: 12),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text('Tip', style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold)),
                              Row(
                                children: [0, 10, 15, 20].map((pct) {
                                  final isSelected = _tipPercent == pct;
                                  return Padding(
                                    padding: const EdgeInsets.only(left: 6),
                                    child: GestureDetector(
                                      onTap: () => setState(() => _tipPercent = pct),
                                      child: AnimatedContainer(
                                        duration: const Duration(milliseconds: 150),
                                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                        decoration: BoxDecoration(
                                          color: isSelected ? AppColors.citrus500 : Colors.transparent,
                                          borderRadius: BorderRadius.circular(20),
                                          border: Border.all(
                                            color: isSelected ? AppColors.citrus500 : Colors.grey.withValues(alpha: 0.3),
                                          ),
                                        ),
                                        child: Text(
                                          pct == 0 ? 'None' : '$pct%',
                                          style: TextStyle(
                                            color: isSelected ? Colors.white : null,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ),
                                    ),
                                  );
                                }).toList(),
                              ),
                            ],
                          ),
                          if (_tipPercent > 0) ...[
                            const SizedBox(height: 10),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text('Tip ($_tipPercent%)', style: TextStyle(fontSize: 13, color: Theme.of(context).disabledColor)),
                                Text('+$currency${(total * _tipPercent / 100).toStringAsFixed(0)}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text('Grand Total', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                                Text(
                                  '$currency${(total * (1 + _tipPercent / 100)).toStringAsFixed(0)}',
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 22, color: AppColors.citrus500),
                                ),
                              ],
                            ),
                          ],
                    ],
                  ),
                ),
              ],
            ),
          ),

          // --- Full Menu Section (Inside ListView) ---
          if (provider.isViewingHistory && provider.currentMenuItems.isNotEmpty) ...[
             const Padding(
               padding: EdgeInsets.symmetric(horizontal: 24, vertical: 8),
               child: Divider(),
             ),
             Padding(
               padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
               child: Text(
                 AppLocalizations.of(context)!.fullMenu ?? "Full Menu",
                 style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
               ),
             ),
             
             if (provider.isPro) 
                // [Pro User] Show Content
                 ...provider.currentMenuItems.map((item) => ListTile(
                   contentPadding: const EdgeInsets.symmetric(horizontal: 24),
                   title: Text(item.translatedName),
                   subtitle: Text(item.originalName),
                   trailing: Text("${item.currency}${item.price.toStringAsFixed(0)}"),
                   dense: true,
                 ))
             else
                // [Free User] Show Locked Card
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                  child: GestureDetector(
                    onTap: () => _showUpgradeDialog(context),
                    child: Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: Theme.of(context).cardColor,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.brandAccent, width: 2), // Changed to valid color
                      ),
                      child: Column(
                        children: [
                          const Icon(Icons.lock_outline, size: 48, color: Colors.grey),
                          const SizedBox(height: 16),
                          Text(
                            AppLocalizations.of(context)!.featureLocked,
                            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            AppLocalizations.of(context)!.unlockGlobalFeatures,
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Theme.of(context).disabledColor),
                          ),
                          const SizedBox(height: 16),
                          ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.citrus500, // Use primary color
                                foregroundColor: Colors.white,
                              ),
                              onPressed: () => _showUpgradeDialog(context), 
                              child: Text(AppLocalizations.of(context)!.unlock)
                          )
                        ],
                      ),
                    ),
                  ),
                ),

             const SizedBox(height: 24),
          ],
          



          Padding(
            padding: EdgeInsets.fromLTRB(24, 12, 24, MediaQuery.of(context).padding.bottom + 16),
            child: SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.citrus500,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                  elevation: 8,
                  shadowColor: AppColors.citrus500.withValues(alpha: 0.5),
                ),
                onPressed: () {
                  if (provider.isViewingHistory) {
                    provider.navigateTo(AppState.home);
                  } else {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => const WaiterScreen()),
                    );
                  }
                },
                child: Text(
                  provider.isViewingHistory
                      ? AppLocalizations.of(context)!.backToHome
                      : AppLocalizations.of(context)!.confirmShow,
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _shareOrder(BuildContext context, AppProvider provider) {
    final cart = provider.cart;
    final total = provider.totalAmount;
    final currency = provider.currency;

    final buf = StringBuffer();
    if (provider.restaurantName != null && provider.restaurantName!.isNotEmpty) {
      buf.writeln('🍴 ${provider.restaurantName}');
      buf.writeln();
    }
    for (final item in cart) {
      buf.writeln('${item.quantity}× ${item.translatedName}  $currency${(item.price * item.quantity).toStringAsFixed(0)}');
    }
    buf.writeln();
    buf.writeln('Total: $currency${total.toStringAsFixed(0)}');

    final RenderBox? box = _shareKey.currentContext?.findRenderObject() as RenderBox?;
    final Rect origin = box != null
        ? box.localToGlobal(Offset.zero) & box.size
        : Rect.fromLTWH(0, 0, 100, 50);
    Share.share(buf.toString().trim(), sharePositionOrigin: origin);
  }

  void _showUpgradeDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Row(
          children: [
            const Icon(Icons.lock, color: AppColors.citrus500),
            const SizedBox(width: 8),
            Text(AppLocalizations.of(context)!.featureLocked, style: const TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
        content: Text(AppLocalizations.of(context)!.unlockGlobalFeatures),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(AppLocalizations.of(context)!.cancel, style: const TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.citrus500,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            ),
            onPressed: () {
              Navigator.pop(context); // Close dialog
              Navigator.of(context).push(
                 MaterialPageRoute(builder: (_) => const PaywallScreen()),
              );
            },
            child: Text(AppLocalizations.of(context)!.unlock),
          ),
        ],
      ),
    );
  }
}
