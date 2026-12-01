import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:trading_app_021/features/orders/domain/entities/trade_order.dart';
import 'package:trading_app_021/features/orders/domain/repositories/order_repository.dart';
import 'package:trading_app_021/features/orders/presentation/cubit/notification_state.dart';

/// Listens to executed orders and persists phone-scoped trade notifications.
class NotificationCubit extends Cubit<NotificationState> {
  NotificationCubit(this._orderRepository) : super(NotificationState());

  final OrderRepository _orderRepository;
  StreamSubscription<List<TradeOrder>>? _ordersSubscription;
  Timer? _bannerTimer;
  String? _lastNotifiedOrderId;

  Future<void> initialize() async {
    _bannerTimer?.cancel();
    final savedNotifications = _orderRepository.getNotifications();
    final existing = await _orderRepository.getOrders();
    existing.when(
      success: (orders) {
        _lastNotifiedOrderId = orders.isNotEmpty ? orders.first.id : null;
      },
      failure: (_) => _lastNotifiedOrderId = null,
    );

    emit(
      NotificationState(
        notifications: savedNotifications,
        activeBanner: null,
      ),
    );

    await _ordersSubscription?.cancel();
    _ordersSubscription = _orderRepository.watchOrders().listen((orders) async {
      if (orders.isEmpty) return;
      final latest = orders.first;
      if (latest.id == _lastNotifiedOrderId) return;
      _lastNotifiedOrderId = latest.id;

      final notification = TradeNotification(
        id: 'NOTIF_${latest.id}',
        order: latest,
        createdAt: DateTime.now(),
      );

      final updated = [notification, ...state.notifications];
      emit(
        state.copyWith(
          notifications: updated,
          activeBanner: notification,
        ),
      );
      await _orderRepository.saveNotifications(updated);

      _bannerTimer?.cancel();
      _bannerTimer = Timer(const Duration(seconds: 4), dismissBanner);
    });
  }

  void dismissBanner() {
    _bannerTimer?.cancel();
    if (state.activeBanner != null) {
      emit(state.copyWith(clearBanner: true));
    }
  }

  Future<void> markAllRead() async {
    if (state.unreadCount == 0) return;
    final updated = state.notifications
        .map((n) => n.copyWith(isRead: true))
        .toList(growable: false);
    emit(state.copyWith(notifications: updated));
    await _orderRepository.saveNotifications(updated);
  }

  @override
  Future<void> close() async {
    _bannerTimer?.cancel();
    await _ordersSubscription?.cancel();
    return super.close();
  }
}
