import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../business/providers/activity_provider.dart';
import '../../../data/models/payment_receipt.dart';
import '../../../data/models/registration.dart';

class PaymentQrPage extends StatefulWidget {
  final RegistrationModel registration;
  final ActivityProvider activityProvider;

  const PaymentQrPage({
    super.key,
    required this.registration,
    required this.activityProvider,
  });

  @override
  State<PaymentQrPage> createState() => _PaymentQrPageState();
}

class _PaymentQrPageState extends State<PaymentQrPage> {
  late final String _paymentCode;
  bool _isProcessing = false;
  PaymentReceiptModel? _receipt;

  @override
  void initState() {
    super.initState();
    _paymentCode = generateUniquePaymentCode(widget.registration.registrationId);
  }

  String get _qrPayload =>
      'VIETQR|HDCNTT|REG:${widget.registration.registrationId}|CODE:$_paymentCode';

  String _formatDate(DateTime dt) {
    final local = dt.toLocal();
    final day = local.day.toString().padLeft(2, '0');
    final month = local.month.toString().padLeft(2, '0');
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');
    return '$day/$month/${local.year} $hour:$minute';
  }

  Future<void> _copyCode() async {
    await Clipboard.setData(ClipboardData(text: _paymentCode));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Payment reference code copied.'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  Future<void> _simulatePayment() async {
    setState(() => _isProcessing = true);
    final receipt = await widget.activityProvider.simulatePayment(
      widget.registration.registrationId,
    );
    if (!mounted) return;
    setState(() {
      _isProcessing = false;
      _receipt = receipt;
    });

    if (receipt == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.activityProvider.errorMessage ?? 'Payment failed.',
          ),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final reg = widget.registration;
    final isPaid = _receipt != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          isPaid ? 'Payment Receipt' : 'Activity Fee Payment',
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.qr_code_2, color: Colors.blue),
                      SizedBox(width: 8),
                      Text(
                        'ACTIVITY FEE PAYMENT',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.blue,
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 20),
                  _infoRow('Registration ID', '#${reg.registrationId}'),
                  _infoRow(
                    'Activity',
                    reg.activityName ?? 'Activity #${reg.activityId}',
                  ),
                  _infoRow(
                    'Student',
                    reg.studentName ?? 'Student #${reg.studentId}',
                  ),
                  _infoRow('Type', 'Paid Activity (VietQR)'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          if (!isPaid) ...[
            Card(
              color: Colors.orange.shade50,
              child: const Padding(
                padding: EdgeInsets.all(12),
                child: Row(
                  children: [
                    Icon(Icons.schedule, color: Colors.orange),
                    SizedBox(width: 8),
                    Text(
                      'Pending Payment',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: Colors.orange,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    const Text(
                      'SCAN QR CODE TO PAY',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.blue,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.grey.shade300),
                      ),
                      child: QrImageView(
                        data: _qrPayload,
                        version: QrVersions.auto,
                        size: 200,
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Transfer Reference Code',
                      style: TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                    const SizedBox(height: 4),
                    SelectableText(
                      _paymentCode,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: _copyCode,
                      icon: const Icon(Icons.copy, size: 18),
                      label: const Text('Copy Reference Code'),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Simulated VietQR payment for testing. No real transfer is made.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 12, color: Colors.orange),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: _isProcessing ? null : _simulatePayment,
                        icon: _isProcessing
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.check_circle_outline),
                        label: Text(
                          _isProcessing
                              ? 'Processing...'
                              : 'Simulate Payment',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ] else ...[
            Card(
              color: Colors.green.shade50,
              child: const Padding(
                padding: EdgeInsets.all(12),
                child: Row(
                  children: [
                    Icon(Icons.check_circle, color: Colors.green),
                    SizedBox(width: 8),
                    Text(
                      'Payment Successful',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.green,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Transaction Details',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.blue,
                      ),
                    ),
                    const Divider(height: 20),
                    _infoRow('Status', _receipt!.status),
                    _infoRow('Method', _receipt!.paymentMethod),
                    _infoRow('Transaction Code', _receipt!.transactionCode),
                    _infoRow('Paid At', _formatDate(_receipt!.paidAt)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Done'),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(label, style: const TextStyle(color: Colors.grey)),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }
}
