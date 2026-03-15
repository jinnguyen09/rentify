import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:provider/provider.dart';
import 'package:room_rental_app/providers/user_provider.dart';

class PaymentMethodScreen extends StatefulWidget {
  const PaymentMethodScreen({super.key});

  @override
  State<PaymentMethodScreen> createState() => _PaymentMethodScreenState();
}

class _PaymentMethodScreenState extends State<PaymentMethodScreen> {
  final _formKey = GlobalKey<FormState>();
  String? _bankCode = 'VCB';
  final _accountNoController = TextEditingController();
  final _accountNameController = TextEditingController();

  bool _isLoading = false;

  final List<Map<String, String>> banks = [
    {'code': 'VCB', 'name': 'Vietcombank'},
    {'code': 'BIDV', 'name': 'BIDV'},
    {'code': 'TPB', 'name': 'TPBank'},
    {'code': 'MBB', 'name': 'MB Bank'},
    {'code': 'VPB', 'name': 'VPBank'},
    {'code': 'ACB', 'name': 'ACB'},
    {'code': 'SAC', 'name': 'Sacombank'},
  ];

  @override
  void initState() {
    super.initState();
    _loadCurrentBankInfo();
  }

  Future<void> _loadCurrentBankInfo() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    final doc = await FirebaseFirestore.instance.collection('users').doc(uid).get();
    if (doc.exists) {
      final data = doc.data()!;
      setState(() {
        _bankCode = data['bankCode'] ?? 'VCB';
        _accountNoController.text = data['bankAccountNo'] ?? '';
        _accountNameController.text = data['bankAccountName'] ?? '';
      });
    }
  }

  Future<void> _saveBankInfo() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null) throw 'Không tìm thấy người dùng';

      await FirebaseFirestore.instance.collection('users').doc(uid).update({
        'bankCode': _bankCode,
        'bankAccountNo': _accountNoController.text.trim(),
        'bankAccountName': _accountNameController.text.trim(),
      });

      Provider.of<UserProvider>(context, listen: false).loadCurrentUser();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Cập nhật phương thức thanh toán thành công!'), backgroundColor: Colors.green),
      );

      Navigator.pop(context);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Lỗi: $e'), backgroundColor: Colors.red),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Phương thức thanh toán'),
        backgroundColor: Colors.orange,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Thông tin nhận tiền chuyển khoản (QR)',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              const Text(
                'Người thuê sẽ dùng thông tin này để quét QR thanh toán tiền phòng',
                style: TextStyle(color: Colors.grey),
              ),
              const SizedBox(height: 24),

              DropdownButtonFormField<String>(
                value: _bankCode,
                decoration: const InputDecoration(
                  labelText: 'Ngân hàng',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.account_balance),
                ),
                items: banks.map((bank) {
                  return DropdownMenuItem(
                    value: bank['code'],
                    child: Text(bank['name']!),
                  );
                }).toList(),
                onChanged: (val) => setState(() => _bankCode = val),
                validator: (val) => val == null ? 'Vui lòng chọn ngân hàng' : null,
              ),

              const SizedBox(height: 16),

              TextFormField(
                controller: _accountNoController,
                decoration: const InputDecoration(
                  labelText: 'Số tài khoản',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.credit_card),
                ),
                keyboardType: TextInputType.number,
                validator: (val) {
                  if (val == null || val.trim().isEmpty) return 'Vui lòng nhập số tài khoản';
                  return null;
                },
              ),

              const SizedBox(height: 16),

              TextFormField(
                controller: _accountNameController,
                decoration: const InputDecoration(
                  labelText: 'Tên chủ tài khoản',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.person),
                  hintText: 'Thường trùng với tên hồ sơ',
                ),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) return 'Vui lòng nhập tên chủ tài khoản';
                  return null;
                },
              ),

              const SizedBox(height: 40),

              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                  ),
                  onPressed: _isLoading ? null : _saveBankInfo,
                  child: _isLoading
                      ? const CircularProgressIndicator(color: Colors.white)
                      : const Text('Lưu thông tin', style: TextStyle(fontSize: 18, color: Colors.white, fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _accountNoController.dispose();
    _accountNameController.dispose();
    super.dispose();
  }
}