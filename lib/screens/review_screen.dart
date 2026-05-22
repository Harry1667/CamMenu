import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import 'waiter_screen.dart';
import '../providers/app_provider.dart';
import '../models/menu_item.dart';
import '../config/app_theme.dart';
import 'package:cam_menu/l10n/app_localizations.dart';
import '../services/analytics_service.dart';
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
  void initState() {
    super.initState();
    AnalyticsService().logScreen('ReviewScreen');
  }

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
                                              icon: const Icon(Icons.volume_up,
                                                size: 20,
                                                color: AppColors.citrus500,
                                              ),
                                              padding: EdgeInsets.zero,
                                              constraints: const BoxConstraints(),
                                              onPressed: () {
                                                context.read<AppProvider>().playTts(item);
                                              },
                                            ),
                                          ],
                                        ),
                                        // Per-item converted price (Pro only, no lock UI for free users)
                                        if (converted != null && provider.isPro)
                                          Text(
                                            '(~${context.read<AppProvider>().targetCurrency} ${(converted * item.quantity).toStringAsFixed(0)})',
                                            style: const TextStyle(fontSize: 12, color: Colors.grey, fontWeight: FontWeight.bold),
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
                                          ),
                                        ),
                                        Padding(
                                          padding: const EdgeInsets.symmetric(horizontal: 8.0),
                                          child: Text("=", style: TextStyle(fontSize: 20, color: Theme.of(context).disabledColor)),
                                        ),
                                        Text(
                                          "${provider.targetCurrency}${converted.toStringAsFixed(0)}",
                                          style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
                                        ),
                                      ],
                                    );
                                  } else {
                                    return Text(
                                      "$currency${total.toStringAsFixed(0)}",
                                      style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold),
                                    );
                                  }
                                },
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
                              Text(AppLocalizations.of(context)!.tip, style: const TextStyle(color: Colors.grey, fontWeight: FontWeight.bold)),
                              Flexible(
                                child: SingleChildScrollView(
                                  scrollDirection: Axis.horizontal,
                                  reverse: true,
                                  child: Row(
                                    children: [
                                      ...[0, 10, 15, 20].map((pct) {
                                        final isSelected = _tipPercent == pct;
                                        return _tipChip(
                                          label: pct == 0 ? AppLocalizations.of(context)!.tipNone : '$pct%',
                                          isSelected: isSelected,
                                          onTap: () => setState(() => _tipPercent = pct),
                                        );
                                      }),
                                      // Custom tip
                                      _tipChip(
                                        label: ![0, 10, 15, 20].contains(_tipPercent)
                                            ? '$_tipPercent%'
                                            : AppLocalizations.of(context)!.tipCustom,
                                        isSelected: ![0, 10, 15, 20].contains(_tipPercent),
                                        onTap: () => _showCustomTipDialog(context),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (_tipPercent > 0) ...[
                            const SizedBox(height: 10),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(AppLocalizations.of(context)!.tipAmount(_tipPercent), style: TextStyle(fontSize: 13, color: Theme.of(context).disabledColor)),
                                Text('+$currency${(total * _tipPercent / 100).toStringAsFixed(0)}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Flexible(child: Text(AppLocalizations.of(context)!.grandTotal, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15), overflow: TextOverflow.ellipsis)),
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

  Widget _tipChip({required String label, required bool isSelected, required VoidCallback onTap}) {
    return Padding(
      padding: const EdgeInsets.only(left: 6),
      child: GestureDetector(
        onTap: onTap,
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
            label,
            style: TextStyle(
              color: isSelected ? Colors.white : null,
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _showCustomTipDialog(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;
    final ctrl = TextEditingController(
      text: ![0, 10, 15, 20].contains(_tipPercent) ? _tipPercent.toString() : '',
    );
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(l10n.tipCustomDialogTitle),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: false),
          decoration: const InputDecoration(
            suffixText: '%',
            hintText: '0–100',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(l10n.cancel),
          ),
          TextButton(
            onPressed: () {
              final v = int.tryParse(ctrl.text.trim());
              if (v != null && v >= 0 && v <= 100) {
                setState(() => _tipPercent = v);
              }
              Navigator.pop(ctx);
            },
            child: Text(l10n.save),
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
