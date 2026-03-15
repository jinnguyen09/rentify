import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'market_screen.dart';
import 'dart:io';

class ItemDetail {
  final TextEditingController nameController;
  final TextEditingController priceController;

  ItemDetail({String name = '', String price = ''})
    : nameController = TextEditingController(text: name),
      priceController = TextEditingController(text: price);

  void dispose() {
    nameController.dispose();
    priceController.dispose();
  }
}

class CreatePostScreen extends StatefulWidget {
  final Post? post;
  final String? postId;
  const CreatePostScreen({super.key, this.post, this.postId});

  @override
  State<CreatePostScreen> createState() => _CreatePostScreenState();
}

class _CreatePostScreenState extends State<CreatePostScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _titleController;
  late TextEditingController _detailAddressController;

  final List<XFile> _selectedImages = [];
  final ImagePicker _picker = ImagePicker();
  List<ItemDetail> _items = [];

  String? _selectedProvince;
  String? _selectedDistrict;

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
    'Hà Nội': ['Ba Đình', 'Cầu Giấy', 'Đống Đa', 'Thanh Xuân'],
    'TP. Hồ Chí Minh': ['Quận 1', 'Quận 3', 'Quận 7', 'Thủ Đức'],
    'Nghệ An': [
      'Thành phố Vinh',
      'Thị xã Cửa Lò',
      'Huyện Nghi Lộc',
      'Huyện Diễn Châu',
    ],
  };

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.post?.title ?? '');

    _detailAddressController = TextEditingController(
      text: widget.post != null ? widget.post!.address.split(',')[0] : '',
    );

    if (widget.post != null) {
      _items = widget.post!.items
          .map(
            (item) => ItemDetail(
              name: item['name'] ?? '',
              price: item['price'] ?? '',
            ),
          )
          .toList();
    } else {
      _items = [ItemDetail()];
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _detailAddressController.dispose();
    for (var item in _items) {
      item.dispose();
    }
    super.dispose();
  }

  Future<void> _handleSave() async {
    final User? currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) return;

    if (!_formKey.currentState!.validate()) return;

    if (widget.post == null && _selectedImages.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Vui lòng chọn ảnh sản phẩm')),
      );
      return;
    }

    try {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const Center(
          child: CircularProgressIndicator(color: Colors.orange),
        ),
      );

      List<String> downloadUrls = [];

      if (_selectedImages.isNotEmpty) {
        for (var image in _selectedImages) {
          String fileName =
              "market_${DateTime.now().millisecondsSinceEpoch}_${image.name}";
          Reference ref = FirebaseStorage.instance.ref().child(
            'market_images/$fileName',
          );
          await ref.putFile(File(image.path));
          String url = await ref.getDownloadURL();
          downloadUrls.add(url);
        }
      } else if (widget.post != null) {
        downloadUrls = List<String>.from(widget.post!.imagePaths);
      }

      Map<String, dynamic> postData = {
        'userId': currentUser.uid,
        'title': _titleController.text.trim(),
        'address':
            "${_detailAddressController.text}, ${_selectedDistrict ?? ''}, ${_selectedProvince ?? ''}",
        'province': _selectedProvince,
        'district': _selectedDistrict,
        'total': _calculateTotal(),
        'priceValue':
            double.tryParse(_calculateTotal().replaceAll('.', '')) ?? 0,
        'imagePaths': downloadUrls,
        'items': _items
            .map(
              (e) => {
                'name': e.nameController.text.trim(),
                'price': e.priceController.text.trim(),
              },
            )
            .toList(),
        'updatedAt': FieldValue.serverTimestamp(),
      };

      if (widget.postId != null) {
        await FirebaseFirestore.instance
            .collection('market_posts')
            .doc(widget.postId)
            .update(postData);
      } else {
        postData['createdAt'] = FieldValue.serverTimestamp();
        await FirebaseFirestore.instance
            .collection('market_posts')
            .add(postData);
      }

      Navigator.pop(context);
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.postId != null
                ? 'Cập nhật thành công!'
                : 'Đăng tin thành công!',
          ),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      Navigator.pop(context);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Lỗi: $e')));
    }
  }

  String _calculateTotal() {
    double total = 0;
    for (var item in _items) {
      String priceText = item.priceController.text
          .replaceAll('.', '')
          .replaceAll(',', '');
      total += double.tryParse(priceText) ?? 0;
    }
    return total
        .toStringAsFixed(0)
        .replaceAllMapped(
          RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
          (Match m) => '${m[1]}.',
        );
  }

  Future<void> _pickImages() async {
    final List<XFile> images = await _picker.pickMultiImage();
    if (images.isNotEmpty) setState(() => _selectedImages.addAll(images));
  }

  @override
  Widget build(BuildContext context) {
    bool isEdit = widget.postId != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          isEdit ? 'Chỉnh sửa tin đăng' : 'Đăng tin thanh lý',
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: Colors.orange,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isEdit
                    ? 'Thêm ảnh mới (Nếu muốn thay đổi)'
                    : 'Hình ảnh sản phẩm *',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 12),
              _buildImagePicker(),
              if (isEdit && _selectedImages.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    'Đang sử dụng ${widget.post!.imagePaths.length} ảnh cũ',
                    style: const TextStyle(color: Colors.blue, fontSize: 12),
                  ),
                ),
              const SizedBox(height: 24),
              _buildTextField(
                _titleController,
                'Tiêu đề bài đăng *',
                'VD: Thanh lý tủ lạnh cũ',
                Icons.edit,
              ),
              const SizedBox(height: 16),
              const Text(
                'Địa chỉ lấy hàng *',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              _buildProvinceDropdown(),
              const SizedBox(height: 12),
              _buildDistrictDropdown(),
              const SizedBox(height: 12),
              _buildTextField(
                _detailAddressController,
                'Số nhà, tên đường...',
                'VD: 15 Lê Lợi',
                Icons.home,
              ),
              const SizedBox(height: 32),
              _buildItemDetailHeader(),
              const Divider(thickness: 1.5),
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _items.length,
                itemBuilder: (context, index) => _buildItemRow(index),
              ),
              TextButton.icon(
                onPressed: () => setState(() => _items.add(ItemDetail())),
                icon: const Icon(Icons.add_circle, color: Colors.green),
                label: const Text(
                  'Thêm món đồ khác',
                  style: TextStyle(
                    color: Colors.green,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(height: 40),
              _buildSubmitButton(isEdit),
              const SizedBox(height: 30),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildImagePicker() {
    return SizedBox(
      height: 100,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: _selectedImages.length + 1,
        itemBuilder: (context, index) {
          if (index == _selectedImages.length) {
            return GestureDetector(
              onTap: _pickImages,
              child: Container(
                width: 100,
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.orange, width: 1.5),
                ),
                child: const Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.add_a_photo, color: Colors.orange, size: 30),
                    Text(
                      'Thêm ảnh',
                      style: TextStyle(color: Colors.orange, fontSize: 12),
                    ),
                  ],
                ),
              ),
            );
          }
          return Stack(
            children: [
              Padding(
                padding: const EdgeInsets.only(right: 10),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Image.file(
                    File(_selectedImages[index].path),
                    width: 100,
                    height: 100,
                    fit: BoxFit.cover,
                  ),
                ),
              ),
              Positioned(
                top: 2,
                right: 12,
                child: GestureDetector(
                  onTap: () => setState(() => _selectedImages.removeAt(index)),
                  child: const CircleAvatar(
                    radius: 10,
                    backgroundColor: Colors.red,
                    child: Icon(Icons.close, color: Colors.white, size: 14),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildItemRow(int index) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.orange.withOpacity(0.05),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.orange.withOpacity(0.2)),
      ),
      child: Row(
        children: [
          Expanded(
            flex: 2,
            child: TextFormField(
              controller: _items[index].nameController,
              decoration: InputDecoration(
                labelText: 'Tên món ${index + 1}',
                isDense: true,
                border: const OutlineInputBorder(),
              ),
              validator: (v) => v!.isEmpty ? 'Nhập tên' : null,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 1,
            child: TextFormField(
              controller: _items[index].priceController,
              keyboardType: TextInputType.number,
              onChanged: (v) => setState(() {}),
              decoration: const InputDecoration(
                labelText: 'Giá',
                suffixText: 'đ',
                isDense: true,
                border: OutlineInputBorder(),
              ),
              validator: (v) => v!.isEmpty ? 'Nhập giá' : null,
            ),
          ),
          if (_items.length > 1)
            IconButton(
              icon: const Icon(Icons.remove_circle, color: Colors.red),
              onPressed: () => setState(() => _items.removeAt(index)),
            ),
        ],
      ),
    );
  }

  Widget _buildProvinceDropdown() {
    return DropdownButtonFormField<String>(
      value: _selectedProvince,
      hint: const Text('Chọn Tỉnh/Thành phố'),
      decoration: const InputDecoration(
        prefixIcon: Icon(Icons.location_city, color: Colors.orange),
        border: OutlineInputBorder(),
      ),
      items: provinces
          .map((p) => DropdownMenuItem(value: p, child: Text(p)))
          .toList(),
      onChanged: (val) => setState(() {
        _selectedProvince = val;
        _selectedDistrict = null;
      }),
      validator: (v) => v == null ? 'Vui lòng chọn Tỉnh/Thành' : null,
    );
  }

  Widget _buildDistrictDropdown() {
    return DropdownButtonFormField<String>(
      value: _selectedDistrict,
      hint: const Text('Chọn Quận/Huyện'),
      decoration: const InputDecoration(
        prefixIcon: Icon(Icons.map, color: Colors.orange),
        border: OutlineInputBorder(),
      ),
      items: _selectedProvince == null
          ? []
          : districts[_selectedProvince]!
                .map((d) => DropdownMenuItem(value: d, child: Text(d)))
                .toList(),
      onChanged: (val) => setState(() => _selectedDistrict = val),
      validator: (v) => v == null ? 'Vui lòng chọn Quận/Huyện' : null,
    );
  }

  Widget _buildItemDetailHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        const Text(
          'Chi tiết các món đồ',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        Text(
          'Tổng: ${_calculateTotal()}đ',
          style: const TextStyle(
            color: Colors.red,
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
      ],
    );
  }

  Widget _buildTextField(
    TextEditingController controller,
    String label,
    String hint,
    IconData icon,
  ) {
    return TextFormField(
      controller: controller,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(icon, color: Colors.orange),
        border: const OutlineInputBorder(),
      ),
      validator: (v) => v!.isEmpty ? 'Vui lòng không để trống' : null,
    );
  }

  Widget _buildSubmitButton(bool isEdit) {
    return SizedBox(
      width: double.infinity,
      height: 55,
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.orange,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        onPressed: _handleSave,
        child: Text(
          isEdit ? 'CẬP NHẬT THAY ĐỔI' : 'ĐĂNG TIN NGAY',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}
