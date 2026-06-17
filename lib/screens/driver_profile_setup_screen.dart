// lib/screens/driver_profile_setup_screen.dart
import 'dart:typed_data';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:image_picker/image_picker.dart';
import 'driver_home_screen.dart';

class DriverProfileSetupScreen extends StatefulWidget {
  const DriverProfileSetupScreen({super.key});

  @override
  State<DriverProfileSetupScreen> createState() => _DriverProfileSetupScreenState();
}

class _DriverProfileSetupScreenState extends State<DriverProfileSetupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _fullNameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _carModelController = TextEditingController();
  final _carPlateController = TextEditingController();
  final _carColorController = TextEditingController();
  
  // ✅ اللون الأساسي
  final Color _primaryColor = const Color(0xFF00E5FF);

  // 🔥 متغير فئة السيارة (القيمة الافتراضية: standard)
  String _selectedVehicleClass = 'standard';

  Uint8List? _carImageBytes;
  String? _carImageName;
  bool _isUploading = false;

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final XFile? picked = await picker.pickImage(source: ImageSource.gallery);
    if (picked != null) {
      final bytes = await picked.readAsBytes();
      setState(() {
        _carImageBytes = bytes;
        _carImageName = picked.name;
      });
    }
  }

  Future<String?> _uploadImage(String userId) async {
    if (_carImageBytes == null) return null;
    
    try {
      final supabase = Supabase.instance.client;
      final extension = _carImageName!.split('.').last;
      final fileName = '${DateTime.now().millisecondsSinceEpoch}.$extension';
      final path = 'car_images/$userId/$fileName';
      
      await supabase.storage.from('car_images').uploadBinary(path, _carImageBytes!);
      final url = supabase.storage.from('car_images').getPublicUrl(path);
      return url;
    } catch (e) {
      debugPrint("خطأ في رفع الصورة: $e");
      return null;
    }
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isUploading = true);
    
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString('user_id');
    if (userId == null) {
      if (mounted) setState(() => _isUploading = false);
      return;
    }

    final supabase = Supabase.instance.client;
    String? imageUrl;
    
    try {
      if (_carImageBytes != null) {
        imageUrl = await _uploadImage(userId);
      }
      
      // 🔥 إضافة vehicle_class للتحديث
      await supabase.from('drivers').update({
        'full_name': _fullNameController.text,
        'phone_number': _phoneController.text,
        'car_model': _carModelController.text,
        'car_plate': _carPlateController.text,
        'car_color': _carColorController.text,
        'vehicle_class': _selectedVehicleClass,
        'car_image_url': imageUrl,
        'updated_at': DateTime.now().toIso8601String(),
      }).eq('id', userId);
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تم حفظ بياناتك بنجاح ✅', style: TextStyle(fontWeight: FontWeight.bold)), backgroundColor: Colors.green),
        );
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const DriverHomeScreen()),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('خطأ: $e'), backgroundColor: Colors.redAccent),
        );
      }
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xff050914),
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text('إعداد الملف الشخصي', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
      ),
      body: Stack(
        children: [
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xff0A0F1F), Color(0xff050914)],
              ),
            ),
          ),
          
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
              physics: const BouncingScrollPhysics(),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 10),
                    
                    Center(
                      child: GestureDetector(
                        onTap: _pickImage,
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: _primaryColor, width: 2),
                            boxShadow: [
                              BoxShadow(color: _primaryColor.withValues(alpha: 0.3), blurRadius: 20, spreadRadius: 2),
                            ],
                          ),
                          child: CircleAvatar(
                            radius: 55,
                            backgroundColor: const Color(0xff1E293B),
                            backgroundImage: _carImageBytes != null ? MemoryImage(_carImageBytes!) : null,
                            child: _carImageBytes == null
                                ? Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(Icons.add_a_photo, size: 30, color: _primaryColor),
                                      const SizedBox(height: 4),
                                      const Text('صورة السيارة', style: TextStyle(color: Colors.white54, fontSize: 10)),
                                    ],
                                  )
                                : null,
                          ),
                        ),
                      ).animate(onPlay: (c) => c.repeat(reverse: true)).scale(begin: const Offset(1, 1), end: const Offset(1.03, 1.03), duration: 1500.ms),
                    ),
                    const SizedBox(height: 40),

                    ClipRRect(
                      borderRadius: BorderRadius.circular(30),
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                        child: Container(
                          padding: const EdgeInsets.all(24),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.03),
                            borderRadius: BorderRadius.circular(30),
                            border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildTextField(_fullNameController, 'الاسم الكامل', Icons.person).animate().fade().slideX(begin: -0.2, delay: 100.ms),
                              _buildTextField(_phoneController, 'رقم الهاتف', Icons.phone, keyboardType: TextInputType.phone).animate().fade().slideX(begin: -0.2, delay: 200.ms),
                              _buildTextField(_carModelController, 'نوع وموديل السيارة', Icons.directions_car).animate().fade().slideX(begin: -0.2, delay: 300.ms),
                              _buildTextField(_carPlateController, 'رقم اللوحة (النمرة)', Icons.badge).animate().fade().slideX(begin: -0.2, delay: 400.ms),
                              _buildTextField(_carColorController, 'لون السيارة', Icons.color_lens).animate().fade().slideX(begin: -0.2, delay: 500.ms),
                              
                              // 🔥 إضافة قسم اختيار فئة السيارة
                              Padding(
                                padding: const EdgeInsets.only(top: 10, bottom: 20),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text('فئة المركبة:', style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold)),
                                    const SizedBox(height: 12),
                                    SingleChildScrollView(
                                      scrollDirection: Axis.horizontal,
                                      physics: const BouncingScrollPhysics(),
                                      child: Row(
                                        children: [
                                          _buildClassChip('standard', 'تكسي عادي', Icons.local_taxi),
                                          const SizedBox(width: 10),
                                          _buildClassChip('vip', 'سيارة VIP', Icons.directions_car),
                                          const SizedBox(width: 10),
                                          _buildClassChip('family', 'عائلي', Icons.airport_shuttle),
                                          const SizedBox(width: 10),
                                          _buildClassChip('motorcycle', 'ماتور | دراجة نارية', Icons.two_wheeler),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ).animate().fade().slideX(begin: -0.2, delay: 600.ms),
                            ],
                          ),
                        ),
                      ),
                    ),
                    
                    const SizedBox(height: 40),
                    
                    if (_isUploading)
                      Center(child: CircularProgressIndicator(color: _primaryColor))
                    else
                      SizedBox(
                        width: double.infinity,
                        height: 56,
                        child: ElevatedButton(
                          onPressed: _saveProfile,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _primaryColor,
                            foregroundColor: Colors.black,
                            elevation: 8,
                            shadowColor: _primaryColor.withValues(alpha: 0.5),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                          ),
                          child: const Text('بدء العمل واستقبال الطلبات 🚀', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                        ).animate().fade().slideY(begin: 0.5, delay: 700.ms),
                      ),
                      
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTextField(TextEditingController controller, String label, IconData icon, {TextInputType keyboardType = TextInputType.text}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: TextFormField(
        controller: controller,
        style: const TextStyle(color: Colors.white, fontSize: 15),
        keyboardType: keyboardType,
        validator: (value) => (value == null || value.trim().isEmpty) ? 'هذا الحقل إجباري' : null,
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(color: Colors.white54, fontSize: 13),
          prefixIcon: Icon(icon, color: _primaryColor, size: 20),
          filled: true,
          fillColor: Colors.black.withValues(alpha: 0.3),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide(color: _primaryColor, width: 2),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide(color: Colors.redAccent.withValues(alpha: 0.5)),
          ),
          focusedErrorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: Colors.redAccent, width: 2),
          ),
        ),
      ),
    );
  }

  // 🔥 ودجت مخصص لأزرار الفئات
  Widget _buildClassChip(String value, String label, IconData icon) {
    final isSelected = _selectedVehicleClass == value;
    return GestureDetector(
      onTap: () => setState(() => _selectedVehicleClass = value),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? _primaryColor.withValues(alpha: 0.15) : Colors.black.withValues(alpha: 0.3),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? _primaryColor : Colors.white.withValues(alpha: 0.1),
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(icon, color: isSelected ? _primaryColor : Colors.white54, size: 20),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                color: isSelected ? Colors.white : Colors.white54,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _phoneController.dispose();
    _carModelController.dispose();
    _carPlateController.dispose();
    _carColorController.dispose();
    super.dispose();
  }
}