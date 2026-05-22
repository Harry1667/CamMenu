import 'dart:convert'; // 用來解碼 Base64
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart'; // 如果沒有這個套件，可以用 flutter pub add intl 安裝，或先刪掉格式化日期的部分
import '../providers/app_provider.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:cam_menu/l10n/app_localizations.dart';
import '../services/database_service.dart';
import '../services/analytics_service.dart';
import 'paywall_screen.dart';
import '../config/app_theme.dart'; // [NEW]
import '../widgets/common/banner_ad_widget.dart';

import 'package:flutter/services.dart';

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final User? user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return const Scaffold(body: Center(child: Text("請先登入")));
    }

    AnalyticsService().logScreen('HistoryScreen');

    return Scaffold(
      appBar: AppBar(title: const Text("歷史紀錄")),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .collection('history')
            .orderBy('created_at', descending: true) // 依照時間，新的在上面
            .snapshots(),
        builder: (context, snapshot) {
          // 1. 檢查是否有錯誤
          if (snapshot.hasError) {
            return Center(child: Text("發生錯誤: ${snapshot.error}"));
          }

          // 2. 檢查是否正在載入
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          // 3. 檢查是否有資料
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(child: Text("目前還沒有任何掃描紀錄"));
          }

          final docs = snapshot.data!.docs;

          // 4. 顯示列表
          return ListView.builder(
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final data = docs[index].data() as Map<String, dynamic>;
              
              // 解析時間 (防止 created_at 還沒寫入時為 null)
              Timestamp? timestamp = data['created_at'] as Timestamp?;
              String dateStr = timestamp != null 
                  ? DateFormat('yyyy/MM/dd HH:mm').format(timestamp.toDate()) 
                  : "處理中...";

              // 解析圖片 (Base64 -> 圖片)
              Widget imageWidget;
              if (data['image_base64'] != null) {
                try {
                  // 🔥 關鍵：把亂碼變回圖片
                  imageWidget = Image.memory(
                    base64Decode(data['image_base64']),
                    width: 80,
                    height: 80,
                    fit: BoxFit.cover,
                  );
                } catch (e) {
                  imageWidget = const Icon(Icons.broken_image, size: 80);
                }
              } else if (data['image_url'] != null) {
                 imageWidget = Image.network(
                    data['image_url'],
                    width: 80, height: 80, fit: BoxFit.cover,
                    errorBuilder: (c, e, s) => const Icon(Icons.broken_image, size: 80),
                 );
              } else {
                imageWidget = const Icon(Icons.image_not_supported, size: 80);
              }

              return Dismissible(
                key: Key(docs[index].id),
                direction: DismissDirection.endToStart,
                background: Container(
                   alignment: Alignment.centerRight,
                   padding: const EdgeInsets.only(right: 20),
                   margin: const EdgeInsets.symmetric(vertical: 5),
                   color: Colors.red,
                   child: const Icon(Icons.delete, color: Colors.white, size: 30),
                ),
                confirmDismiss: (_) async {
                   HapticFeedback.selectionClick();
                   return await showDialog(
                     context: context,
                     builder: (ctx) => AlertDialog(
                       title: Text(AppLocalizations.of(context)!.deleteConfirm),
                       content: Text(AppLocalizations.of(context)!.deleteIrreversible),
                       actions: [
                         TextButton(
                           onPressed: () => Navigator.pop(ctx, false),
                           child: Text(AppLocalizations.of(context)!.cancel),
                         ),
                         TextButton(
                           onPressed: () => Navigator.pop(ctx, true),
                           child: Text(AppLocalizations.of(context)!.delete, style: const TextStyle(color: Colors.red)),
                         ),
                       ],
                     ),
                   );
                },
                onDismissed: (_) async {
                   final uid = FirebaseAuth.instance.currentUser?.uid;
                   if (uid != null) {
                      await DatabaseService().deleteScanRecord(uid, docs[index].id);
                      AnalyticsService().logHistoryItemDeleted();
                   }
                },
                child: Card(
                  margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  child: ListTile(
                    leading: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: imageWidget,
                    ),
                    title: Text(dateStr),
                    subtitle: Text(
                      "AI 模型: ${data['model_used'] ?? '未知'}",
                      style: const TextStyle(fontSize: 12),
                    ),
                    trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => HistoryDetailScreen(data: data, docId: docs[index].id),
                        ),
                      );
                    },
                  ),
                ),
              );
            },
          );
        },
      ),
          ),
          const SafeArea(top: false, child: BannerAdWidget()),
        ],
      ),
    );
  }
}

class HistoryDetailScreen extends StatelessWidget {
  final Map<String, dynamic> data;
  final String? docId; // [NEW] Document ID for deletion

  const HistoryDetailScreen({super.key, required this.data, this.docId});

