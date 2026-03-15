import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:room_rental_app/ai/openAI_service.dart';
import 'package:room_rental_app/ai_logic/chat_ai_logic_room.dart';
import 'package:room_rental_app/ai_logic/chat_ai_logic_invoice.dart';
import 'package:room_rental_app/ai_logic/chat_ai_logic_contract.dart';

class ChatAiScreen extends StatefulWidget {
  const ChatAiScreen({super.key});
  @override
  State<ChatAiScreen> createState() => _ChatAiScreenState();
}

class _ChatAiScreenState extends State<ChatAiScreen> {
  final TextEditingController _controller = TextEditingController();
  final List<Map<String, String>> _messages = [];
  bool _isLoading = false;

  void _sendMessage() async {
    if (_controller.text.trim().isEmpty || _isLoading) return;

    final userText = _controller.text.trim();
    setState(() {
      _messages.add({'role': 'user', 'text': userText});
      _isLoading = true;
    });
    _controller.clear();

    String prompt = "";

    if (ChatAiLogic.isAskTotalRooms(userText)) {
      final total = await ChatAiLogic.countTotalRooms();

      prompt = """
      Bạn là trợ lý AI của chủ trọ. 
      Dưới đây là dữ liệu Firestore:
      - Tổng số phòng chủ trọ đang sở hữu: $total
      Câu hỏi: "$userText"
      Hãy trả lời rõ ràng và tự nhiên.
      """;
    }

    else if (ChatAiLogic.isAskAvailableRooms(userText)) {
      final count = await ChatAiLogic.countAvailableRooms();

      prompt = """
      Bạn là trợ lý AI của chủ trọ.
      Dữ liệu Firestore:
      - Số phòng chưa thuê: $count
      Câu hỏi của người dùng: "$userText"
      Hãy trả lời ngắn gọn, tự nhiên, đúng số liệu và thân thiện.
      """;
    }

    else if (ChatAiLogic.isAskMaintainRoom(userText)) {
      final maintain = await ChatAiLogic.countMaintainRooms();

      prompt = """
      Bạn là trợ lý AI của chủ trọ.
      Dữ liệu Firestore:
      - Số phòng đang trong quá trình bảo trì: $maintain
      Câu hỏi của người dùng: "$userText"
      Hãy trả lời ngắn gọn, tự nhiên, đúng số liệu và thân thiện.
      """;
    }

    else if (ChatAiLogic.isAskApprovedRooms(userText)) {
      final approved = await ChatAiLogic.countRoomsByApproval("approved");

      prompt = """
      Bạn là trợ lý AI của chủ trọ.
      Dữ liệu Firestore:
      - Số phòng đã được duyệt: $approved
      Câu hỏi: "$userText"
      Hãy trả lời ngắn gọn, tự nhiên, đúng số liệu và thân thiện.
      """;
    }

    else if (ChatAiLogic.isAskPendingRooms(userText)) {
      final pending = await ChatAiLogic.countRoomsByApproval("pending");

      prompt = """
      Bạn là trợ lý AI của chủ trọ.
      Dữ liệu Firestore:
      - Số phòng đang chờ duyệt: $pending
      Câu hỏi: "$userText"
      Hãy trả lời ngắn gọn, tự nhiên, đúng số liệu và thân thiện.
      """;
    }

    else if (ChatAiLogic.isAskRejectedRooms(userText)) {
      final rejected = await ChatAiLogic.countRoomsByApproval("rejected");

      prompt = """
      Bạn là trợ lý AI của chủ trọ.
      Dữ liệu Firestore:
      - Số phòng bị từ chối: $rejected
      Câu hỏi: "$userText"
      Hãy trả lời ngắn gọn, tự nhiên, đúng số liệu và thân thiện.
      """;
    }

    else if (ChatAiLogic.isAskRentedRoom(userText)) {
      final total = await ChatAiLogic.countTotalRooms();
      final rented = total - await ChatAiLogic.countAvailableRooms();

      prompt = """
      Bạn là trợ lý AI của chủ trọ.
      Dữ liệu Firestore:
      - Số phòng đã thuê: $rented
      Câu hỏi của người dùng: "$userText"
      Hãy trả lời ngắn gọn, tự nhiên, đúng số liệu và thân thiện.
      """;
    }

    else if (ChatAiInvoiceLogic.isAskOverdueInvoices(userText)) {
      final invoices = await ChatAiInvoiceLogic.getOverdueInvoices();

      String info = invoices.isEmpty
          ? 'Không có phòng nào đang quá hạn hóa đơn.'
          : invoices.map((i) => '''
    • Phòng ${i.roomId}
      - Khách: ${i.tenantName}
      - Hạn: ${DateFormat('dd/MM/yyyy').format(i.dueDate)}
    ''').join('\n');

      prompt = '''
    Bạn là trợ lý AI cho chủ trọ.
    Danh sách phòng quá hạn:
    $info
    Hãy trả lời ngắn gọn, tự nhiên, đúng số liệu và thân thiện.
    ''';
    }

    else if (ChatAiInvoiceLogic.isAskUpcomingInvoices(userText)) {
      final invoices = await ChatAiInvoiceLogic.getUpcomingInvoices();

      String info = invoices.isEmpty
          ? 'Không có phòng nào sắp đến hạn trong 3 ngày tới.'
          : invoices.map((i) => '''
    • Phòng ${i.roomId}
      - Khách: ${i.tenantName}
      - Hạn: ${DateFormat('dd/MM/yyyy').format(i.dueDate)}
    ''').join('\n');

      prompt = '''
    Bạn là trợ lý AI cho chủ trọ.
    Danh sách phòng sắp đến hạn:
    $info
    Hãy trả lời ngắn gọn, tự nhiên, đúng số liệu và thân thiện.
    ''';
    }

    else if (ChatAiInvoiceLogic.isAskPaidInvoicesThisMonth(userText)) {
      final invoices = await ChatAiInvoiceLogic.getPaidInvoicesThisMonth();

      String info = invoices.isEmpty
          ? 'Chưa có phòng nào đã nộp hóa đơn trong tháng này.'
          : invoices.map((i) => '''
    • Phòng ${i.roomId}
      - Khách: ${i.tenantName}
    ''').join('\n');

      prompt = '''
    Bạn là trợ lý AI cho chủ trọ.
    Danh sách phòng đã nộp tiền trong tháng:
    $info
    Hãy trả lời ngắn gọn, tự nhiên, đúng số liệu và thân thiện.
    ''';
    }

    else if (ChatAiContractLogic.isAskExpiredContract(userText)) {
      final contracts = await ChatAiContractLogic.getExpiredContracts();

      String info = contracts.isEmpty
          ? 'Không có hợp đồng nào đã hết hạn.'
          : contracts.map((c) => '''
    • Phòng ${c.roomNumber ?? c.roomId}
      - Khách: ${c.tenantName}
      - Ngày hết hạn: ${DateFormat('dd/MM/yyyy').format(c.endDate)}
    ''').join('\n');

      prompt = '''
    Bạn là trợ lý AI của chủ trọ.
    Danh sách hợp đồng đã hết hạn:
    $info
    Hãy trả lời ngắn gọn, tự nhiên, đúng số liệu và thân thiện.
    ''';
    }

    else if (ChatAiContractLogic.isAskNearExpiredContract(userText)) {
      final contracts = await ChatAiContractLogic.getNearExpiredContracts();

      String info = contracts.isEmpty
          ? 'Không có hợp đồng nào sắp hết hạn trong vòng 1 tháng.'
          : contracts.map((c) => '''
    • Phòng ${c.roomNumber ?? c.roomId}
      - Khách: ${c.tenantName}
      - Ngày hết hạn: ${DateFormat('dd/MM/yyyy').format(c.endDate)}
    ''').join('\n');

      prompt = '''
    Bạn là trợ lý AI của chủ trọ.
    Danh sách hợp đồng sắp hết hạn (trước 1 tháng):
    $info
    Hãy trả lời ngắn gọn, tự nhiên, đúng số liệu và thân thiện.
    ''';
    }

    else if (ChatAiContractLogic.isAskCanceledContract(userText)) {
      final contracts = await ChatAiContractLogic.getCanceledContracts();

      String info = contracts.isEmpty
          ? 'Không có hợp đồng nào đã bị huỷ.'
          : contracts.map((c) => '''
    • Phòng ${c.roomNumber ?? c.roomId}
      - Khách: ${c.tenantName}
      - Thời gian: ${DateFormat('dd/MM/yyyy').format(c.startDate)}
        → ${DateFormat('dd/MM/yyyy').format(c.endDate)}
    ''').join('\n');

      prompt = '''
    Bạn là trợ lý AI của chủ trọ.
    Danh sách hợp đồng đã bị huỷ:
    $info
    Hãy trả lời ngắn gọn, tự nhiên, đúng số liệu và thân thiện.
    ''';
    }

    else if (ChatAiContractLogic.isAskActiveContracts(userText)) {
      final contracts = await ChatAiContractLogic.getActiveContracts();

      String info = contracts.isEmpty
          ? 'Hiện tại không có hợp đồng nào đang hoạt động.'
          : contracts.map((c) => '''
    • Phòng ${c.roomNumber ?? c.roomId}
      - Người thuê: ${c.tenantName}
      - SĐT: ${c.tenantPhone}
      - Hiệu lực đến: ${DateFormat('dd/MM/yyyy').format(c.endDate)}
    ''').join('\n');

      prompt = '''
    Bạn là trợ lý AI của chủ trọ.
    Dữ liệu hợp đồng:
    - Tổng số hợp đồng đang hoạt động: ${contracts.length}

    Danh sách người thuê:
    $info

    Hãy trả lời ngắn gọn, tự nhiên, đúng số liệu và thân thiện.
    ''';
    }

    else if (userText.toLowerCase().contains("phong re nhat") ||
        userText.toLowerCase().contains("phong gia thap nhat") ||
        userText.toLowerCase().contains("phong co gia thue thap nhat")) {
      final cheapestRooms = await ChatAiLogic.getCheapestRooms();

      String roomsInfo = "";

      if (cheapestRooms.isEmpty) {
        roomsInfo = "Không tìm thấy phòng giá rẻ nào trong hệ thống.";
      } else {
        for (var r in cheapestRooms) {
          roomsInfo += """
        *Phòng:* ${r['title']}
        *Giá:* ${r['price']} VND
        *Trạng thái:* ${r['status']}
        *Mô tả:* ${r['description']}
      """;
        }
      }

      prompt = """
      Bạn là trợ lý AI của chủ trọ.
      Dữ liệu Firestore:
      - Các phòng rẻ nhất:
      $roomsInfo
      Câu hỏi của người dùng: "$userText"
      Hãy trả lời ngắn gọn, tự nhiên, đúng số liệu và thân thiện.
      """;
    }

    else if (userText.toLowerCase().contains("phong dat nhat") ||
        userText.toLowerCase().contains("phong gia cao nhat") ||
        userText.toLowerCase().contains("phong co gia thue cao nhat")) {
      final expensiveRooms = await ChatAiLogic.getExpensiveRooms();

      String roomsInfo = "";

      if (expensiveRooms.isEmpty) {
        roomsInfo = "Không tìm thấy phòng giá rẻ nào trong hệ thống.";
      } else {
        for (var r in expensiveRooms) {
          roomsInfo += """
        *Phòng:* ${r['title']}
        *Giá:* ${r['price']} VND
        *Trạng thái:* ${r['status']}
        *Mô tả:* ${r['description']}
      """;
        }
      }

      prompt = """
      Bạn là trợ lý AI của chủ trọ.
      Dữ liệu Firestore:
      - Các phòng đắt nhất:
      $roomsInfo
      Câu hỏi của người dùng: "$userText"
      Hãy trả lời ngắn gọn, tự nhiên, đúng số liệu và thân thiện.
      """;
    }

    else {
      prompt = """
      Bạn là trợ lý AI cho chủ trọ Việt Nam.
      Trả lời ngắn gọn, tự nhiên.
      Câu hỏi: "$userText"
      """;
    }

    final aiResponse = await OpenAIService.generateResponse(prompt: prompt);

    setState(() {
      _messages.add({'role': 'ai', 'text': aiResponse});
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Trợ lý AI'),
        backgroundColor: Colors.orange,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_forever),
            onPressed: () => setState(() => _messages.clear()),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: _messages.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        CircleAvatar(
                          radius: 50,
                          backgroundColor: Colors.orange.shade100,
                          child: const Icon(Icons.smart_toy, size: 60, color: Colors.orange),
                        ),
                        const SizedBox(height: 20),
                        const Text(
                          'Chào chủ trọ! 👋\nHỏi mình bất cứ gì nhé!',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 18, color: Colors.grey),
                        ),
                        const SizedBox(height: 10),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _messages.length + (_isLoading ? 1 : 0),
                    itemBuilder: (context, index) {
                      if (_isLoading && index == _messages.length) {
                        return const Align(
                          alignment: Alignment.centerLeft,
                          child: Padding(
                            padding: EdgeInsets.only(left: 16, top: 8),
                            child: Row(
                              children: [
                                CircularProgressIndicator(strokeWidth: 2),
                                SizedBox(width: 12),
                                Text('AI đang suy nghĩ...'),
                              ],
                            ),
                          ),
                        );
                      }

                      final msg = _messages[index];
                      final isUser = msg['role'] == 'user';

                      return Align(
                        alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
                        child: Container(
                          margin: const EdgeInsets.symmetric(vertical: 6),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: isUser ? Colors.orange.shade100 : Colors.grey.shade100,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.75),
                          child: Text(
                            msg['text']!,
                            style: TextStyle(
                              fontSize: 16,
                              color: isUser ? Colors.orange.shade900 : Colors.black87,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),

          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [BoxShadow(color: Colors.grey.shade300, blurRadius: 10)],
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    decoration: InputDecoration(
                      hintText: 'Nhập câu hỏi...',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(30)),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                    ),
                    onSubmitted: (_) => _sendMessage(),
                  ),
                ),
                const SizedBox(width: 12),
                FloatingActionButton(
                  backgroundColor: Colors.orange,
                  onPressed: _sendMessage,
                  child: const Icon(Icons.send, color: Colors.white),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}