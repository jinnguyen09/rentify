import 'package:flutter/material.dart';

class PolicyScreen extends StatelessWidget {
  const PolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Điều khoản & Chính sách'),
        backgroundColor: Colors.red,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Center(
              child: Icon(Icons.policy, size: 60, color: Colors.red),
            ),
            const SizedBox(height: 16),
            const Center(
              child: Text(
                'Chính sách sử dụng Rentify',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
            ),
            const Center(
              child: Text(
                'Cập nhật lần cuối: 01/01/2026',
                style: TextStyle(color: Colors.grey, fontSize: 13),
              ),
            ),
            const SizedBox(height: 30),

            _buildSection(
              '1. Chấp thuận điều khoản',
              'Bằng việc truy cập và sử dụng ứng dụng Rentify, bạn đồng ý tuân thủ các điều khoản và điều kiện được nêu tại đây. Nếu bạn không đồng ý với bất kỳ phần nào, vui lòng ngừng sử dụng dịch vụ.',
            ),
            _buildSection(
              '2. Trách nhiệm người dùng',
              'Người dùng cam kết cung cấp thông tin chính xác khi đăng ký tài khoản. Bạn chịu trách nhiệm bảo mật mật khẩu cá nhân và các hoạt động diễn ra dưới tài khoản của mình.',
            ),
            _buildSection(
              '3. Quy định đăng tin',
              'Mọi tin đăng cho thuê phòng phải đảm bảo thông tin thật, hình ảnh đúng thực tế. Nghiêm cấm các hành vi lừa đảo, đăng thông tin giả mạo hoặc vi phạm pháp luật Việt Nam.',
            ),
            _buildSection(
              '4. Chính sách bảo mật',
              'Chúng tôi cam kết bảo mật thông tin cá nhân của bạn và chỉ sử dụng cho mục đích cải thiện dịch vụ. Chúng tôi không chia sẻ dữ liệu cho bên thứ ba khi chưa có sự đồng ý của bạn.',
            ),
            _buildSection(
              '5. Giải quyết tranh chấp',
              'Rentify chỉ đóng vai trò là nền tảng kết nối. Mọi tranh chấp giữa người thuê và người cho thuê sẽ được các bên tự thỏa thuận dựa trên hợp đồng thuê phòng đã ký kết.',
            ),
            _buildSection(
              '6. Thay đổi điều khoản',
              'Chúng tôi có quyền cập nhật các điều khoản này bất kỳ lúc nào. Thông báo về các thay đổi sẽ được gửi đến người dùng thông qua ứng dụng.',
            ),

            const SizedBox(height: 30),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Column(
                children: [
                  Text(
                    'Bạn có câu hỏi nào không?',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Nếu có thắc mắc, vui lòng liên hệ hotro@rentify.vn để được giải đáp sớm nhất.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 14, color: Colors.grey),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildSection(String title, String content) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
              color: Colors.red,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            content,
            style: const TextStyle(
              fontSize: 15,
              height: 1.5,
              color: Colors.black87,
            ),
            textAlign: TextAlign.justify,
          ),
        ],
      ),
    );
  }
}
