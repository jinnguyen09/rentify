import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'package:month_picker_dialog/month_picker_dialog.dart';
import 'dart:math' as math;
import 'package:cloud_firestore/cloud_firestore.dart';

class ExpenseScreen extends StatefulWidget {
  const ExpenseScreen({super.key});

  @override
  State<ExpenseScreen> createState() => _ExpenseScreenState();
}

class _ExpenseScreenState extends State<ExpenseScreen>
    with TickerProviderStateMixin {
  // --- FIREBASE SETUP ---
  final CollectionReference _txnCollection = FirebaseFirestore.instance
      .collection('transactions');

  // --- LOCAL STATE ---
  // Danh mục vẫn lưu local trong ví dụ này
  List<Map<String, dynamic>> categories = [
    {
      "name": "Tất cả",
      "icon": Icons.list,
      "color": Colors.grey,
      "defaultType": "expense",
    },
    {
      "name": "Ăn uống",
      "icon": Icons.restaurant,
      "color": Colors.orange,
      "defaultType": "expense",
    },
    {
      "name": "Đi lại",
      "icon": Icons.directions_bike,
      "color": Colors.blue,
      "defaultType": "expense",
    },
    {
      "name": "Mua sắm",
      "icon": Icons.shopping_bag,
      "color": Colors.purple,
      "defaultType": "expense",
    },
    {
      "name": "Nhà trọ",
      "icon": Icons.home,
      "color": Colors.green,
      "defaultType": "expense",
    },
    {
      "name": "Giải trí",
      "icon": Icons.movie,
      "color": Colors.indigo,
      "defaultType": "expense",
    },
    {
      "name": "Khác",
      "icon": Icons.more_horiz,
      "color": Colors.grey,
      "defaultType": "expense",
    },
    {
      "name": "Lương",
      "icon": Icons.attach_money,
      "color": Colors.lightGreen,
      "defaultType": "income",
    },
  ];

  int _filterCategoryIndex = 0;
  DateTimeRange? _filterDateRange;

  late TabController _mainTabController;

  int _chartTimeMode = 1;
  DateTime _chartMonth = DateTime.now();
  int _chartYear = DateTime.now().year;
  DateTimeRange? _chartCustomRange;

  final NumberFormat _fmt = NumberFormat.currency(
    locale: 'vi_VN',
    symbol: '',
    decimalDigits: 0,
  );

  @override
  void initState() {
    super.initState();
    _mainTabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _mainTabController.dispose();
    super.dispose();
  }

  // --- HELPER FORMATTING ---

  String _formatDateTime(DateTime dt) {
    final d = dt.toLocal();
    final day = d.day.toString().padLeft(2, '0');
    final month = d.month.toString().padLeft(2, '0');
    final year = d.year.toString();
    final hour = d.hour.toString().padLeft(2, '0');
    final minute = d.minute.toString().padLeft(2, '0');
    return "$day/$month/$year $hour:$minute";
  }

  String _stripFormatting(String s) => s.replaceAll(RegExp('[^0-9]'), '');

  String _formatWithCommas(String digits) {
    if (digits.isEmpty) return '';
    final n = int.tryParse(digits) ?? 0;
    return NumberFormat.decimalPattern('vi_VN').format(n);
  }

  String chartTimeLabel() {
    if (_chartTimeMode == 0) return 'Tất cả';
    if (_chartTimeMode == 1) return DateFormat('MM/yyyy').format(_chartMonth);
    if (_chartTimeMode == 2) return 'Năm $_chartYear';
    if (_chartTimeMode == 3 && _chartCustomRange != null) {
      final a = DateFormat('dd/MM/yyyy').format(_chartCustomRange!.start);
      final b = DateFormat('dd/MM/yyyy').format(_chartCustomRange!.end);
      return '$a → $b';
    }
    return 'Tùy chọn';
  }

  // --- FIREBASE LOGIC ---

  Future<void> _upsertTransaction({
    String? id,
    required String title,
    required double amount,
    required DateTime time,
    required int categoryIndex,
    required String type,
  }) async {
    final data = {
      'title': title,
      'amount': amount,
      'time': Timestamp.fromDate(time),
      'categoryIndex': categoryIndex,
      'type': type,
    };

    if (id == null) {
      await _txnCollection.add(data);
    } else {
      await _txnCollection.doc(id).update(data);
    }
  }

  Future<void> _deleteTransaction(String id) async {
    await _txnCollection.doc(id).delete();
  }

  // --- DATA PROCESSING LOGIC ---

  List<Map<String, dynamic>> _applyFilters(List<Map<String, dynamic>> rawData) {
    return rawData.where((t) {
      if (_filterCategoryIndex > 0 &&
          t['categoryIndex'] != _filterCategoryIndex)
        return false;
      if (_filterDateRange != null) {
        final time = (t['time'] as DateTime);
        if (time.isBefore(_filterDateRange!.start) ||
            time.isAfter(_filterDateRange!.end))
          return false;
      }
      return true;
    }).toList();
  }

  List<Map<String, dynamic>> _transactionsForChart(
    List<Map<String, dynamic>> baseData,
  ) {
    if (_chartTimeMode == 0) {
      return baseData;
    } else if (_chartTimeMode == 1) {
      return baseData.where((t) {
        final dt = t['time'] as DateTime;
        return dt.month == _chartMonth.month && dt.year == _chartMonth.year;
      }).toList();
    } else if (_chartTimeMode == 2) {
      return baseData.where((t) {
        final dt = t['time'] as DateTime;
        return dt.year == _chartYear;
      }).toList();
    } else {
      if (_chartCustomRange == null) return baseData;
      return baseData.where((t) {
        final dt = t['time'] as DateTime;
        return !dt.isBefore(_chartCustomRange!.start) &&
            !dt.isAfter(_chartCustomRange!.end);
      }).toList();
    }
  }

  Map<String, double> _categoryDistribution(
    List<Map<String, dynamic>> source, {
    String? type,
  }) {
    final Map<String, double> out = {};
    for (final t in source) {
      if (type != null && t['type'] != type) continue;
      final idx = t['categoryIndex'] as int;
      final name = (idx >= 0 && idx < categories.length)
          ? categories[idx]['name'] as String
          : 'Khác';
      out[name] = (out[name] ?? 0.0) + (t['amount'] as double);
    }
    return out;
  }

  // --- PICKERS ---

  Future<void> _pickDateRange() async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year - 10),
      lastDate: DateTime(now.year + 10),
      initialDateRange:
          _filterDateRange ??
          DateTimeRange(
            start: now.subtract(const Duration(days: 30)),
            end: now,
          ),
    );
    if (picked != null) {
      setState(() {
        _filterDateRange = DateTimeRange(
          start: DateTime(
            picked.start.year,
            picked.start.month,
            picked.start.day,
          ),
          end: DateTime(
            picked.end.year,
            picked.end.month,
            picked.end.day,
            23,
            59,
            59,
          ),
        );
      });
    }
  }

  Future<void> _pickChartMonth() async {
    final picked = await showMonthPicker(
      context: context,
      initialDate: _chartMonth,
      firstDate: DateTime(DateTime.now().year - 10),
      lastDate: DateTime(DateTime.now().year + 10),
    );
    if (picked != null) {
      setState(() {
        _chartMonth = picked;
        _chartTimeMode = 1;
      });
    }
  }

  Future<void> _pickChartYear() async {
    final selected = await showDialog<int>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: const Text('Chọn năm'),
          content: SizedBox(
            width: 300,
            height: 300,
            child: YearPicker(
              firstDate: DateTime(DateTime.now().year - 50),
              lastDate: DateTime(DateTime.now().year + 50),
              selectedDate: DateTime(_chartYear),
              onChanged: (date) {
                Navigator.of(ctx).pop(date.year);
              },
            ),
          ),
        );
      },
    );
    if (selected != null) {
      setState(() {
        _chartYear = selected;
        _chartTimeMode = 2;
      });
    }
  }

  Future<void> _pickChartCustomRange() async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year - 10),
      lastDate: DateTime(now.year + 10),
      initialDateRange:
          _chartCustomRange ??
          DateTimeRange(
            start: now.subtract(const Duration(days: 30)),
            end: now,
          ),
    );
    if (picked != null) {
      setState(() {
        _chartCustomRange = DateTimeRange(
          start: DateTime(
            picked.start.year,
            picked.start.month,
            picked.start.day,
          ),
          end: DateTime(
            picked.end.year,
            picked.end.month,
            picked.end.day,
            23,
            59,
            59,
          ),
        );
        _chartTimeMode = 3;
      });
    }
  }

  void _clearFilters() {
    setState(() {
      _filterCategoryIndex = 0;
      _filterDateRange = null;
    });
  }

  // --- DIALOGS & MANAGERS ---

  void _openCategoryManager() {
    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setStateDialog) {
            Future<void> _editCategory({int? index}) async {
              final isEdit = index != null;
              final nameCtrl = TextEditingController(
                text: isEdit ? categories[index!]['name'] : '',
              );
              Color chosenColor = isEdit
                  ? categories[index!]['color'] as Color
                  : Colors.orange;
              IconData chosenIcon = isEdit
                  ? categories[index!]['icon'] as IconData
                  : Icons.category;
              String defaultType = isEdit
                  ? categories[index!]['defaultType'] as String
                  : 'expense';

              await showDialog(
                context: ctx,
                builder: (ctx2) {
                  return AlertDialog(
                    title: Text(isEdit ? 'Sửa danh mục' : 'Thêm danh mục'),
                    content: SingleChildScrollView(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          TextField(
                            controller: nameCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Tên danh mục',
                            ),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            children:
                                [
                                      Colors.orange,
                                      Colors.blue,
                                      Colors.purple,
                                      Colors.green,
                                      Colors.indigo,
                                      Colors.grey,
                                    ]
                                    .map(
                                      (c) => _colorChoice(
                                        c,
                                        chosenColor,
                                        (newC) => chosenColor = newC,
                                        ctx2,
                                      ),
                                    )
                                    .toList(),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            children:
                                [
                                      Icons.restaurant,
                                      Icons.directions_bike,
                                      Icons.shopping_bag,
                                      Icons.home,
                                      Icons.movie,
                                      Icons.attach_money,
                                      Icons.more_horiz,
                                    ]
                                    .map(
                                      (ic) => _iconChoice(
                                        ic,
                                        chosenIcon,
                                        (newIc) => chosenIcon = newIc,
                                        ctx2,
                                      ),
                                    )
                                    .toList(),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              const Text('Mặc định:'),
                              const SizedBox(width: 8),
                              ChoiceChip(
                                label: const Text('Chi'),
                                selected: defaultType == 'expense',
                                onSelected: (v) => defaultType = 'expense',
                                selectedColor: Colors.red.shade100,
                              ),
                              const SizedBox(width: 8),
                              ChoiceChip(
                                label: const Text('Thu'),
                                selected: defaultType == 'income',
                                onSelected: (v) => defaultType = 'income',
                                selectedColor: Colors.green.shade100,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx2),
                        child: const Text('Hủy'),
                      ),
                      ElevatedButton(
                        onPressed: () {
                          final nm = nameCtrl.text.trim();
                          if (nm.isEmpty) return;
                          setState(() {
                            final newItem = {
                              'name': nm,
                              'icon': chosenIcon,
                              'color': chosenColor,
                              'defaultType': defaultType,
                            };
                            if (isEdit) {
                              categories[index!] = newItem;
                            } else {
                              categories.add(newItem);
                            }
                          });
                          Navigator.pop(ctx2);
                        },
                        child: const Text('Lưu'),
                      ),
                    ],
                  );
                },
              );
              setStateDialog(() {});
            }

            return AlertDialog(
              title: const Text('Quản lý danh mục'),
              content: SizedBox(
                width: 400,
                height: 300,
                child: ListView.builder(
                  itemCount: categories.length,
                  itemBuilder: (context, i) {
                    final c = categories[i];
                    return ListTile(
                      leading: Icon(c['icon'], color: c['color']),
                      title: Text(c['name']),
                      trailing: IconButton(
                        icon: const Icon(Icons.edit),
                        onPressed: () => _editCategory(index: i),
                      ),
                    );
                  },
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => _editCategory(index: null),
                  child: const Text('Thêm mới'),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Đóng'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _colorChoice(
    Color color,
    Color chosen,
    void Function(Color) onChoose,
    BuildContext ctx,
  ) {
    return GestureDetector(
      onTap: () {
        onChoose(color);
        Navigator.pop(ctx);
      },
      child: CircleAvatar(
        radius: 16,
        backgroundColor: color,
        child: chosen == color
            ? const Icon(Icons.check, color: Colors.white, size: 16)
            : null,
      ),
    );
  }

  Widget _iconChoice(
    IconData icon,
    IconData chosen,
    void Function(IconData) onChoose,
    BuildContext ctx,
  ) {
    return GestureDetector(
      onTap: () {
        onChoose(icon);
        Navigator.pop(ctx);
      },
      child: CircleAvatar(
        radius: 16,
        backgroundColor: Colors.grey.shade200,
        child: Icon(
          icon,
          size: 16,
          color: chosen == icon ? Colors.black : Colors.grey,
        ),
      ),
    );
  }

  void _showTransactionDialog({Map<String, dynamic>? existing}) {
    final isEdit = existing != null;
    final String? docId = isEdit ? existing['id'] as String : null;

    final titleCtrl = TextEditingController(text: existing?['title'] ?? '');
    final amountController = TextEditingController(
      text: existing != null ? _fmt.format(existing['amount']) : '',
    );

    int selectedCategory =
        existing?['categoryIndex'] ?? (categories.length > 1 ? 1 : 0);
    String selectedType =
        existing?['type'] ??
        (categories[selectedCategory]['defaultType'] as String? ?? 'expense');

    amountController.addListener(() {
      final text = amountController.text;
      final plain = _stripFormatting(text);
      if (plain.isEmpty) {
        if (text.isNotEmpty) {
          amountController.value = const TextEditingValue(
            text: '',
            selection: TextSelection.collapsed(offset: 0),
          );
        }
        return;
      }
      final formatted = _formatWithCommas(plain);
      if (formatted != text) {
        final selectionIndexFromRight =
            text.length - amountController.selection.end;
        amountController.value = TextEditingValue(
          text: formatted,
          selection: TextSelection.collapsed(
            offset: math.max(0, formatted.length - selectionIndexFromRight),
          ),
        );
      }
    });

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setStateDialog) {
            return AlertDialog(
              title: Text(isEdit ? 'Sửa giao dịch' : 'Thêm giao dịch'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        ChoiceChip(
                          label: const Text('Chi'),
                          selected: selectedType == 'expense',
                          onSelected: (v) =>
                              setStateDialog(() => selectedType = 'expense'),
                          selectedColor: Colors.red.shade100,
                        ),
                        const SizedBox(width: 8),
                        ChoiceChip(
                          label: const Text('Thu'),
                          selected: selectedType == 'income',
                          onSelected: (v) =>
                              setStateDialog(() => selectedType = 'income'),
                          selectedColor: Colors.green.shade100,
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<int>(
                      value: selectedCategory,
                      decoration: const InputDecoration(labelText: "Danh mục"),
                      items: List.generate(categories.length, (i) {
                        return DropdownMenuItem(
                          value: i,
                          child: Row(
                            children: [
                              Icon(
                                categories[i]['icon'],
                                color: categories[i]['color'],
                              ),
                              const SizedBox(width: 8),
                              Text(categories[i]['name']),
                            ],
                          ),
                        );
                      }),
                      onChanged: (v) {
                        setStateDialog(() {
                          selectedCategory = v ?? 0;
                          selectedType =
                              categories[selectedCategory]['defaultType']
                                  as String? ??
                              selectedType;
                        });
                      },
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: titleCtrl,
                      decoration: const InputDecoration(labelText: "Nội dung"),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: amountController,
                      decoration: const InputDecoration(labelText: "Số tiền"),
                      keyboardType: TextInputType.number,
                    ),
                  ],
                ),
              ),
              actions: [
                if (isEdit)
                  TextButton(
                    onPressed: () async {
                      if (docId != null) {
                        await _deleteTransaction(docId);
                        Navigator.pop(context);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Đã xóa giao dịch')),
                        );
                      }
                    },
                    child: const Text(
                      'Xóa',
                      style: TextStyle(color: Colors.red),
                    ),
                  ),
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Hủy'),
                ),
                ElevatedButton(
                  onPressed: () async {
                    final title = titleCtrl.text.trim();
                    final amountPlain = _stripFormatting(amountController.text);
                    final amount = double.tryParse(amountPlain) ?? 0.0;
                    if (title.isEmpty || amount <= 0) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Vui lòng nhập hợp lệ')),
                      );
                      return;
                    }

                    await _upsertTransaction(
                      id: docId,
                      title: title,
                      amount: amount,
                      time: isEdit
                          ? (existing['time'] as DateTime)
                          : DateTime.now(),
                      categoryIndex: selectedCategory,
                      type: selectedType,
                    );

                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(isEdit ? 'Đã cập nhật' : 'Đã thêm'),
                      ),
                    );
                  },
                  child: Text(isEdit ? 'Lưu' : 'Thêm'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // --- BUILD UI ---

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Quản lý thu - chi'),
        backgroundColor: Colors.red,
        actions: [
          IconButton(
            icon: const Icon(Icons.category),
            onPressed: _openCategoryManager,
          ),
          IconButton(
            icon: const Icon(Icons.filter_alt_outlined),
            onPressed: () {
              showModalBottomSheet(
                context: context,
                builder: (ctx) {
                  return Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: const [
                            Icon(Icons.filter_list),
                            SizedBox(width: 8),
                            Text('Bộ lọc'),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          children: List.generate(categories.length, (i) {
                            return ChoiceChip(
                              label: Text(categories[i]['name']),
                              selected: _filterCategoryIndex == i,
                              onSelected: (v) => setState(() {
                                _filterCategoryIndex = v ? i : 0;
                                Navigator.pop(context);
                              }),
                            );
                          }),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            const Icon(Icons.calendar_month, size: 18),
                            const SizedBox(width: 8),
                            Text(
                              _filterDateRange == null
                                  ? 'Tất cả thời gian'
                                  : '${_formatDateTime(_filterDateRange!.start)} → ${_formatDateTime(_filterDateRange!.end)}',
                            ),
                            const Spacer(),
                            TextButton(
                              onPressed: _pickDateRange,
                              child: const Text('Chọn ngày'),
                            ),
                            TextButton(
                              onPressed: () {
                                _clearFilters();
                                Navigator.pop(context);
                              },
                              child: const Text('Xóa bộ lọc'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              );
            },
          ),
        ],
        bottom: TabBar(
          controller: _mainTabController,
          tabs: const [
            Tab(icon: Icon(Icons.list), text: 'Danh sách'),
            Tab(icon: Icon(Icons.pie_chart), text: 'Biểu đồ'),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: Colors.red,
        child: const Icon(Icons.add, color: Colors.white),
        onPressed: () => _showTransactionDialog(),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: _txnCollection.orderBy('time', descending: true).snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError)
            return Center(child: Text('Lỗi: ${snapshot.error}'));
          if (snapshot.connectionState == ConnectionState.waiting)
            return const Center(child: CircularProgressIndicator());

          final List<Map<String, dynamic>> allTransactions = snapshot.data!.docs
              .map((doc) {
                final data = doc.data() as Map<String, dynamic>;
                return {
                  'id': doc.id,
                  'title': data['title'] ?? '',
                  'amount': (data['amount'] ?? 0).toDouble(),
                  'time': (data['time'] as Timestamp).toDate(),
                  'categoryIndex': data['categoryIndex'] ?? 0,
                  'type': data['type'] ?? 'expense',
                };
              })
              .toList();

          final filtered = _applyFilters(allTransactions);
          final periodTransactions = _transactionsForChart(filtered);
          final incomePie = _categoryDistribution(
            periodTransactions.where((t) => t['type'] == 'income').toList(),
          );
          final expensePie = _categoryDistribution(
            periodTransactions.where((t) => t['type'] == 'expense').toList(),
          );

          final filteredIncome = filtered
              .where((t) => t['type'] == 'income')
              .toList();
          final filteredExpense = filtered
              .where((t) => t['type'] == 'expense')
              .toList();
          final incomeTotal = filteredIncome.fold<double>(
            0.0,
            (s, t) => s + (t['amount'] as double),
          );
          final expenseTotal = filteredExpense.fold<double>(
            0.0,
            (s, t) => s + (t['amount'] as double),
          );

          final totalIncomeAll = allTransactions
              .where((t) => t['type'] == 'income')
              .fold(0.0, (s, t) => s + (t['amount'] as double));
          final totalExpenseAll = allTransactions
              .where((t) => t['type'] == 'expense')
              .fold(0.0, (s, t) => s + (t['amount'] as double));
          final netAll = totalIncomeAll - totalExpenseAll;

          return TabBarView(
            controller: _mainTabController,
            children: [
              // --- LIST VIEW ---
              Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    color: Colors.red.shade50,
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            children: [
                              const Text(
                                'Tổng thu',
                                style: TextStyle(fontSize: 12),
                              ),
                              Text(
                                '${_fmt.format(totalIncomeAll)} VND',
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.green,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Expanded(
                          child: Column(
                            children: [
                              const Text(
                                'Tổng chi',
                                style: TextStyle(fontSize: 12),
                              ),
                              Text(
                                '${_fmt.format(totalExpenseAll)} VND',
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.red,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Expanded(
                          child: Column(
                            children: [
                              const Text(
                                'Còn lại',
                                style: TextStyle(fontSize: 12),
                              ),
                              Text(
                                '${_fmt.format(netAll)} VND',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: netAll >= 0
                                      ? Colors.green
                                      : Colors.red,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(
                    height: 56,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 8,
                      ),
                      itemCount: categories.length + 1,
                      itemBuilder: (context, idx) {
                        if (idx == 0) {
                          return Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: ActionChip(
                              label: const Text('Chọn ngày'),
                              avatar: const Icon(
                                Icons.calendar_today,
                                size: 16,
                              ),
                              onPressed: _pickDateRange,
                            ),
                          );
                        }
                        final i = idx - 1;
                        return Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: ChoiceChip(
                            label: Text(categories[i]['name']),
                            avatar: Icon(
                              categories[i]['icon'],
                              size: 18,
                              color: categories[i]['color'],
                            ),
                            selected: _filterCategoryIndex == i,
                            onSelected: (v) => setState(
                              () => _filterCategoryIndex = v ? i : 0,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  Expanded(
                    child: SingleChildScrollView(
                      child: Column(
                        children: [
                          _buildSectionHeader(
                            'Thu nhập',
                            incomeTotal,
                            Colors.green,
                            Icons.arrow_downward,
                          ),
                          if (filteredIncome.isEmpty)
                            _buildEmptyState()
                          else
                            _buildTransactionList(filteredIncome),
                          const SizedBox(height: 8),
                          _buildSectionHeader(
                            'Chi tiêu',
                            expenseTotal,
                            Colors.red,
                            Icons.arrow_upward,
                          ),
                          if (filteredExpense.isEmpty)
                            _buildEmptyState()
                          else
                            _buildTransactionList(filteredExpense),
                          const SizedBox(height: 24),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              // --- CHART VIEW ---
              SingleChildScrollView(
                child: Column(
                  children: [
                    const SizedBox(height: 10),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12.0),
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            ChoiceChip(
                              label: const Text('Tất cả'),
                              selected: _chartTimeMode == 0,
                              onSelected: (v) =>
                                  setState(() => _chartTimeMode = 0),
                            ),
                            const SizedBox(width: 8),
                            ChoiceChip(
                              label: const Text('Theo tháng'),
                              selected: _chartTimeMode == 1,
                              onSelected: (v) => v
                                  ? _pickChartMonth()
                                  : setState(() => _chartTimeMode = 1),
                            ),
                            const SizedBox(width: 8),
                            ChoiceChip(
                              label: const Text('Theo năm'),
                              selected: _chartTimeMode == 2,
                              onSelected: (v) => v
                                  ? _pickChartYear()
                                  : setState(() => _chartTimeMode = 2),
                            ),
                            const SizedBox(width: 8),
                            ChoiceChip(
                              label: const Text('Tùy chọn'),
                              selected: _chartTimeMode == 3,
                              onSelected: (v) => v
                                  ? _pickChartCustomRange()
                                  : setState(() => _chartTimeMode = 3),
                            ),
                            const SizedBox(width: 16),
                            Text(
                              chartTimeLabel(),
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    _buildPieCard(incomePie, 'Phân bố Thu'),
                    _buildPieCard(expensePie, 'Phân bố Chi'),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildSectionHeader(
    String title,
    double amount,
    Color color,
    IconData icon,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      color: Colors.grey.shade100,
      child: Row(
        children: [
          Icon(icon, color: color),
          const SizedBox(width: 8),
          Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
          const Spacer(),
          Text(
            '${_fmt.format(amount)} VND',
            style: TextStyle(fontWeight: FontWeight.bold, color: color),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 20),
      child: Center(
        child: Text(
          'Không có giao dịch.',
          style: TextStyle(color: Colors.grey.shade600),
        ),
      ),
    );
  }

  Widget _buildTransactionList(List<Map<String, dynamic>> list) {
    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: list.length,
      itemBuilder: (context, idx) {
        final t = list[idx];
        final int catIdx = t['categoryIndex'];
        final cat = (catIdx >= 0 && catIdx < categories.length)
            ? categories[catIdx]
            : categories[0];
        final bool isExpense = t['type'] == 'expense';
        return Card(
          margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: (cat['color'] as Color).withOpacity(0.12),
              child: Icon(cat['icon'], color: cat['color']),
            ),
            title: Text(
              t['title'],
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            subtitle: Text(
              '${cat['name']} • ${_formatDateTime(t['time'])}',
              style: const TextStyle(fontSize: 12),
            ),
            trailing: Text(
              '${isExpense ? "-" : "+"}${_fmt.format(t['amount'])}',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: isExpense ? Colors.red : Colors.green,
              ),
            ),
            onTap: () => _showTransactionDialog(existing: t),
          ),
        );
      },
    );
  }

  Widget _buildPieCard(Map<String, double> data, String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 6),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(8.0),
          child: _buildSinglePie(data, title),
        ),
      ),
    );
  }

  Widget _buildSinglePie(Map<String, double> dataMap, String title) {
    final entries = dataMap.entries.where((e) => e.value > 0).toList();
    if (entries.isEmpty)
      return SizedBox(
        height: 200,
        child: Center(child: Text('Không có dữ liệu $title.')),
      );
    final total = entries.fold<double>(0.0, (s, e) => s + e.value);
    int i = 0;
    return SizedBox(
      height: 260,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Text(
              title,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          Expanded(
            child: Row(
              children: [
                Expanded(
                  flex: 2,
                  child: PieChart(
                    PieChartData(
                      sections: entries.map((e) {
                        final catObj = categories.firstWhere(
                          (c) => c['name'] == e.key,
                          orElse: () => categories[0],
                        );
                        final color = catObj['color'] as Color;
                        final percent = (e.value / total) * 100;
                        return PieChartSectionData(
                          value: e.value,
                          title: '${percent.toStringAsFixed(0)}%',
                          color: color,
                          radius: 60,
                          titleStyle: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        );
                      }).toList(),
                      sectionsSpace: 4,
                      centerSpaceRadius: 28,
                    ),
                  ),
                ),
                Expanded(
                  flex: 3,
                  child: ListView(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    children: entries.map((e) {
                      final catObj = categories.firstWhere(
                        (c) => c['name'] == e.key,
                        orElse: () => categories[0],
                      );
                      final percent = total == 0
                          ? 0.0
                          : (e.value / total) * 100;
                      return ListTile(
                        dense: true,
                        leading: CircleAvatar(
                          radius: 12,
                          backgroundColor: (catObj['color'] as Color)
                              .withOpacity(0.2),
                          child: Icon(
                            catObj['icon'],
                            size: 14,
                            color: catObj['color'],
                          ),
                        ),
                        title: Text(e.key),
                        trailing: Text(
                          '${_fmt.format(e.value)} (${percent.toStringAsFixed(0)}%)',
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