  @override
  Widget build(BuildContext context) {
    // 解析資料
    List<dynamic> fullMenu = data['menu_items'] ?? [];
    List<dynamic> selectedItems = data['selected_items'] ?? [];
    bool hasOrder = selectedItems.isNotEmpty;

    // 還原圖片
    Widget imageWidget = const Icon(Icons.image_not_supported, size: 200);
    if (data['image_base64'] != null) {
      try {
        imageWidget = Image.memory(
          base64Decode(data['image_base64']),
          height: 250,
          width: double.infinity,
          fit: BoxFit.cover,
        );
      } catch (e) {
        imageWidget = const SizedBox(
            height: 250, 
            child: Center(child: Icon(Icons.broken_image, size: 50))
        );
      }
    } else if (data['image_url'] != null) {
       imageWidget = Image.network(
          data['image_url'],
          height: 250, width: double.infinity, fit: BoxFit.cover,
          errorBuilder: (c, e, s) => const SizedBox(height: 250, child: Center(child: Icon(Icons.broken_image, size: 50))),
       );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(AppLocalizations.of(context)!.orderDetails),
        centerTitle: true,
      ),
      body: Consumer<AppProvider>(
        builder: (context, provider, child) {
          final isPro = provider.isPro;
          // Calculate local total if available or use stored
          final storedTotal = data['total_price'] ?? 0.0;
          final currency = data['currency'] ?? '';

          return SingleChildScrollView(
             child: Column(
               crossAxisAlignment: CrossAxisAlignment.start,
               children: [
                 // 1. 當時的菜單圖片
                 GestureDetector(
                    onTap: () {
                      if (data['image_base64'] != null) {
                         _showFullImage(context, MemoryImage(base64Decode(data['image_base64'])));
                      } else if (data['image_url'] != null) {
                         _showFullImage(context, NetworkImage(data['image_url']));
                      }
                    },
                    child: imageWidget
                 ),
                 
                 // 2. Selected Items Section (Restyled)
                 Padding(
                   padding: const EdgeInsets.fromLTRB(24, 24, 24, 8),
                   child: Text(
                     AppLocalizations.of(context)!.yourOrder ?? "Your Order", // Fallback str
                     style: Theme.of(context).textTheme.titleLarge?.copyWith(
                       fontWeight: FontWeight.bold,
                     ),
                   ),
                 ),

                 if (hasOrder)
                   Container(
                     margin: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                     padding: const EdgeInsets.all(24),
                     decoration: BoxDecoration(
                       color: Theme.of(context).cardColor,
                       borderRadius: BorderRadius.circular(32),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.05),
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
                               AppLocalizations.of(context)!.orderDetails.toUpperCase(), 
                               style: const TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1.5, fontSize: 12)
                             ),
                           ],
                         ),
                         const SizedBox(height: 24),
                         
                         // Items List
                         ...selectedItems.map((item) {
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
                                     child: Text('${item['quantity']}x', style: const TextStyle(color: AppColors.citrus900, fontWeight: FontWeight.bold, fontSize: 12)),
                                   ),
                                   const SizedBox(width: 16),
                                   
                                   // Details
                                   Expanded(
                                     child: Column(
                                       crossAxisAlignment: CrossAxisAlignment.start,
                                       children: [
                                         Text(item['translatedName'] ?? '', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                                         Text(item['originalName'] ?? '', style: TextStyle(color: Theme.of(context).disabledColor, fontSize: 14)),
                                         
                                         // Mock conversion (since historical rates might differ, we just show locked/unlocked based on current Pro status for consistency)
                                         // Or just hide it for history to keep it simple as user asked for "Visual Match" mainly.
                                         // User's screenshot shows "(~TWD ???)" locked.
                                         GestureDetector(
                                            onTap: () {
                                               if (!provider.isPro) _showUpgradeDialog(context);
                                            },
                                            child: Container(
                                              margin: const EdgeInsets.only(top: 4),
                                              padding: provider.isPro ? EdgeInsets.zero : const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                              decoration: provider.isPro ? null : BoxDecoration(
                                                color: Colors.grey.withOpacity(0.1),
                                                borderRadius: BorderRadius.circular(4),
                                              ),
                                              child: Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  Text(
                                                    provider.isPro 
                                                      ? '(~${provider.targetCurrency} ?)' // We don't have historical rates stored easily per item, so maybe just ? or calculate live if possible. 
                                                      // Actually let's just mimic the locking behavior visual.
                                                      : '(~${provider.targetCurrency} ???)',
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
                                   Flexible(
                                     child: Text(
                                       '$currency${item['price']}',
                                       style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                                       textAlign: TextAlign.end,
                                       maxLines: 1,
                                       overflow: TextOverflow.ellipsis,
                                     ),
                                   ),
                                 ],
                               ),
                            );
                         }),

                         const Padding(
                            padding: EdgeInsets.symmetric(vertical: 24),
                            child: Divider(), 
                         ),
                         
                         // Total
                         Row(
                           mainAxisAlignment: MainAxisAlignment.spaceBetween,
                           children: [
                             Text(AppLocalizations.of(context)!.total, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.grey)),
                             Row(
                               children: [
                                  Text("$currency$storedTotal", style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                                  const SizedBox(width: 8),
                                  Text("=", style: TextStyle(color: Theme.of(context).disabledColor, fontSize: 20)),
                                  const SizedBox(width: 8),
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
                                              ? "${provider.targetCurrency} ?" // Live conversion would need rate lookup
                                              : "${provider.targetCurrency} ???",
                                            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)
                                          ),
                                          if (!provider.isPro)
                                             const Padding(
                                               padding: EdgeInsets.only(left: 8.0),
                                               child: Icon(Icons.lock, size: 16, color: Colors.grey),
                                             )
                                        ],
                                      ),
                                    ),
                                  ),
                               ],
                             )
                           ],
                         )
                       ],
                     ),
                   )
                 else
                   const Padding(
                     padding: EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                     child: Text("此紀錄僅為掃描，未進行點餐", style: TextStyle(color: Colors.grey)),
                   ),

                 const Divider(height: 40),

                 const Padding(
                   padding: EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                   child: Text("完整掃描菜單 (Full Menu)", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                 ),

                 if (isPro)
                   ...fullMenu.map((item) => ListTile(
                     contentPadding: const EdgeInsets.symmetric(horizontal: 24), // Match padding
                     title: Text(item['translatedName'] ?? ''),
                     subtitle: Text(item['originalName'] ?? ''),
                     trailing: Text("${item['price']}"),
                     dense: true, 
                   ))
                 else
                   Container(
                     margin: const EdgeInsets.all(24),
                     padding: const EdgeInsets.all(24),
                     decoration: BoxDecoration(
                       color: Theme.of(context).cardColor,
                       borderRadius: BorderRadius.circular(16),
                       border: Border.all(color: Colors.amber.withOpacity(0.5)),
                     ),
                     child: Column(
                       children: [
                         const Icon(Icons.lock, color: Colors.amber, size: 48),
                         const SizedBox(height: 16),
                         const Text(
                           "完整原始菜單僅限通行證會員查看",
                           style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                           textAlign: TextAlign.center,
                         ),
                         const SizedBox(height: 8),
                         const Text(
                           "升級以解鎖並保存每次掃描的完整菜單識別結果。",
                           style: TextStyle(color: Colors.grey),
                           textAlign: TextAlign.center,
                         ),
                         const SizedBox(height: 16),
                         ElevatedButton(
                           style: ElevatedButton.styleFrom(
                             backgroundColor: Colors.amber,
                             foregroundColor: Colors.black,
                           ),
                           onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(builder: (context) => const PaywallScreen()),
                              );
                           }, 
                           child: const Text("解鎖完整菜單"),
                         )
                       ],
                     ),
                   ),
                
                 const SizedBox(height: 40),

                 // Delete Button
                 if (docId != null)
                   Padding(
                     padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 20),
                     child: SizedBox(
                       width: double.infinity,
                       height: 50,
                       child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.red,
                            side: const BorderSide(color: Colors.red),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          icon: const Icon(Icons.delete),
                          label: Text(AppLocalizations.of(context)!.deleteRecord),
                          onPressed: () {
                             showDialog(
                               context: context,
                               builder: (context) => AlertDialog(
                                 title: Text(AppLocalizations.of(context)!.deleteConfirm),
                                 content: Text(AppLocalizations.of(context)!.deleteIrreversible),
                                 actions: [
                                   TextButton(
                                     onPressed: () => Navigator.pop(context),
                                     child: Text(AppLocalizations.of(context)!.cancel),
                                   ),
                                   TextButton(
                                     onPressed: () async {
                                       Navigator.pop(context); // Close dialog
                                       final uid = FirebaseAuth.instance.currentUser?.uid;
                                       if (uid != null) {
                                          await DatabaseService().deleteScanRecord(uid, docId!);
                                          AnalyticsService().logHistoryItemDeleted();
                                          if (context.mounted) {
                                             Navigator.pop(context); // Close detail screen
                                             ScaffoldMessenger.of(context).showSnackBar(
                                                SnackBar(content: Text(AppLocalizations.of(context)!.itemDeleted)),
                                             );
                                          }
                                       }
                                     },
                                     child: Text(AppLocalizations.of(context)!.delete, style: const TextStyle(color: Colors.red)),
                                   ),
                                 ],
                               ),
                             );
                          },
                       ),
                     ),
                   ),
                 const SizedBox(height: 40),
               ],
             ),
          );
        }
      ),
    );
  }

  void _showUpgradeDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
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
            onPressed: () => Navigator.pop(ctx),
            child: Text(AppLocalizations.of(context)!.cancel, style: const TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.citrus500,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            ),
            onPressed: () {
              Navigator.pop(ctx); 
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
  void _showFullImage(BuildContext context, ImageProvider imageProvider) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(
            backgroundColor: Colors.black,
            iconTheme: const IconThemeData(color: Colors.white),
            elevation: 0,
          ),
          body: Center(
            child: InteractiveViewer(
              panEnabled: true,
              boundaryMargin: const EdgeInsets.all(20),
              minScale: 0.5,
              maxScale: 4,
              child: Image(
                image: imageProvider,
                fit: BoxFit.contain,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
