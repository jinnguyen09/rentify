class PaymentInfo {
  final String bankCode;        
  final String accountNo;
  final String accountName;
  final double amount;
  final String content;         
  final String qrUrl;           


  PaymentInfo({
    required this.bankCode,
    required this.accountNo,
    required this.accountName,
    required this.amount,
    required this.content,
  }) : qrUrl = 'https://img.vietqr.io/image/$bankCode-$accountNo-compact2.png?'
            'amount=${amount.toInt()}&addInfo=$content&accountName=$accountName';

  factory PaymentInfo.fromLandlord({
    required Map<String, dynamic> landlordData,
    required double amount,
    required String content,
  }) {
    return PaymentInfo(
      bankCode: landlordData['bankCode'] ?? 'VCB',
      accountNo: landlordData['bankAccountNo'] ?? '',
      accountName: landlordData['bankAccountName'] ?? landlordData['name'] ?? 'Chủ trọ',
      amount: amount,
      content: content,
    );
  }
}
