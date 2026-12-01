import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/theme/app_dimensions.dart';
import '../../../../core/constants/stock_constants.dart';
import '../../../../core/utils/app_snackbar.dart';
import '../../../../core/widgets/app_empty_state.dart';
import '../../../../core/widgets/app_error_widget.dart';
import '../../../../core/widgets/app_loader.dart';
import '../../../market/presentation/widgets/stock_quote_bottom_sheet.dart';
import '../../../wallet/presentation/widgets/wallet_balance_chip.dart';
import '../../domain/entities/watchlist.dart';
import '../cubit/watchlist_cubit.dart';
import '../cubit/watchlist_state.dart';
import '../widgets/stock_picker_sheet.dart';
import '../widgets/watchlist_name_dialog.dart';
import '../widgets/watchlist_selector_bar.dart';
import '../widgets/watchlist_stock_tile.dart';

/// Multi-watchlist management screen with drag-and-drop reordering and live prices.
class WatchlistPage extends StatelessWidget {
  const WatchlistPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocListener<WatchlistCubit, WatchlistState>(
      listenWhen: (prev, curr) =>
          curr.feedbackMessage != null &&
          curr.feedbackMessage != prev.feedbackMessage,
      listener: (context, state) {
        final msg = state.feedbackMessage;
        if (msg == null) return;
        AppSnackBar.show(context, msg, isError: state.isFeedbackError);
        context.read<WatchlistCubit>().clearFeedback();
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Watchlist'),
          actions: [
            const WalletBalanceChip(),
            const SizedBox(width: AppDimensions.xs),
            IconButton(
              tooltip: 'New Watchlist',
              icon: const Icon(Icons.add_circle_outline_rounded),
              onPressed: () => _createWatchlist(context),
            ),
          ],
        ),
        body: BlocBuilder<WatchlistCubit, WatchlistState>(
          buildWhen: (prev, curr) =>
              prev.status != curr.status ||
              prev.watchlists != curr.watchlists ||
              prev.activeWatchlistId != curr.activeWatchlistId,
          builder: (context, state) {
            return switch (state.status) {
              WatchlistStatus.initial || WatchlistStatus.loading =>
                const AppLoader(message: 'Loading watchlists...'),
              WatchlistStatus.error => AppErrorWidget(
                message: state.errorMessage ?? 'Unable to load watchlists.',
                onRetry: () => context.read<WatchlistCubit>().loadWatchlists(),
              ),
              WatchlistStatus.loaded => _WatchlistLoadedBody(
                state: state,
                onCreateWatchlist: () => _createWatchlist(context),
              ),
            };
          },
        ),
      ),
    );
  }

  Future<void> _createWatchlist(BuildContext context) async {
    final name = await WatchlistNameDialog.show(context);
    if (name != null && context.mounted) {
      await context.read<WatchlistCubit>().createWatchlist(name);
    }
  }
}

class _WatchlistLoadedBody extends StatelessWidget {
  const _WatchlistLoadedBody({
    required this.state,
    required this.onCreateWatchlist,
  });

  final WatchlistState state;
  final VoidCallback onCreateWatchlist;

  @override
  Widget build(BuildContext context) {
    final active = state.activeWatchlist;
    if (active == null) {
      return AppEmptyState(
        icon: Icons.bookmark_add_outlined,
        title: 'No Watchlists Yet',
        subtitle:
            'Create a watchlist to track your favourite stocks in real time.',
        actionLabel: 'Create Watchlist',
        onAction: onCreateWatchlist,
      );
    }

    return Column(
      children: [
        WatchlistSelectorBar(
          watchlists: state.watchlists,
          activeWatchlist: active,
        ),
        _WatchlistActionHeader(
          activeWatchlist: active,
          onAddStock: () => _openStockPicker(context, active),
        ),
        Expanded(
          child: active.symbols.isEmpty
              ? AppEmptyState(
                  icon: Icons.add_chart_rounded,
                  title: '${active.name} is empty',
                  subtitle: 'Add stocks to start monitoring live prices.',
                  actionLabel: 'Add Stocks',
                  onAction: () => _openStockPicker(context, active),
                )
              : ReorderableListView.builder(
                  buildDefaultDragHandles: false,
                  padding: const EdgeInsets.only(
                    top: AppDimensions.xs,
                    bottom: 100,
                  ),
                  itemCount: active.symbols.length,
                  onReorder: (oldIndex, newIndex) {
                    context.read<WatchlistCubit>().reorderStocks(
                      oldIndex,
                      newIndex,
                    );
                  },
                  itemBuilder: (context, index) {
                    final symbol = active.symbols[index];
                    return WatchlistStockTile(
                      key: ValueKey(symbol),
                      symbol: symbol,
                      index: index,
                      onTap: () {
                        final stock = StockConstants.findBySymbol(symbol);
                        if (stock == null) return;
                        showModalBottomSheet<void>(
                          context: context,
                          useRootNavigator: true,
                          isScrollControlled: true,
                          useSafeArea: true,
                          builder: (_) => StockQuoteBottomSheet(
                            stock: stock,
                            parentRouterContext: context,
                          ),
                        );
                      },
                      onRemove: () =>
                          context.read<WatchlistCubit>().removeStock(symbol),
                    );
                  },
                ),
        ),
      ],
    );
  }

  void _openStockPicker(BuildContext context, Watchlist active) {
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => StockPickerSheet(
        existingSymbols: active.symbols.toSet(),
        onSelectSymbol: (symbol) {
          context.read<WatchlistCubit>().addStock(symbol);
        },
      ),
    );
  }
}

class _WatchlistActionHeader extends StatelessWidget {
  const _WatchlistActionHeader({
    required this.activeWatchlist,
    required this.onAddStock,
  });

  final Watchlist activeWatchlist;
  final VoidCallback onAddStock;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppDimensions.lg,
        AppDimensions.xs,
        AppDimensions.lg,
        AppDimensions.xs,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            '${activeWatchlist.symbols.length} / 10 stocks',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.textTheme.bodySmall?.color?.withValues(alpha: 0.65),
              fontWeight: FontWeight.w500,
            ),
          ),
          FilledButton.tonalIcon(
            onPressed: onAddStock,
            icon: const Icon(Icons.add_rounded, size: 18),
            label: Text('Add Stock to ${activeWatchlist.name}'),
            style: FilledButton.styleFrom(
              visualDensity: VisualDensity.compact,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
