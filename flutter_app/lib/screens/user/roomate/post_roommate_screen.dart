import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'package:room_rental_app/providers/user_provider.dart';

class CurrencyInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (newValue.selection.baseOffset == 0) return newValue;
    String cleanText = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (cleanText.isEmpty) return newValue.copyWith(text: '');

    double value = double.parse(cleanText);
    final formatter = NumberFormat("#,###", "vi_VN");
    String newText = formatter.format(value).replaceAll(',', '.');

    return newValue.copyWith(
      text: newText,
      selection: TextSelection.collapsed(offset: newText.length),
    );
  }
}

class ExtraCost {
  TextEditingController nameController;
  TextEditingController priceController;
  ExtraCost({required String name, String price = ""})
    : nameController = TextEditingController(text: name),
      priceController = TextEditingController(text: price);
}

class PostRoommateScreen extends StatefulWidget {
  final Map<String, dynamic>? existingData;

  const PostRoommateScreen({super.key, this.existingData});

  @override
  State<PostRoommateScreen> createState() => _PostRoommateScreenState();
}

class _PostRoommateScreenState extends State<PostRoommateScreen> {
  final _formKey = GlobalKey<FormState>();

  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _streetController = TextEditingController();
  final TextEditingController _areaController = TextEditingController();
  final TextEditingController _priceController = TextEditingController();
  final TextEditingController _descController = TextEditingController();
  final TextEditingController _wardController = TextEditingController();

  String? selectedProvince;
  String? selectedDistrict;
  String? selectedGender;
  final List<ExtraCost> _extraCosts = [];
  final List<String> _selectedServices = [];
  final List<File> _selectedImages = [];
  List<String> _existingImageUrls = [];
  bool _isLoading = false;
  final ImagePicker _picker = ImagePicker();

  final List<String> _availableServices = [
    'Wifi',
    'Vệ sinh',
    'Điều hòa',
    'Tủ lạnh',
    'Máy giặt',
    'Chỗ để xe',
    'Tự do giờ giấc',
    'Bình nóng lạnh',
  ];

  final List<String> provinces = [
    'Hà Nội',
    'TP. Hồ Chí Minh',
    'Đà Nẵng',
    'Nghệ An',
    'Hải Phòng',
    'Cần Thơ',
    'Bình Dương',
    'Đồng Nai',
  ];
  final Map<String, List<String>> districts = {
    'Hà Nội': [
      'Ba Đình',
      'Cầu Giấy',
      'Đống Đa',
      'Hai Bà Trưng',
      'Hoàn Kiếm',
      'Thanh Xuân',
      'Long Biên',
      'Nam Từ Liêm',
      'Bắc Từ Liêm',
      'Hà Đông',
    ],
    'TP. Hồ Chí Minh': [
      'Quận 1',
      'Quận 3',
      'Quận 4',
      'Quận 5',
      'Quận 7',
      'Quận 10',
      'Bình Thạnh',
      'Thủ Đức',
      'Gò Vấp',
      'Tân Bình',
      'Phú Nhuận',
    ],
    'Đà Nẵng': [
      'Hải Châu',
      'Liên Chiểu',
      'Ngũ Hành Sơn',
      'Sơn Trà',
      'Thanh Khê',
      'Cẩm Lệ',
    ],
    'Nghệ An': [
      'Thành phố Vinh',
      'Thị xã Cửa Lò',
      'Thị xã Thái Hòa',
      'Thị xã Hoàng Mai',
      'Huyện Nghi Lộc',
      'Huyện Diễn Châu',
      'Huyện Quỳnh Lưu',
      'Huyện Đô Lương',
      'Huyện Nghĩa Đàn',
      'Huyện Hưng Nguyên',
      'Huyện Nam Đàn',
      'Huyện Thanh Chương',
    ],
    'Hải Phòng': [
      'Hồng Bàng',
      'Lê Chân',
      'Ngô Quyền',
      'Kiến An',
      'Hải An',
      'Đồ Sơn',
    ],
    'Cần Thơ': ['Ninh Kiều', 'Bình Thủy', 'Cái Răng', 'Ô Môn', 'Thốt Nốt'],
    'Bình Dương': ['Thủ Dầu Một', 'Thuận An', 'Dĩ An', 'Tân Uyên', 'Bến Cát'],
    'Đồng Nai': [
      'Biên Hòa',
      'Long Khánh',
      'Long Thành',
      'Nhơn Trạch',
      'Trảng Bom',
    ],
  };

