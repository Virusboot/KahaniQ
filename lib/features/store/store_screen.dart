import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../core/theme/kahaniq_colors.dart';
import '../../core/theme/kahaniq_spacing.dart';
import '../../core/theme/kahaniq_typography.dart';
import '../../data/mock_catalog.dart';
import '../../data/repositories/chat_wallet_repository.dart';

class StoreScreen extends ConsumerStatefulWidget {
  const StoreScreen({super.key});

  @override
  ConsumerState<StoreScreen> createState() => _StoreScreenState();
}

class _StoreScreenState extends ConsumerState<StoreScreen> {
  bool _refreshing = false;

  Future<void> _refreshBalance() async {
    setState(() => _refreshing = true);
    ref.invalidate(walletBalanceProvider);
    ref.invalidate(walletTransactionsProvider);
    await Future<void>.delayed(const Duration(milliseconds: 300));
    if (mounted) setState(() => _refreshing = false);
  }

  @override
  Widget build(BuildContext context) {
    final inrFormat = NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 0);
    final coinBalance = ref.watch(walletBalanceProvider).valueOrNull ?? 0;

    return Scaffold(
      backgroundColor: KahaniQColors.background,
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.all(KahaniQSpacing.pageHorizontal),
          children: [
            Row(
              children: [
                Text('Wallet', style: KahaniQTypography.screenHeading),
                const Spacer(),
                TextButton(
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Showing verified transaction records'),
                      ),
                    );
                  },
                  child: const Text('History'),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Balance Card
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: KahaniQColors.card,
                borderRadius: BorderRadius.circular(KahaniQSpacing.radiusXl),
                border: Border.all(color: KahaniQColors.border),
              ),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: KahaniQColors.elevated,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(
                      Icons.monetization_on_rounded,
                      color: KahaniQColors.goldAccent,
                      size: 26,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Total Coin Balance',
                            style: KahaniQTypography.metadata),
                        const SizedBox(height: 4),
                        Text(
                          '$coinBalance Coins',
                          style: KahaniQTypography.screenHeading,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: _refreshing ? null : _refreshBalance,
                    icon: _refreshing
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.refresh_rounded),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),
            Text('Coin Packages', style: KahaniQTypography.sectionHeading),
            const SizedBox(height: 12),

            ...MockCatalog.coinPackages.map(
              (pkg) => Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: pkg.isLimitedOffer
                      ? KahaniQColors.elevated
                      : KahaniQColors.card,
                  borderRadius: BorderRadius.circular(KahaniQSpacing.radiusLg),
                  border: Border.all(
                    color: pkg.isLimitedOffer
                        ? KahaniQColors.goldAccent.withValues(alpha: 0.6)
                        : KahaniQColors.border,
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (pkg.badgeText != null) ...[
                            Text(
                              pkg.badgeText!,
                              style: KahaniQTypography.metadata.copyWith(
                                color: KahaniQColors.goldAccent,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 4),
                          ],
                          Text(
                            '${pkg.totalCoins} Coins',
                            style: KahaniQTypography.cardTitle,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${pkg.baseCoins} base + ${pkg.bonusCoins} bonus',
                            style: KahaniQTypography.metadata,
                          ),
                        ],
                      ),
                    ),
                    ElevatedButton(
                      onPressed: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Initiating store verification for ${inrFormat.format(pkg.priceInr)}',
                            ),
                          ),
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: KahaniQColors.textPrimary,
                        foregroundColor: KahaniQColors.background,
                        shape: RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(KahaniQSpacing.radiusPill),
                        ),
                      ),
                      child: Text(inrFormat.format(pkg.priceInr)),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 20),
            Text('Transaction History',
                style: KahaniQTypography.sectionHeading),
            const SizedBox(height: 12),
            ref.watch(walletTransactionsProvider).when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, __) => const Text('Could not load transactions.'),
              data: (txs) {
                if (txs.isEmpty) {
                  return const Text('No transactions yet.');
                }
                return Column(
                  children: txs.map((tx) {
                    final title = tx['description'] as String? ??
                        tx['type'] as String? ??
                        'Transaction';
                    final delta = (tx['coinsDelta'] as num?)?.toInt() ?? 0;
                    final createdAt = tx['createdAt'] as String? ?? '';
                    return Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: KahaniQColors.card,
                        borderRadius:
                            BorderRadius.circular(KahaniQSpacing.radiusMd),
                        border: Border.all(color: KahaniQColors.border),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(title, style: KahaniQTypography.cardTitle),
                                if (createdAt.isNotEmpty) ...[
                                  const SizedBox(height: 2),
                                  Text(createdAt,
                                      style: KahaniQTypography.metadata),
                                ],
                              ],
                            ),
                          ),
                          Text(
                            delta >= 0 ? '+$delta' : '$delta',
                            style: KahaniQTypography.cardTitle.copyWith(
                              color: delta >= 0
                                  ? KahaniQColors.brandAccent
                                  : KahaniQColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                );
              },
            ),
            const SizedBox(height: 28),
          ],
        ),
      ),
    );
  }
}
