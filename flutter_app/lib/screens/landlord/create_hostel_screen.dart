import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart' as latlng;
import 'package:geocoding/geocoding.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../providers/create_hostel_provider.dart';
import '../../models/hostel.dart';

class CreateHostelScreen extends StatelessWidget {
  const CreateHostelScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => CreateHostelProvider(),
      child: const _CreateHostelView(),
    );
  }
}

class _CreateHostelView extends StatelessWidget {
  const _CreateHostelView();

  final List<String> allFacilities = const [
    'Wifi',
    'Ra vào bằng vân tay',
    'Bếp',
    'Ban công',
    "Gửi xe điện",
    "Nội thất",
    "Điều hòa",
    "Nóng lạnh",
    "Kệ bếp",
    "Tủ lạnh",
    "Giường ngủ",
    "Máy giặt",
    "Đồ dùng bếp",
    'Gác lửng',
    'Thang máy',
    'Bảo vệ',
    'Camera',
    'Chỗ để xe',
    'Tự do giờ giấc',
  ];

  final List<String> allInteriors = const [
    "Bàn ghế",
    "Đèn trang trí",
    "Tranh trang trí",
    "Cây cối trang trí",
    "Chăn ga gối",
    "Tủ quần áo",
    "Nệm",
    "Kệ giày dép",
    "Rèm",
    "Quạt trần",
    "Gương toàn thân",
    "Sofa",
  ];

  final List<String> allRoomTypes = const [
    'Phòng trọ',
    'Chung cư',
    'Chung cư mini',
    'Homestay',
    'Ký túc xá',
    'Khác',
  ];

  @override
  Widget build(BuildContext context) {
    return Consumer<CreateHostelProvider>(
      builder: (context, p, child) {
        return Scaffold(
          backgroundColor: Colors.white,
          appBar: AppBar(
            backgroundColor: Colors.orange,
            elevation: 0,
            leading: IconButton(
              icon: const Icon(Icons.close),
              onPressed: () => Navigator.pop(context),
            ),
            title: const Text(
              'Tạo toà nhà mới',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            centerTitle: true,
          ),
          body: IndexedStack(
            index: p.currentStep,
            children: [
              _StepLocation(p: p),
              _stepInfo(p),
              _stepImages(p),
              _stepFacilities(context, p),
            ],
          ),
          bottomNavigationBar: _bottomBar(context, p),
        );
      },
    );
  }

  // STEP MỚI: CHỌN VỊ TRÍ TRÊN BẢN ĐỒ
  Widget _StepLocation({required CreateHostelProvider p}) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Chọn vị trí toà nhà trên bản đồ',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.orange,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Chạm vào bản đồ để đặt vị trí chính xác',
            style: TextStyle(color: Colors.grey, fontSize: 15),
          ),
          const SizedBox(height: 20),

          Container(
            height: 400,
            decoration: BoxDecoration(
              border: Border.all(color: Colors.orange, width: 2),
              borderRadius: BorderRadius.circular(16),
            ),
            child: FlutterMap(
              mapController: p.mapController,
              options: MapOptions(
                initialCenter: const latlng.LatLng(21.0285, 105.8542),
                initialZoom: 15,
                onTap: (tapPosition, point) {
                  p.selectLocation(point); // ← GỌI HÀM TRONG PROVIDER
                },
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.example.room_rental_app',
                ),
                if (p.selectedLocation != null)
                  MarkerLayer(
                    markers: [
                      Marker(
                        point: latlng.LatLng(
                          p.selectedLocation!.latitude,
                          p.selectedLocation!.longitude,
                        ),
                        width: 60,
                        height: 60,
                        child: const Icon(
                          Icons.location_pin,
                          color: Colors.red,
                          size: 60,
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          if (p.selectedLocation == null)
            const Text(
              '⚠ Vui lòng chạm vào bản đồ để chọn vị trí',
              style: TextStyle(
                color: Colors.red,
                fontSize: 15,
                fontWeight: FontWeight.bold,
              ),
            )
          else
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '✓ Đã chọn vị trí thành công!',
                  style: TextStyle(
                    color: Colors.green,
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Tọa độ: ${p.selectedLocation!.latitude.toStringAsFixed(6)}, ${p.selectedLocation!.longitude.toStringAsFixed(6)}',
                  style: const TextStyle(fontSize: 13),
                ),
              ],
            ),

          const SizedBox(height: 20),

          TextField(
            controller: p.addressController,
            readOnly: true, // tự động điền, có thể cho edit
            decoration: const InputDecoration(
              labelText: 'Địa chỉ (tự động từ bản đồ)',
              prefixIcon: Icon(Icons.location_on, color: Colors.orange),
              border: OutlineInputBorder(),
              filled: true,
              fillColor: Colors.grey,
            ),
            maxLines: 2,
          ),
        ],
      ),
    );
  }

