import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart'; // 🐛 Crashlytics 測試
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cloud_firestore/cloud_firestore.dart'; // 💰 成本查詢

import '../providers/app_provider.dart';
import '../services/ad_service.dart';
import '../services/config_service.dart';

/// 🛠️ 開發者模式頁面 — 僅供內部測試使用
class DeveloperScreen extends StatefulWidget {
  const DeveloperScreen({super.key});

  @override
  State<DeveloperScreen> createState() => _DeveloperScreenState();
}

class _DeveloperScreenState extends State<DeveloperScreen> {
  bool _isAdLoading = false;

  // ──────────────────────────────────────────────
  // Helper: 顯示底部通知 Snackbar
  // ──────────────────────────────────────────────
  void _showSnack(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: isError ? Colors.red.shade700 : Colors.green.shade700,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  // ──────────────────────────────────────────────
  // 訂閱模擬
  // ──────────────────────────────────────────────
  Future<void> _subscribe(int days, String type, String label) async {
    print('🛠️ [Dev] 模擬訂閱: $label ($days 天)');
    await context.read<AppProvider>().debugSetPro(days, type: type);
    _showSnack('✅ 已啟用：$label');
  }

  Future<void> _expireAll() async {
    print('🛠️ [Dev] 模擬所有通行證過期');
    await context.read<AppProvider>().debugExpirePro(type: 'daily');
    await context.read<AppProvider>().debugExpirePro(type: 'weekly');
    await context.read<AppProvider>().debugExpirePro(type: 'monthly');
    _showSnack('⏰ 所有通行證已設為過期');
  }

  // ──────────────────────────────────────────────
  // AI 使用次數控制
  // ──────────────────────────────────────────────
  Future<void> _setUsage(int count) async {
    print('🛠️ [Dev] 設定 AI 使用次數為 $count');
    await context.read<AppProvider>().debugSetDailyUsage(count);
    _showSnack('📊 AI 使用次數已設為 $count');
  }

  // ──────────────────────────────────────────────
  // 廣告測試
  // ──────────────────────────────────────────────
  Future<void> _showAd() async {
    print('🛠️ [Dev] 強制觸發廣告');
    setState(() => _isAdLoading = true);
    try {
      await AdService().showInterstitial();
      _showSnack('📺 廣告觸發成功');
    } catch (e) {
      _showSnack('❌ 廣告載入失敗: $e', isError: true);
    } finally {
      if (mounted) setState(() => _isAdLoading = false);
    }
  }

  // ──────────────────────────────────────────────
  // 複製 UID
  // ──────────────────────────────────────────────
  void _copyUid() {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '未登入';
    print('🛠️ [Dev] 複製 UID: $uid');
    Clipboard.setData(ClipboardData(text: uid));
    _showSnack('📋 已複製 UID');
  }

  // ──────────────────────────────────────────────
  // 重置教學畫面
  // ──────────────────────────────────────────────
  Future<void> _resetOnboarding() async {
    print('🛠️ [Dev] 重置教學畫面');
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('hasSeenOnboarding');
    await prefs.remove('has_seen_tutorial');
    _showSnack('🔄 教學畫面已重置，重啟 App 後生效');
  }

  // ──────────────────────────────────────────────
  // 🐛 Crashlytics 測試
  // ──────────────────────────────────────────────
  void _triggerCrash() {
    print('🔥 [Dev] 強制觸發 Crashlytics Crash');
    FirebaseCrashlytics.instance.crash();
  }

  // ──────────────────────────────────────────────
  // 建構 UI
  // ──────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '未登入';
    final aiModel = ConfigService().geminiModel;

    return Scaffold(
      backgroundColor: const Color(0xFF1A1A2E), // 深色背景強調開發感
      appBar: AppBar(
        backgroundColor: const Color(0xFF1A1A2E),
        foregroundColor: Colors.orange,
        title: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.construction, color: Colors.orange, size: 20),
            SizedBox(width: 8),
            Text(
              '開發者模式',
              style: TextStyle(color: Colors.orange, fontWeight: FontWeight.bold),
            ),
          ],
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ── 1. 即時狀態卡片 ──
            _buildStatusCard(provider, uid, aiModel),
            const SizedBox(height: 20),

            // ── 2. 訂閱模擬 ──
            _buildSectionTitle('💎 訂閱模擬', Colors.blue),
            _buildActionCard([
              _buildActionTile(
                icon: Icons.calendar_view_day,
                color: Colors.lightBlue,
                label: '訂閱 1 日通行證',
                onTap: () => _subscribe(1, 'daily', '1 日通行證'),
              ),
              const Divider(height: 1, indent: 56),
              _buildActionTile(
                icon: Icons.date_range,
                color: Colors.blue,
                label: '訂閱 1 週通行證',
                onTap: () => _subscribe(7, 'weekly', '1 週通行證'),
              ),
              const Divider(height: 1, indent: 56),
              _buildActionTile(
                icon: Icons.calendar_month,
                color: Colors.indigo,
                label: '訂閱 1 月通行證',
                onTap: () => _subscribe(30, 'monthly', '1 月通行證'),
              ),
            ]),
            const SizedBox(height: 12),

            // ── 3. 過期模擬 ──
            _buildSectionTitle('⌛ 過期模擬', Colors.red),
            _buildActionCard([
              _buildActionTile(
                icon: Icons.timer_off,
                color: Colors.red,
                label: '所有通行證立即過期',
                subtitle: '模擬訂閱到期場景',
                onTap: _expireAll,
              ),
            ]),
            const SizedBox(height: 12),

            // ── 4. AI 使用次數控制 ──
            _buildSectionTitle('📊 AI 使用次數', Colors.green),
            _buildActionCard([
              _buildActionTile(
                icon: Icons.looks_one,
                color: Colors.orange,
                label: 'AI 使用次數設為 1',
                subtitle: '測試免費額度即將用完',
                onTap: () => _setUsage(1),
              ),
              const Divider(height: 1, indent: 56),
              _buildActionTile(
                icon: Icons.exposure_zero,
                color: Colors.green,
                label: 'AI 使用次數設為 0',
                subtitle: '重置為可使用狀態',
                onTap: () => _setUsage(0),
              ),
            ]),
            const SizedBox(height: 12),

            // ── 5. 廣告測試 ──
            _buildSectionTitle('📺 廣告測試', Colors.purple),
            _buildActionCard([
              _buildActionTile(
                icon: Icons.play_circle_outline,
                color: Colors.purple,
                label: '觀看一次廣告',
                subtitle: _isAdLoading ? '載入中...' : '強制觸發插頁廣告',
                trailing: _isAdLoading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.purple),
                      )
                    : null,
                onTap: _isAdLoading ? null : _showAd,
              ),
            ]),
            const SizedBox(height: 12),

            // ── 6. 其他工具 ──
            _buildSectionTitle('🔧 其他工具', Colors.grey),
            _buildActionCard([
              _buildActionTile(
                icon: Icons.copy,
                color: Colors.teal,
                label: '複製用戶 UID',
                subtitle: uid.length > 20
                    ? '${uid.substring(0, 8)}...${uid.substring(uid.length - 4)}'
                    : uid,
                onTap: _copyUid,
              ),
              const Divider(height: 1, indent: 56),
              _buildActionTile(
                icon: Icons.restart_alt,
                color: Colors.amber,
                label: '重置教學畫面',
                subtitle: '重啟後從 Onboarding 開始',
                onTap: _resetOnboarding,
              ),
            ]),
            const SizedBox(height: 12),

            // ── 7. 📡 遠端配置 ──
            _buildSectionTitle('📡 遠端配置', Colors.cyan),
            _buildRemoteConfigCard(),
            const SizedBox(height: 12),

            // ── 8. 💰 本月總成本摘要 ──
            _buildSectionTitle('💰 本月成本排行', Colors.amber),
            _buildMonthlySummaryCard(),
            const SizedBox(height: 8),
            _buildUsageLeaderboard(),
            const SizedBox(height: 12),

            // ── 9. 👥 用戶概覽 ──
            _buildSectionTitle('👥 用戶概覽', Colors.teal),
            _buildUserOverviewCard(),
            const SizedBox(height: 12),

            // ── 10. 🐛 Crashlytics ──
            _buildSectionTitle('🐛 Crash 測試', Colors.red),
            _buildActionCard([
              _buildActionTile(
                icon: Icons.bug_report,
                color: Colors.red,
                label: '強制觸發 Crash',
                subtitle: '確認 Crashlytics 有正確捕捉',
                onTap: () {
                  showDialog(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      title: const Text('⚠️ 確認觸發 Crash?'),
                      content: const Text('App 將立即崩潰，Crashlytics 會記錄這次崩潰。'),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(ctx),
                          child: const Text('取消'),
                        ),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                          onPressed: () { Navigator.pop(ctx); _triggerCrash(); },
                          child: const Text('確定觸發', style: TextStyle(color: Colors.white)),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ]),
            const SizedBox(height: 12),

            // ── 警告文字 ──
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.red.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.red.withOpacity(0.3)),
              ),
              child: const Row(
                children: [
                  Icon(Icons.warning_amber_rounded, color: Colors.red, size: 16),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '以上功能僅供開發測試使用，請勿在正式環境操作。',
                      style: TextStyle(color: Colors.red, fontSize: 11),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // ── 關閉開發者模式 ──
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.red.shade300,
                  side: BorderSide(color: Colors.red.shade300.withOpacity(0.5)),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                icon: const Icon(Icons.lock_outline, size: 18),
                label: const Text('關閉開發者模式', style: TextStyle(fontWeight: FontWeight.bold)),
                onPressed: () async {
                  print('🔒 [Dev] 關閉開發者模式');
                  final prefs = await SharedPreferences.getInstance();
                  await prefs.setBool('dev_mode_enabled', false);
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('🔒 開發者模式已關閉，下次需重新輸入密碼'),
                        backgroundColor: Colors.red,
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                    // 延遲後關閉頁面
                    await Future.delayed(const Duration(milliseconds: 1500));
                    if (mounted) Navigator.of(context).pop();
                  }
                },
              ),
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  // ──────────────────────────────────────────────
  // 📡 遠端配置
  // ──────────────────────────────────────────────
  Widget _buildRemoteConfigCard() {
    final config = ConfigService();
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF16213E),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          _buildInfoRow('當前 AI 模型', config.geminiModel),
          const Divider(color: Colors.white10, height: 24),
          _buildInfoRow('免費額度上限', '${config.freeDailyLimit} 次/日'),
          const Divider(color: Colors.white10, height: 24),
          _buildInfoRow('強制更新版本', config.forceUpdateVersion.isEmpty ? '無' : config.forceUpdateVersion),
        ],
      ),
    );
  }

  // ──────────────────────────────────────────────
  // 💰 本月總成本摘要
  // ──────────────────────────────────────────────
  Widget _buildMonthlySummaryCard() {
    final monthKey = DateTime.now().toIso8601String().substring(0, 7);
    return FutureBuilder<QuerySnapshot>(
      future: FirebaseFirestore.instance
          .collectionGroup('usage')
          .where('month', isEqualTo: monthKey)
          .get(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator(strokeWidth: 2));
        }
        if (snapshot.hasError) {
          return Text('讀取失敗: ${snapshot.error}', style: const TextStyle(color: Colors.red));
        }

        double totalCost = 0.0;
        int totalScans = 0;
        int totalTokens = 0;

        for (var doc in snapshot.data?.docs ?? []) {
          final data = doc.data() as Map<String, dynamic>;
          totalCost += (data['cost_usd'] ?? 0.0) as num;
          totalScans += ((data['scan_count'] ?? 0) as num).toInt();
          totalTokens += ((data['input_tokens'] ?? 0) as num).toInt() + ((data['output_tokens'] ?? 0) as num).toInt();
        }

        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFF16213E),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildSummaryStat('總花費', '\$${totalCost.toStringAsFixed(4)}', Colors.amber),
              _buildSummaryStat('總掃描', '$totalScans 次', Colors.blue),
              _buildSummaryStat('總 Token', '${(totalTokens / 1000).toStringAsFixed(1)}k', Colors.green),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSummaryStat(String label, String value, Color color) {
    return Column(
      children: [
        Text(value, style: TextStyle(color: color, fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 4),
        Text(label, style: const TextStyle(color: Colors.white70, fontSize: 12)),
      ],
    );
  }

  // ──────────────────────────────────────────────
  // 👥 用戶概覽
  // ──────────────────────────────────────────────
  Widget _buildUserOverviewCard() {
    final monthKey = DateTime.now().toIso8601String().substring(0, 7);
    return FutureBuilder<QuerySnapshot>(
      // 查詢本月有掃描紀錄的用戶
      future: FirebaseFirestore.instance
          .collectionGroup('usage')
          .where('month', isEqualTo: monthKey)
          .get(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator(strokeWidth: 2));
        }
        
        final docs = snapshot.data?.docs ?? [];
        final uniqueUsers = docs.map((d) => (d.data() as Map)['user_id'] ?? d.reference.parent.parent?.id).toSet();
        
        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFF16213E),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            children: [
              _buildInfoRow('本月活躍用戶 (有掃描)', '${uniqueUsers.length} 人'),
              const Divider(color: Colors.white10, height: 24),
              _buildInfoRow('本月新增用戶', '需後端/Auth 權限才能準確統計', valueColor: Colors.grey),
            ],
          ),
        );
      },
    );
  }

  // Helper row info
  Widget _buildInfoRow(String label, String value, {Color valueColor = Colors.white}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(color: Colors.white70, fontSize: 13)),
        Text(value, style: TextStyle(color: valueColor, fontWeight: FontWeight.bold, fontSize: 14)),
      ],
    );
  }

  // ──────────────────────────────────────────────
  // 💰 用量排行榜（讀取 Firestore collectionGroup）
  // ──────────────────────────────────────────────
  Widget _buildUsageLeaderboard() {
    final monthKey = DateTime.now().toIso8601String().substring(0, 7);
    print('💰 [Dev] 查詢排行榜: $monthKey');

    return FutureBuilder<QuerySnapshot>(
      future: FirebaseFirestore.instance
          .collectionGroup('usage')
          .where('month', isEqualTo: monthKey)   // ✅ 用 month 欄位篩選，不用 documentId
          .orderBy('cost_usd', descending: true)
          .limit(20)
          .get(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: const Color(0xFF16213E),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Center(
              child: CircularProgressIndicator(color: Colors.amber, strokeWidth: 2),
            ),
          );
        }

        if (snapshot.hasError) {
          return Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF16213E),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Text(
              '❌ 查詢失敗：${snapshot.error}\n請先建立 Firestore index（從 console 連結建立）',
              style: const TextStyle(color: Colors.red, fontSize: 11),
            ),
          );
        }

        final docs = snapshot.data?.docs ?? [];

        if (docs.isEmpty) {
          return Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF16213E),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Text(
              '本月尚無指標資料，請先進行掃描測試',
              style: TextStyle(color: Colors.grey, fontSize: 12),
            ),
          );
        }

        return Container(
          decoration: BoxDecoration(
            color: const Color(0xFF16213E),
            borderRadius: BorderRadius.circular(16),
          ),
          clipBehavior: Clip.hardEdge,
          child: Column(
            children: docs.asMap().entries.map((entry) {
              final rank = entry.key + 1;
              final data = entry.value.data() as Map<String, dynamic>;

              // 優先從文件欄位取 uid，備用從路徑取
              final uid = (data['user_id'] as String?) 
                  ?? (entry.value.reference.path.split('/').length >= 2 
                      ? entry.value.reference.path.split('/')[1] 
                      : '??');
              final shortUid = uid.length > 12
                  ? '${uid.substring(0, 6)}...${uid.substring(uid.length - 4)}'
                  : uid;

              final scans   = (data['scan_count']   ?? 0) as num;
              final inTok   = (data['input_tokens']  ?? 0) as num;
              final outTok  = (data['output_tokens'] ?? 0) as num;
              final cost    = (data['cost_usd']      ?? 0.0) as num;

              // 第 1 名用金色
              final rankColor = rank == 1
                  ? Colors.amber
                  : rank == 2 ? Colors.grey.shade400
                  : rank == 3 ? Colors.brown.shade300
                  : Colors.grey.shade700;

              return Column(
                children: [
                  if (rank > 1) const Divider(height: 1, color: Color(0xFF0F3460)),
                  ListTile(
                    dense: true,
                    leading: Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: rankColor.withOpacity(0.15),
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: Text(
                          '#$rank',
                          style: TextStyle(
                            color: rankColor,
                            fontWeight: FontWeight.bold,
                            fontSize: 11,
                          ),
                        ),
                      ),
                    ),
                    title: Text(
                      shortUid,
                      style: const TextStyle(color: Colors.white70, fontSize: 12, fontFamily: 'monospace'),
                    ),
                    subtitle: Text(
                      '掃描 ${scans.toInt()}次  |  in: ${inTok.toInt()} / out: ${outTok.toInt()} tokens',
                      style: const TextStyle(color: Colors.grey, fontSize: 10),
                    ),
                    trailing: Text(
                      '\$${cost.toStringAsFixed(4)}',
                      style: TextStyle(
                        color: cost > 0.01 ? Colors.red.shade300 : Colors.green.shade300,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                    onTap: () {
                      // 首剛 uid 製造剪貼板
                      Clipboard.setData(ClipboardData(text: uid));
                      _showSnack('📋 已複製 UID: $shortUid');
                    },
                  ),
                ],
              );
            }).toList(),
          ),
        );
      },
    );
  }

  // ──────────────────────────────────────────────
  // 即時狀態卡片
  // ──────────────────────────────────────────────
  Widget _buildStatusCard(AppProvider provider, String uid, String aiModel) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF16213E),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.orange.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.monitor_heart, color: Colors.orange, size: 16),
              SizedBox(width: 6),
              Text(
                '即時狀態',
                style: TextStyle(
                  color: Colors.orange,
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _buildStatusRow('Pro 狀態', provider.isPro ? '✅ 已啟用' : '❌ 未啟用',
              valueColor: provider.isPro ? Colors.green : Colors.red),
          _buildStatusRow(
            '訂閱類型',
            _getSubscriptionLabel(provider.subscriptionType),
          ),
          _buildStatusRow(
            '到期時間',
            provider.proExpirationDate != null
                ? _formatDateTime(provider.proExpirationDate!)
                : '—',
          ),
          _buildStatusRow(
            'AI 使用次數',
            '${provider.dailyUsage} / ${provider.dailyLimit}',
            valueColor: provider.dailyUsage >= provider.dailyLimit
                ? Colors.red
                : Colors.green,
          ),
          _buildStatusRow('AI 模型', aiModel),
          _buildStatusRow(
            'UID',
            uid.length > 16
                ? '${uid.substring(0, 8)}...${uid.substring(uid.length - 4)}'
                : uid,
          ),
        ],
      ),
    );
  }

  Widget _buildStatusRow(String label, String value, {Color? valueColor}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: Colors.grey, fontSize: 12)),
          Text(
            value,
            style: TextStyle(
              color: valueColor ?? Colors.white70,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  // ──────────────────────────────────────────────
  // Section Title
  // ──────────────────────────────────────────────
  Widget _buildSectionTitle(String title, Color color) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, left: 4),
      child: Text(
        title,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.bold,
          fontSize: 13,
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  // ──────────────────────────────────────────────
  // 功能卡片容器
  // ──────────────────────────────────────────────
  Widget _buildActionCard(List<Widget> children) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF16213E),
        borderRadius: BorderRadius.circular(16),
      ),
      clipBehavior: Clip.hardEdge,
      child: Column(children: children),
    );
  }

  Widget _buildActionTile({
    required IconData icon,
    required Color color,
    required String label,
    String? subtitle,
    Widget? trailing,
    VoidCallback? onTap,
  }) {
    return ListTile(
      leading: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: color.withOpacity(0.15),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: color, size: 20),
      ),
      title: Text(
        label,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
      ),
      subtitle: subtitle != null
          ? Text(subtitle, style: const TextStyle(color: Colors.grey, fontSize: 11))
          : null,
      trailing: trailing ?? Icon(Icons.chevron_right, color: Colors.grey.withOpacity(0.5), size: 20),
      onTap: onTap,
    );
  }

  // ──────────────────────────────────────────────
  // Helper functions
  // ──────────────────────────────────────────────
  String _getSubscriptionLabel(String? type) {
    switch (type) {
      case 'daily': return '日通行證';
      case 'weekly': return '週通行證';
      case 'monthly': return '月通行證';
      default: return '無訂閱';
    }
  }

  String _formatDateTime(DateTime dt) {
    return '${dt.month}/${dt.day} ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  }
}
