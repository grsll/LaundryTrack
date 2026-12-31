class ReportSummaryModel {
  final String period;
  final double totalRevenue;
  final double totalReceivables;
  final int totalOrders;
  final int activeOrders;
  final int completedOrders;
  final int cancelledOrders;
  final double totalWeightKg;
  final int totalPieces;

  const ReportSummaryModel({
    required this.period,
    required this.totalRevenue,
    required this.totalReceivables,
    required this.totalOrders,
    required this.activeOrders,
    required this.completedOrders,
    required this.cancelledOrders,
    required this.totalWeightKg,
    required this.totalPieces,
  });

  factory ReportSummaryModel.fromJson(Map<String, dynamic> json) {
    return ReportSummaryModel(
      period: json['period'] as String? ?? 'month',
      totalRevenue: double.tryParse(json['total_revenue']?.toString() ?? '0') ?? 0.0,
      totalReceivables: double.tryParse(json['total_receivables']?.toString() ?? '0') ?? 0.0,
      totalOrders: json['total_orders'] as int? ?? 0,
      activeOrders: json['active_orders'] as int? ?? 0,
      completedOrders: json['completed_orders'] as int? ?? 0,
      cancelledOrders: json['cancelled_orders'] as int? ?? 0,
      totalWeightKg: double.tryParse(json['total_weight_kg']?.toString() ?? '0') ?? 0.0,
      totalPieces: json['total_pieces'] as int? ?? 0,
    );
  }
}

class PaymentMethodSummaryModel {
  final String method;
  final String label;
  final int transactionCount;
  final double totalAmount;

  const PaymentMethodSummaryModel({
    required this.method,
    required this.label,
    required this.transactionCount,
    required this.totalAmount,
  });

  factory PaymentMethodSummaryModel.fromJson(Map<String, dynamic> json) {
    return PaymentMethodSummaryModel(
      method: json['method'] as String? ?? 'other',
      label: json['label'] as String? ?? 'Lainnya',
      transactionCount: json['transaction_count'] as int? ?? 0,
      totalAmount: double.tryParse(json['total_amount']?.toString() ?? '0') ?? 0.0,
    );
  }
}

class TopServiceSummaryModel {
  final String serviceName;
  final int orderCount;
  final double totalQuantity;
  final double totalRevenue;

  const TopServiceSummaryModel({
    required this.serviceName,
    required this.orderCount,
    required this.totalQuantity,
    required this.totalRevenue,
  });

  factory TopServiceSummaryModel.fromJson(Map<String, dynamic> json) {
    return TopServiceSummaryModel(
      serviceName: json['service_name'] as String? ?? '-',
      orderCount: json['order_count'] as int? ?? 0,
      totalQuantity: double.tryParse(json['total_quantity']?.toString() ?? '0') ?? 0.0,
      totalRevenue: double.tryParse(json['total_revenue']?.toString() ?? '0') ?? 0.0,
    );
  }
}