  @override
  void initState() {
    super.initState();
    if (widget.existingData != null) {
      final data = widget.existingData!;
      _titleController.text = data['title'] ?? "";
      _streetController.text = data['street'] ?? "";
      _areaController.text = data['area'] ?? "";
      _priceController.text = _formatExistingPrice(data['price']);
      _descController.text = data['description'] ?? "";
      _wardController.text = data['ward'] ?? "";
      selectedProvince = data['province'];
      selectedDistrict = data['district'];
      selectedGender = data['gender'];

      if (data['services'] != null) {
        _selectedServices.addAll(List<String>.from(data['services']));
      }

      if (data['images'] != null) {
        _existingImageUrls = List<String>.from(data['images']);
      }

      if (data['extraCosts'] != null) {
        Map<String, dynamic> costs = data['extraCosts'];
        costs.forEach((name, price) {
          _extraCosts.add(
            ExtraCost(name: name, price: _formatExistingPrice(price)),
          );
        });
      }
    }
  }

  String _formatExistingPrice(dynamic price) {
    if (price == null) return "";
    double val = double.tryParse(price.toString()) ?? 0;
    return NumberFormat("#,###", "vi_VN").format(val).replaceAll(',', '.');
  }

  final TextStyle sectionTitleStyle = const TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.bold,
    color: Colors.black87,
  );

  @override
  void dispose() {
    _titleController.dispose();
    _streetController.dispose();
    _areaController.dispose();
    _priceController.dispose();
    _descController.dispose();
    _wardController.dispose();
    for (var cost in _extraCosts) {
      cost.nameController.dispose();
      cost.priceController.dispose();
    }
    super.dispose();
  }

  Future<void> _pickImages() async {
    final List<XFile> images = await _picker.pickMultiImage();
    if (images.isNotEmpty) {
      setState(
        () => _selectedImages.addAll(images.map((e) => File(e.path)).toList()),
      );
    }
  }

  Future<void> _submitPost() async {
    final User? authUser = FirebaseAuth.instance.currentUser;
    final userProfile = Provider.of<UserProvider>(
      context,
      listen: false,
    ).currentUser;

    if (authUser == null || userProfile == null) {
      _showSnackBar('Vui lòng đăng nhập!');
      return;
    }
    if (_selectedImages.isEmpty && _existingImageUrls.isEmpty) {
      _showSnackBar('Vui lòng thêm ít nhất 1 hình ảnh!');
      return;
    }
    if (!_formKey.currentState!.validate() ||
        selectedProvince == null ||
        selectedDistrict == null) {
      _showSnackBar('Vui lòng điền đầy đủ thông tin!');
      return;
    }

    setState(() => _isLoading = true);

    try {
      String postId =
          widget.existingData?['id'] ??
          DateTime.now().millisecondsSinceEpoch.toString();
      List<String> imageUrls = [..._existingImageUrls];

      for (int i = 0; i < _selectedImages.length; i++) {
        Reference ref = FirebaseStorage.instance.ref().child(
          'roommate_posts/$postId/img_${DateTime.now().microsecondsSinceEpoch}.jpg',
        );
        await ref.putFile(_selectedImages[i]);
        imageUrls.add(await ref.getDownloadURL());
      }

      Map<String, String> extraCostsData = {};
      for (var cost in _extraCosts) {
        if (cost.nameController.text.isNotEmpty) {
          extraCostsData[cost.nameController.text.trim()] = cost
              .priceController
              .text
              .replaceAll('.', '');
        }
      }

      await FirebaseFirestore.instance
          .collection('roommate_posts')
          .doc(postId)
          .set({
            'id': postId,
            'userId': authUser.uid,
            'userName': userProfile.name,
            'userAvatar': userProfile.avatar,
            'title': _titleController.text.trim(),
            'province': selectedProvince,
            'district': selectedDistrict,
            'ward': _wardController.text.trim(),
            'street': _streetController.text.trim(),
            'address':
                "${_streetController.text.trim()}, ${_wardController.text.trim()}, $selectedDistrict, $selectedProvince",
            'area': _areaController.text.trim(),
            'gender': selectedGender ?? 'Tất cả',
            'price': _priceController.text.replaceAll('.', ''),
            'extraCosts': extraCostsData,
            'services': _selectedServices,
            'images': imageUrls,
            'description': _descController.text.trim(),
            'createdAt':
                widget.existingData?['createdAt'] ??
                FieldValue.serverTimestamp(),
            'updatedAt': FieldValue.serverTimestamp(),
          });

      if (mounted) {
        Navigator.pop(context);
        _showSnackBar(
          widget.existingData != null
              ? 'Cập nhật thành công!'
              : 'Đăng tin thành công!',
          isError: false,
        );
      }
    } catch (e) {
      _showSnackBar('Lỗi: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showSnackBar(String message, {bool isError = true}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red : Colors.green,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.existingData != null
              ? 'Chỉnh sửa bài đăng'
              : 'Đăng tin tìm ở ghép',
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        centerTitle: true,
        backgroundColor: Colors.orange,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Colors.orange))
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Hình ảnh bài đăng', style: sectionTitleStyle),
                    const SizedBox(height: 10),
                    _buildImageArea(),
                    const SizedBox(height: 20),
                    _buildTextField('Tiêu đề bài đăng', _titleController),
                    _buildAddressSection(),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: _buildInputGroup(
                            'Diện tích (m²)',
                            'VD: 25',
                            _areaController,
                            keyboardType: TextInputType.number,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Giới tính', style: sectionTitleStyle),
                              _buildDropdown(
                                'Chọn',
                                ['Nam', 'Nữ', 'Tất cả'],
                                selectedGender,
                                (val) => setState(() => selectedGender = val),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text('Giá thuê (VNĐ)', style: sectionTitleStyle),
                    _buildTextField(
                      'VD: 3.000.000',
                      _priceController,
                      keyboardType: TextInputType.number,
                      isCurrency: true,
                    ),
                    const SizedBox(height: 16),
                    _buildExtraCostsSection(),
                    const SizedBox(height: 16),
                    Text('Tiện ích & Dịch vụ', style: sectionTitleStyle),
                    const SizedBox(height: 8),
                    _buildServicesSection(),
                    const SizedBox(height: 16),
                    Text('Mô tả chi tiết', style: sectionTitleStyle),
                    _buildTextField(
                      'Thói quen sinh hoạt, tiện ích phòng...',
                      _descController,
                      maxLines: 4,
                    ),
                    const SizedBox(height: 30),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.orange,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        onPressed: _submitPost,
                        child: Text(
                          widget.existingData != null
                              ? 'CẬP NHẬT NGAY'
                              : 'ĐĂNG TIN NGAY',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildExtraCostsSection() {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Chi phí khác (nếu có)', style: sectionTitleStyle),
            IconButton(
              onPressed: () =>
                  setState(() => _extraCosts.add(ExtraCost(name: ""))),
              icon: const Icon(
                Icons.add_circle,
                color: Colors.orange,
                size: 28,
              ),
            ),
          ],
        ),
        ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: _extraCosts.length,
          itemBuilder: (context, index) => Padding(
            padding: const EdgeInsets.only(bottom: 8.0),
            child: Row(
              children: [
                Expanded(
                  flex: 2,
                  child: _buildTextField(
                    'Tên phí',
                    _extraCosts[index].nameController,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 2,
                  child: _buildTextField(
                    'Số tiền',
                    _extraCosts[index].priceController,
                    keyboardType: TextInputType.number,
                    isCurrency: true,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.remove_circle, color: Colors.red),
                  onPressed: () => setState(() => _extraCosts.removeAt(index)),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildServicesSection() {
    return Wrap(
      spacing: 8.0,
      runSpacing: 4.0,
      children: _availableServices.map((service) {
        final isSelected = _selectedServices.contains(service);
        return FilterChip(
          label: Text(
            service,
            style: TextStyle(
              fontSize: 13,
              color: isSelected ? Colors.orange[800] : Colors.black87,
            ),
          ),
          selected: isSelected,
          onSelected: (bool selected) {
            setState(
              () => selected
                  ? _selectedServices.add(service)
                  : _selectedServices.remove(service),
            );
          },
          selectedColor: Colors.orange.withOpacity(0.1),
          checkmarkColor: Colors.orange,
          backgroundColor: Colors.grey[100],
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(
              color: isSelected ? Colors.orange : Colors.grey[300]!,
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildImageArea() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          GestureDetector(
            onTap: _pickImages,
            child: Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey[300]!),
              ),
              child: const Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.add_a_photo, color: Colors.orange),
                  Text(
                    "Thêm ảnh",
                    style: TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                ],
              ),
            ),
          ),
          ..._existingImageUrls
              .asMap()
              .entries
              .map(
                (entry) => Stack(
                  children: [
                    Container(
                      width: 80,
                      height: 80,
                      margin: const EdgeInsets.only(left: 12),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        image: DecorationImage(
                          image: NetworkImage(entry.value),
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                    Positioned(
                      top: 0,
                      right: 0,
                      child: GestureDetector(
                        onTap: () => setState(
                          () => _existingImageUrls.removeAt(entry.key),
                        ),
                        child: Container(
                          decoration: const BoxDecoration(
                            color: Colors.red,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.close,
                            size: 16,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              )
              .toList(),
          ..._selectedImages
              .asMap()
              .entries
              .map(
                (entry) => Stack(
                  children: [
                    Container(
                      width: 80,
                      height: 80,
                      margin: const EdgeInsets.only(left: 12),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        image: DecorationImage(
                          image: FileImage(entry.value),
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                    Positioned(
                      top: 0,
                      right: 0,
                      child: GestureDetector(
                        onTap: () =>
                            setState(() => _selectedImages.removeAt(entry.key)),
                        child: Container(
                          decoration: const BoxDecoration(
                            color: Colors.red,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.close,
                            size: 16,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              )
              .toList(),
        ],
      ),
    );
  }

  Widget _buildAddressSection() {
    return Column(
      children: [
        const SizedBox(height: 16),
        Text('Địa chỉ chi tiết', style: sectionTitleStyle),
        _buildDropdown(
          'Tỉnh / Thành phố',
          provinces,
          selectedProvince,
          (val) => setState(() {
            selectedProvince = val;
            selectedDistrict = null;
          }),
        ),
        _buildDropdown(
          'Quận / Huyện',
          selectedProvince != null ? districts[selectedProvince!]! : [],
          selectedDistrict,
          (val) => setState(() => selectedDistrict = val),
        ),
        _buildTextField('Xã / Phường', _wardController),
        _buildTextField('Số nhà, tên đường', _streetController),
      ],
    );
  }

  Widget _buildInputGroup(
    String label,
    String hint,
    TextEditingController controller, {
    TextInputType keyboardType = TextInputType.text,
    bool isCurrency = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: sectionTitleStyle),
        _buildTextField(
          hint,
          controller,
          keyboardType: keyboardType,
          isCurrency: isCurrency,
        ),
      ],
    );
  }

  Widget _buildTextField(
    String hint,
    TextEditingController? controller, {
    int maxLines = 1,
    TextInputType keyboardType = TextInputType.text,
    bool isCurrency = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: TextFormField(
        controller: controller,
        maxLines: maxLines,
        keyboardType: keyboardType,
        inputFormatters: isCurrency
            ? [FilteringTextInputFormatter.digitsOnly, CurrencyInputFormatter()]
            : null,
        decoration: InputDecoration(
          hintText: hint,
          contentPadding: const EdgeInsets.all(12),
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: BorderSide(color: Colors.grey[300]!),
          ),
        ),
        validator: (value) =>
            (value == null || value.isEmpty) ? 'Bắt buộc' : null,
      ),
    );
  }

  Widget _buildDropdown(
    String label,
    List<String> items,
    String? value,
    ValueChanged<String?> onChanged,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: DropdownButtonFormField<String>(
        value: value,
        items: items
            .map(
              (e) => DropdownMenuItem(
                value: e,
                child: Text(e, style: const TextStyle(fontSize: 14)),
              ),
            )
            .toList(),
        onChanged: onChanged,
        decoration: InputDecoration(
          labelText: label,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
          contentPadding: const EdgeInsets.symmetric(horizontal: 12),
        ),
        validator: (value) => value == null ? 'Vui lòng chọn' : null,
      ),
    );
  }
}
