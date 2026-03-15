import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:intl/intl.dart';
import '../../providers/payment_provider.dart';

class QRPaymentScreen extends StatelessWidget {
  final double amount;
  final String content;
  final String landlordId;

  const QRPaymentScreen({
    super.key,
    required this.amount,
    required this.content,
    required this.landlordId,
  });

  @override
  Widget build(BuildContext context) {
    final currency = NumberFormat.currency(locale: 'vi_VN', symbol: 'đ');

    return ChangeNotifierProvider(
      create: (_) => PaymentProvider(),
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Thanh toán bằng QR'),
          backgroundColor: Colors.orange,
          foregroundColor: Colors.white,
        ),
        body: Consumer<PaymentProvider>(
          builder: (context, provider, child) {
            if (provider.isLoading) {
              return const Center(child: CircularProgressIndicator());
            }

            final paymentInfo = provider.currentPaymentInfo;

            if (paymentInfo == null) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                provider.createPaymentInfo(
                  landlordId: landlordId,
                  amount: amount,
                  content: content,
                );
              });
              return const Center(child: Text('Đang tải thông tin thanh toán...'));
            }

            return SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  const Text(
                    'Quét QR để thanh toán',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 20),

                  Center(
                    child: QrImageView(
                      data: paymentInfo.qrUrl,
                      size: 300,
                      backgroundColor: Colors.white,
                      padding: const EdgeInsets.all(16),
                    ),
                  ),

                  const SizedBox(height: 30),

                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        children: [
                          const Text('Thông tin chuyển khoản', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                          const Divider(),
                          _infoRow('Ngân hàng', paymentInfo.bankCode),
                          _infoRow('Số tài khoản', paymentInfo.accountNo),
                          _infoRow('Chủ tài khoản', paymentInfo.accountName),
                          _infoRow('Số tiền', currency.format(paymentInfo.amount), color: Colors.red, bold: true),
                          _infoRow('Nội dung', paymentInfo.content),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 30),
                  const Text(
                    'Sau khi chuyển khoản, chủ trọ sẽ xác nhận trong vòng 24h',
                    style: TextStyle(color: Colors.grey),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _infoRow(String label, String value, {Color? color, bool bold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          SizedBox(width: 130, child: Text('$label:', style: const TextStyle(fontWeight: FontWeight.w600))),
          Expanded(
            child: Text(
              value,
              style: TextStyle(fontWeight: bold ? FontWeight.bold : FontWeight.normal, color: color, fontSize: 16),
              textAlign: TextAlign.end,
            ),
          ),
        ],
      ),
    );
  }
}