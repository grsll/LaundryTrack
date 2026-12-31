class CustomerUser {
  final String id;
  final String fullName;
  final String phone;
  final String? email;

  const CustomerUser({
    required this.id,
    required this.fullName,
    required this.phone,
    this.email,
  });

  factory CustomerUser.fromJson(Map<String, dynamic> json) {
    return CustomerUser(
      id: json['id'] as String? ?? '',
      fullName: json['full_name'] as String? ?? '',
      phone: json['phone'] as String? ?? '',
      email: json['email'] as String?,
    );
  }
}

class CustomerOrderItem {
  final String id;
  final String serviceName;
  final String unit;
  final double unitPrice;
  final double quantity;
  final double subtotal;
  final String? notes;

  const CustomerOrderItem({
    required this.id,
    required this.serviceName,
    required this.unit,
    required this.unitPrice,
    required this.quantity,
    required this.subtotal,
    this.notes,
  });

  factory CustomerOrderItem.fromJson(Map<String, dynamic> json) {
    return CustomerOrderItem(
      id: json['id'] as String? ?? '',
      serviceName: json['service_name'] as String? ?? '',
      unit: json['unit'] as String? ?? 'kg',
      unitPrice: (json['unit_price'] as num?)?.toDouble() ?? 0.0,
      quantity: (json['quantity'] as num?)?.toDouble() ?? 0.0,
      subtotal: (json['subtotal'] as num?)?.toDouble() ?? 0.0,
      notes: json['notes'] as String?,
    );
  }
}

class CustomerOrderTimeline {
  final String id;
  final String? previousStatus;
  final String newStatus;
  final String? notes;
  final String createdAt;

  const CustomerOrderTimeline({
    required this.id,
    this.previousStatus,
    required this.newStatus,
    this.notes,
    required this.createdAt,
  });

  factory CustomerOrderTimeline.fromJson(Map<String, dynamic> json) {
    return CustomerOrderTimeline(
      id: json['id'] as String? ?? '',
      previousStatus: json['previous_status'] as String?,
      newStatus: json['new_status'] as String? ?? '',
      notes: json['notes'] as String?,
      createdAt: json['created_at'] as String? ?? '',
    );
  }
}

class CustomerOrder {
  final String id;
  final String orderNumber;
  final String status;
  final String paymentStatus;
  final double totalAmount;
  final double paidAmount;
  final double remainingAmount;
  final double totalWeight;
  final int totalPieces;
  final String? estimatedCompletionAt;
  final String createdAt;
  final String trackingToken;
  final String businessName;
  final String outletName;
  final int itemCount;
  final List<CustomerOrderItem> items;
  final List<CustomerOrderTimeline> timeline;

  const CustomerOrder({
    required this.id,
    required this.orderNumber,
    required this.status,
    required this.paymentStatus,
    required this.totalAmount,
    required this.paidAmount,
    required this.remainingAmount,
    required this.totalWeight,
    required this.totalPieces,
    this.estimatedCompletionAt,
    required this.createdAt,
    required this.trackingToken,
    required this.businessName,
    required this.outletName,
    required this.itemCount,
    this.items = const [],
    this.timeline = const [],
  });

  factory CustomerOrder.fromJson(Map<String, dynamic> json) {
    return CustomerOrder(
      id: json['id'] as String? ?? '',
      orderNumber: json['order_number'] as String? ?? '',
      status: json['status'] as String? ?? 'received',
      paymentStatus: json['payment_status'] as String? ?? 'unpaid',
      totalAmount: (json['total_amount'] as num?)?.toDouble() ?? 0.0,
      paidAmount: (json['paid_amount'] as num?)?.toDouble() ?? 0.0,
      remainingAmount: (json['remaining_amount'] as num?)?.toDouble() ?? 0.0,
      totalWeight: (json['total_weight'] as num?)?.toDouble() ?? 0.0,
      totalPieces: (json['total_pieces'] as num?)?.toInt() ?? 0,
      estimatedCompletionAt: json['estimated_completion_at'] as String?,
      createdAt: json['created_at'] as String? ?? '',
      trackingToken: json['tracking_token'] as String? ?? '',
      businessName: json['business_name'] as String? ?? 'Laundry',
      outletName: json['outlet_name'] as String? ?? 'Outlet',
      itemCount: (json['item_count'] as num?)?.toInt() ?? 0,
      items: (json['items'] as List<dynamic>?)
              ?.map((e) => CustomerOrderItem.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
      timeline: (json['timeline'] as List<dynamic>?)
              ?.map((e) => CustomerOrderTimeline.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
    );
  }

  String get statusDisplay {
    switch (status) {
      case 'received':
        return 'Diterima';
      case 'washing':
        return 'Sedang Dicuci';
      case 'drying':
        return 'Pengeringan';
      case 'ironing':
        return 'Disetrika';
      case 'packaging':
        return 'Dikemas';
      case 'ready':
        return 'Siap Diambil';
      case 'completed':
        return 'Selesai';
      case 'cancelled':
        return 'Dibatalkan';
      default:
        return status;
    }
  }

  String get paymentStatusDisplay {
    switch (paymentStatus) {
      case 'paid':
        return 'Lunas';
      case 'partial':
        return 'Sebagian (DP)';
      case 'unpaid':
        return 'Belum Lunas';
      case 'refunded':
        return 'Dikembalikan';
      default:
        return paymentStatus;
    }
  }
}
