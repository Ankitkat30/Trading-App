import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:trading_app_021/app/theme/app_dimensions.dart';
import 'package:trading_app_021/core/widgets/app_confirm_dialog.dart';
import 'package:trading_app_021/features/watchlist/domain/entities/watchlist.dart';
import 'package:trading_app_021/features/watchlist/presentation/cubit/watchlist_cubit.dart';
import 'package:trading_app_021/features/watchlist/presentation/widgets/watchlist_name_dialog.dart';

/// Horizontal chip bar for switching, renaming, or deleting watchlists.
class WatchlistSelectorBar extends StatelessWidget {
  const WatchlistSelectorBar({
    super.key,
    required this.watchlists,
    required this.activeWatchlist,
  });

  final List<Watchlist> watchlists;
  final Watchlist activeWatchlist;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 52,
      child: Row(
        children: [
          Expanded(
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(
                horizontal: AppDimensions.lg,
                vertical: AppDimensions.sm,
              ),
              itemCount: watchlists.length,
              separatorBuilder: (_, _) => const SizedBox(width: AppDimensions.sm),
              itemBuilder: (context, index) {
                final wl = watchlists[index];
                final isSelected = wl.id == activeWatchlist.id;
                return ChoiceChip(
                  key: ValueKey('wl_tab_${wl.id}'),
                  label: Text('${wl.name} (${wl.symbols.length})'),
                  selected: isSelected,
                  onSelected: (_) {
                    context.read<WatchlistCubit>().selectWatchlist(wl.id);
                  },
                );
              },
            ),
          ),
          PopupMenuButton<String>(
            tooltip: 'Watchlist options',
            onSelected: (value) async {
              if (value == 'rename') {
                final nextName = await WatchlistNameDialog.show(
                  context,
                  existing: activeWatchlist,
                );
                if (nextName != null && context.mounted) {
                  await context.read<WatchlistCubit>().renameWatchlist(
                    watchlistId: activeWatchlist.id,
                    newName: nextName,
                  );
                }
              } else if (value == 'delete') {
                final confirmed = await AppConfirmDialog.show(
                  context,
                  icon: Icons.delete_outline_rounded,
                  iconColor: Theme.of(context).colorScheme.error,
                  title: 'Delete Watchlist?',
                  message:
                      'Are you sure you want to delete "${activeWatchlist.name}"? This action cannot be undone.',
                  confirmLabel: 'Delete',
                  isDestructive: true,
                );
                if (confirmed && context.mounted) {
                  await context.read<WatchlistCubit>().deleteWatchlist(
                    activeWatchlist.id,
                  );
                }
              }
            },
            itemBuilder: (context) => const [
              PopupMenuItem(
                value: 'rename',
                child: Row(
                  children: [
                    Icon(Icons.edit_outlined, size: 18),
                    SizedBox(width: 8),
                    Text('Rename'),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'delete',
                child: Row(
                  children: [
                    Icon(Icons.delete_outline, size: 18),
                    SizedBox(width: 8),
                    Text('Delete'),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
