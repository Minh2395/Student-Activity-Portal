import 'dart:math';

class PaymentReceiptModel {
  final int registrationId;
  final String status;
  final bool isPayed;
  final String paymentMethod;
  final String transactionCode;
  final DateTime paidAt;

  const PaymentReceiptModel({
    required this.registrationId,
    required this.status,
    this.isPayed = true,
    required this.paymentMethod,
    required this.transactionCode,
    required this.paidAt,
  });

  factory PaymentReceiptModel.fromJson(Map<String, dynamic> json) {
    return PaymentReceiptModel(
      registrationId: json['registrationId'] as int,
      status: json['status'] as String,
      isPayed: json['isPayed'] as bool? ?? true,
      paymentMethod: json['paymentMethod'] as String? ?? 'VietQR',
      transactionCode: json['transactionCode'] as String,
      paidAt: DateTime.parse(json['paidAt'] as String),
    );
  }
}

/// Generates a collision-resistant random payment reference code for QR transfer.
String generateUniquePaymentCode(int registrationId, {Random? random}) {
  final rng = random ?? Random.secure();
  final timestamp = DateTime.now().microsecondsSinceEpoch
      .toRadixString(36)
      .toUpperCase();
  final suffix = List.generate(
    6,
    (_) => rng.nextInt(36).toRadixString(36).toUpperCase(),
  ).join();
  return 'HDCNTT-$registrationId-$timestamp-$suffix';
}
