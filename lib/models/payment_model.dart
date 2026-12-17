
import 'package:cloud_firestore/cloud_firestore.dart';

class PaymentModel {
  final String method;
  final String status;
  final String? transactionReference;
  final String? verifiedBy;
  final Timestamp? verifiedAt;

  const PaymentModel({
    required this.method,
    this.status = 'pending',
    this.transactionReference,
    this.verifiedBy,
    this.verifiedAt,
  });

  // Convert an embedded Firestore Map into a PaymentModel.
  factory PaymentModel.fromMap(Map<String, dynamic> map) {
    return PaymentModel(
      method: map['method'] as String,
      status: map['status'] as String,
      transactionReference: map['transaction_reference'] as String?,
      verifiedBy: map['verified_by'] as String?,
      verifiedAt: map['verified_at'] as Timestamp?,
    );
  }

  // Convert a PaymentModel into an embedded Map.
  Map<String, dynamic> toMap() {
    return {
      'method': method,
      'status': status,
      'transaction_reference': transactionReference,
      'verified_by': verifiedBy,
      'verified_at': verifiedAt,
    };
  }

  // Helper getters for payment methods.
  bool get isQr => method == 'qr';
  bool get isCash => method == 'cash';

  // Helper getters for payment statuses.
  bool get isPending => status == 'pending';
  bool get isAwaitingVerification =>
      status == 'awaiting_verification';
  bool get isVerified => status == 'verified';
  bool get isRejected => status == 'rejected';
}
