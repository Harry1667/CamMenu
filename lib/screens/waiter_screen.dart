
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';
import '../config/app_theme.dart';
import 'package:cam_menu/l10n/app_localizations.dart';
import 'paywall_screen.dart';

class WaiterScreen extends StatelessWidget {
  const WaiterScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    final cart = provider.cart; 
    
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(24, 60, 24, 24),
            decoration: const BoxDecoration(
              color: AppColors.citrus500,
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
              boxShadow: [BoxShadow(blurRadius: 20, color: Colors.orangeAccent)],
            ),
            child: Column(
              children: [
                Text(AppLocalizations.of(context)!.waiterView, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 24, letterSpacing: 2)),
                const SizedBox(height: 8),
                Text(AppLocalizations.of(context)!.showStaff, style: TextStyle(color: Colors.white.withOpacity(0.9), fontSize: 16, fontWeight: FontWeight.w500)),
              ],
            ),
          ),
          
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.all(24),
              itemCount: cart.length,
              separatorBuilder: (c, i) => const SizedBox(height: 16),
              itemBuilder: (context, index) {
                final item = cart[index];
                return Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Theme.of(context).cardColor,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: Theme.of(context).dividerColor, width: 2),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 64, height: 64,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: Theme.of(context).textTheme.bodyMedium?.color, // Inverse bg roughly
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Text(
                          '${item.quantity}',
                          style: TextStyle(
                            color: Theme.of(context).scaffoldBackgroundColor,
                            fontSize: 32,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(width: 20),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    item.originalName,
                                    style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900, height: 1.0),
                                  ),
                                ),
                                IconButton(
                                  icon: Icon(Icons.volume_up, 
                                    color: provider.isPro ? AppColors.citrus500 : Colors.grey.withOpacity(0.5)
                                  ),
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
                            const SizedBox(height: 4),
                            Text(
                              item.translatedName,
                              style: TextStyle(fontSize: 16, color: Theme.of(context).disabledColor, fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          
          // Images Section (Supports both File and Memory)
          if (provider.currentImagePaths.isNotEmpty || provider.currentImageBytes.isNotEmpty)
            Container(
              height: 120,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: provider.currentImagePaths.isNotEmpty 
                    ? provider.currentImagePaths.length 
                    : provider.currentImageBytes.length,
                separatorBuilder: (c, i) => const SizedBox(width: 12),
                itemBuilder: (context, index) {
                  ImageProvider imageProvider;
                  if (provider.currentImagePaths.isNotEmpty) {
                    imageProvider = FileImage(File(provider.currentImagePaths[index]));
                  } else {
                    imageProvider = MemoryImage(provider.currentImageBytes[index]);
                  }

                  return GestureDetector(
                    onTap: () {
                      showDialog(
                        context: context,
                        builder: (_) => Dialog(
                          child: InteractiveViewer(
                            child: Image(image: imageProvider),
                          ),
                        ),
                      );
                    },
                    child: Container(
                      width: 100,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Theme.of(context).dividerColor, width: 2),
                        image: DecorationImage(
                          image: imageProvider,
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Theme.of(context).scaffoldBackgroundColor,
              border: Border(top: BorderSide(color: Theme.of(context).dividerColor)),
            ),
            child: SizedBox(
              width: double.infinity,
              height: 64,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.citrus500,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                  elevation: 4,
                ),
                onPressed: () {
                   provider.finalizeOrder(); 
                   Navigator.of(context).pop(); // Close WaiterScreen to reveal Home
                },
                child: Text(AppLocalizations.of(context)!.doneClose, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              ),
            ),
          ),
        ],
      ),
    );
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
