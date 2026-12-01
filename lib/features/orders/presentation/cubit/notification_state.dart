import 'package:equatable/equatable.dart';

import 'package:trading_app_021/features/orders/domain/entities/trade_order.dart';

class TradeNotification extends Equatable {
  const TradeNotification({
    required this.id,
    required this.order,
    required this.createdAt,
    this.isRead = false,
  });

  final String id;
  final TradeOrder order;
  final DateTime createdAt;
  final bool isRead;

  TradeNotification copyWith({bool? isRead}) {
    return TradeNotification(
      id: id,
      order: order,
      createdAt: createdAt,
      isRead: isRead ?? this.isRead,
    );
  }

  @override
  List<Object?> get props => [id, order, createdAt, isRead];
}

class NotificationState extends Equatable {
  NotificationState({
    List<TradeNotification> notifications = const [],
    this.activeBanner,
  }) : notifications = List.unmodifiable(notifications);

  final List<TradeNotification> notifications;
  final TradeNotification? activeBanner;

  int get unreadCount => notifications.where((n) => !n.isRead).length;

  NotificationState copyWith({
    List<TradeNotification>? notifications,
    TradeNotification? activeBanner,
    bool clearBanner = false,
  }) {
    return NotificationState(
      notifications: notifications ?? this.notifications,
      activeBanner: clearBanner ? null : (activeBanner ?? this.activeBanner),
    );
  }

  @override
  List<Object?> get props => [notifications, activeBanner];
}