  Widget _stepInfo(CreateHostelProvider p) {
    // Giữ nguyên như cũ, nhưng bỏ phần nhập địa chỉ thủ công nếu muốn
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Form(
        key: p.formKey1,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Thông tin toà nhà',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.orange,
              ),
            ),
            const SizedBox(height: 20),
            _field(
              p.nameController,
              'Tên toà nhà *',
              'VD: KTX Đại học Vinh',
              Icons.home,
              validator: (v) => v!.trim().isEmpty ? 'Bắt buộc' : null,
            ),
            const SizedBox(height: 16),
            // Bỏ các field city, ward, street vì đã tự động từ bản đồ
            const SizedBox(height: 30),

            const Text(
              'Loại phòng',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: p.allRoomTypes.map((item) {
                final selected = p.selectedRoomTypes.contains(item);
                return FilterChip(
                  label: Text(item),
                  selected: selected,
                  onSelected: (_) {
                    if (selected) {
                      p.selectedRoomTypes.remove(item);
                    } else {
                      p.selectedRoomTypes.add(item);
                    }
                    p.notifyListeners();
                  },
                  selectedColor: Colors.orange,
                  backgroundColor: Colors.grey[200],
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30),
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _stepImages(CreateHostelProvider p) {
    // Giữ nguyên như cũ
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Ảnh toà nhà (tối thiểu 1 ảnh)',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          if (p.selectedImages.isNotEmpty)
            SizedBox(
              height: 130,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: p.selectedImages.length,
                itemBuilder: (_, i) => Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: Stack(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.file(
                          File(p.selectedImages[i].path),
                          width: 130,
                          height: 130,
                          fit: BoxFit.cover,
                        ),
                      ),
                      Positioned(
                        top: 4,
                        right: 4,
                        child: GestureDetector(
                          onTap: () => p.removeImage(i),
                          child: const CircleAvatar(
                            radius: 14,
                            backgroundColor: Colors.red,
                            child: Icon(
                              Icons.close,
                              size: 16,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          const SizedBox(height: 20),
          GestureDetector(
            onTap: () async {
              final picker = ImagePicker();
              final imgs = await picker.pickMultiImage();
              if (imgs.isNotEmpty) p.addImages(imgs);
            },
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 50),
              decoration: BoxDecoration(
                color: Colors.orange.withAlpha(20),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.orange, width: 2),
              ),
              child: const Column(
                children: [
                  Icon(Icons.add_a_photo, size: 50, color: Colors.orange),
                  SizedBox(height: 12),
                  Text(
                    'Thêm ảnh toà nhà',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.orange,
                    ),
                  ),
                  Text('Tối đa 10 ảnh', style: TextStyle(color: Colors.orange)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _stepFacilities(BuildContext context, CreateHostelProvider p) {
    // Giữ nguyên như cũ
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _field(
            p.parkingController,
            'Số chỗ để xe (tuỳ chọn)',
            'VD: 30',
            Icons.local_parking,
          ),
          const SizedBox(height: 30),

          const Text(
            'Tiện ích chung của toà nhà',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: p.allFacilities.map((item) {
              final selected = p.selectedFacilities.contains(item);
              return FilterChip(
                label: Text(item),
                selected: selected,
                onSelected: (_) {
                  if (selected) {
                    p.selectedFacilities.remove(item);
                  } else {
                    p.selectedFacilities.add(item);
                  }
                  p.notifyListeners();
                },
                selectedColor: Colors.orange,
                backgroundColor: Colors.grey[200],
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(30),
                ),
              );
            }).toList(),
          ),

          const SizedBox(height: 30),
          const Text(
            'Nội thất',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 20),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: p.allInteriors.map((item) {
              final selected = p.selectedInteriors.contains(item);
              return FilterChip(
                label: Text(item),
                selected: selected,
                onSelected: (_) {
                  if (selected) {
                    p.selectedInteriors.remove(item);
                  } else {
                    p.selectedInteriors.add(item);
                  }
                  p.notifyListeners();
                },
                selectedColor: Colors.orange,
                backgroundColor: Colors.grey[200],
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(30),
                ),
              );
            }).toList(),
          ),

          const SizedBox(height: 40),
          Row(
            children: [
              const Icon(Icons.receipt_long, color: Colors.orange, size: 28),
              const SizedBox(width: 12),
              const Text(
                'Phí dịch vụ cố định',
                style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
              ),
              const Spacer(),
              IconButton(
                icon: const Icon(
                  Icons.add_circle_outline,
                  color: Colors.orange,
                  size: 30,
                ),
                onPressed: () => _showAddServiceDialog(context, p),
              ),
            ],
          ),
          const SizedBox(height: 16),

          p.customServices.isEmpty
              ? Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(32),
                  decoration: BoxDecoration(
                    color: Colors.grey[50],
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.grey[300]!),
                  ),
                  child: const Center(
                    child: Text(
                      'Chưa có dịch vụ nào\nBấm nút + để thêm',
                      style: TextStyle(color: Colors.grey, fontSize: 15),
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              : ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: p.customServices.length,
                  itemBuilder: (context, i) {
                    final service = p.customServices[i];
                    final name = service['name'] as String;
                    final price = (service['price'] as num).toDouble();

                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      elevation: 3,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: Colors.orange.withAlpha(25),
                          child: Icon(
                            _getServiceIcon(name),
                            color: Colors.orange,
                          ),
                        ),
                        title: Text(
                          name,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text(
                          '${_formatPrice(price)}đ/${_getUnit(name)}',
                          style: const TextStyle(
                            color: Colors.orange,
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                        ),
                        trailing: IconButton(
                          icon: const Icon(
                            Icons.delete_forever,
                            color: Colors.red,
                          ),
                          onPressed: () => p.removeCustomService(i),
                        ),
                      ),
                    );
                  },
                ),

          const SizedBox(height: 30),
          _field(
            p.descriptionController,
            'Mô tả toà nhà (tuỳ chọn)',
            'Giới thiệu, quy định...',
            Icons.description,
            maxLines: 6,
          ),
        ],
      ),
    );
  }

  void _showAddServiceDialog(BuildContext context, CreateHostelProvider p) {
    final nameController = TextEditingController();
    final priceController = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.add_circle, color: Colors.orange, size: 28),
            SizedBox(width: 12),
            Text(
              'Thêm dịch vụ cố định',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: 'Tên dịch vụ',
                hintText: 'VD: Điện, Nước, Mạng, Giữ xe...',
                prefixIcon: const Icon(Icons.label),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: priceController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: 'Giá tiền (VND)',
                hintText: 'VD: 4000',
                prefixIcon: const Icon(Icons.attach_money),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
            onPressed: () {
              final name = nameController.text.trim();
              final priceText = priceController.text.replaceAll(
                RegExp(r'[.,\s]'),
                '',
              );
              final price = double.tryParse(priceText);

              if (name.isEmpty || price == null || price <= 0) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Vui lòng nhập đầy đủ và đúng định dạng'),
                  ),
                );
                return;
              }

              p.addCustomService(name, price);
              Navigator.pop(ctx);
            },
            child: const Text('Thêm', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  IconData _getServiceIcon(String name) {
    name = name.toLowerCase();
    if (name.contains('điện')) return Icons.electrical_services;
    if (name.contains('nước')) return Icons.water_drop;
    if (name.contains('mạng') || name.contains('wifi')) return Icons.wifi;
    if (name.contains('xe') || name.contains('giữ xe'))
      return Icons.local_parking;
    if (name.contains('rác') || name.contains('vệ sinh')) return Icons.delete;
    return Icons.receipt_long;
  }

  String _getUnit(String name) {
    name = name.toLowerCase();
    if (name.contains('điện')) return 'kWh';
    if (name.contains('nước')) return 'm³';
    if (name.contains('mạng') || name.contains('wifi')) return 'phòng';
    if (name.contains('giữ xe')) return 'xe';
    return 'tháng';
  }

  String _formatPrice(double price) {
    return price.toInt().toString().replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
      (m) => '${m[1]}.',
    );
  }

  Widget _bottomBar(BuildContext context, CreateHostelProvider p) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: const BoxDecoration(
        color: Colors.white,
        boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 10)],
      ),
      child: Row(
        children: [
          if (p.currentStep > 0)
            Expanded(
              child: OutlinedButton(
                onPressed: p.previousStep,
                child: const Text('Quay lại'),
              ),
            ),
          if (p.currentStep > 0) const SizedBox(width: 12),
          Expanded(
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.orange,
                padding: const EdgeInsets.symmetric(vertical: 18),
              ),
              onPressed: p.isLoading
                  ? null
                  : () async {
                      bool valid = true;

                      if (p.currentStep == 0) {
                        if (p.selectedLocation == null) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Vui lòng chọn vị trí trên bản đồ'),
                            ),
                          );
                          valid = false;
                        }
                      } else if (p.currentStep == 1) {
                        if (!(p.formKey1.currentState?.validate() ?? false))
                          valid = false;
                      } else if (p.currentStep == 2) {
                        if (p.selectedImages.isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Vui lòng thêm ít nhất 1 ảnh!'),
                            ),
                          );
                          valid = false;
                        }
                      }

                      if (!valid) return;

                      if (p.currentStep < 3) {
                        p.nextStep();
                      } else {
                        final success = await p.createHostel(context);
                        if (success && context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Tạo toà nhà thành công! Bạn có thể thêm phòng sau',
                              ),
                              backgroundColor: Colors.green,
                            ),
                          );
                          Navigator.pop(context);
                        }
                      }
                    },
              child: p.isLoading
                  ? const CircularProgressIndicator(color: Colors.white)
                  : Text(p.currentStep == 3 ? 'Hoàn tất tạo toà' : 'Tiếp tục'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _field(
    TextEditingController c,
    String label,
    String hint,
    IconData icon, {
    String? Function(String?)? validator,
    int maxLines = 1,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        TextFormField(
          controller: c,
          validator: validator,
          maxLines: maxLines,
          decoration: InputDecoration(
            hintText: hint,
            prefixIcon: Icon(icon, color: Colors.orange),
            filled: true,
            fillColor: Colors.grey[50],
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
          ),
        ),
      ],
    );
  }
}
