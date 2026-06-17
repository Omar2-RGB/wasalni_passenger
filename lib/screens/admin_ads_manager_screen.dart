// lib/screens/admin_ads_manager_screen.dart
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AdminAdsManagerScreen extends StatefulWidget {
  const AdminAdsManagerScreen({super.key});

  @override
  State<AdminAdsManagerScreen> createState() => _AdminAdsManagerScreenState();
}

class _AdminAdsManagerScreenState extends State<AdminAdsManagerScreen> {
  bool _isAuthenticated = false;
  final TextEditingController _passwordController = TextEditingController();
  final String _adminPassword = "nexor2026"; 

  final _formKey = GlobalKey<FormState>();
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _descController = TextEditingController();
  final TextEditingController _imageUrlController = TextEditingController();
  final TextEditingController _targetUrlController = TextEditingController();
  final TextEditingController _priorityController = TextEditingController();
  
  bool _isActive = true;
  bool _isLoading = false;

  // 🔥 قائمة للإعلانات الموجودة
  List<Map<String, dynamic>> _existingAds = [];
  bool _isLoadingAds = false;

  final Color _primaryColor = const Color(0xFF00E5FF);
  final Color _backgroundColor = const Color(0xFF050914);

  void _verifyPassword() {
    if (_passwordController.text == _adminPassword) {
      setState(() => _isAuthenticated = true);
      _fetchExistingAds(); // 👈 جلب الإعلانات فور الدخول
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('❌ كلمة السر غير صحيحة!'), backgroundColor: Colors.redAccent),
      );
    }
  }

  // 🔥 جلب الإعلانات الحالية من القاعدة
  Future<void> _fetchExistingAds() async {
    setState(() => _isLoadingAds = true);
    try {
      final response = await Supabase.instance.client
          .from('ads')
          .select()
          .order('created_at', ascending: false);
      if (mounted) {
        setState(() => _existingAds = List<Map<String, dynamic>>.from(response));
      }
    } catch (e) {
      debugPrint("خطأ في جلب الإعلانات: $e");
    } finally {
      if (mounted) setState(() => _isLoadingAds = false);
    }
  }

  // 🔥 دالة حذف الإعلان
  Future<void> _deleteAd(int id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xff090D1A),
        title: const Text('تأكيد الحذف', style: TextStyle(color: Colors.white)),
        content: const Text('هل أنت متأكد من حذف هذا الإعلان نهائياً؟', style: TextStyle(color: Colors.white70)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('حذف', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        await Supabase.instance.client.from('ads').delete().eq('id', id);
        _fetchExistingAds(); // تحديث القائمة
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('🗑️ تم حذف الإعلان بنجاح'), backgroundColor: Colors.orange),
          );
        }
      } catch (e) {
        debugPrint("خطأ في حذف الإعلان: $e");
      }
    }
  }

  // 🔥 دالة إيقاف/تفعيل الإعلان
  Future<void> _toggleAdStatus(int id, bool currentStatus) async {
    try {
      await Supabase.instance.client.from('ads').update({'is_active': !currentStatus}).eq('id', id);
      _fetchExistingAds(); // تحديث القائمة
    } catch (e) {
      debugPrint("خطأ في تعديل الحالة: $e");
    }
  }

  Future<void> _saveAd() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);
    try {
      Map<String, dynamic> adData = {
        'title': _titleController.text.trim(),
        'description': _descController.text.trim().isEmpty ? null : _descController.text.trim(),
        'image_url': _imageUrlController.text.trim(),
        'target_url': _targetUrlController.text.trim().isEmpty ? null : _targetUrlController.text.trim(),
        'priority': int.tryParse(_priorityController.text.trim()) ?? 0,
        'is_active': _isActive,
      };

      await Supabase.instance.client.from('ads').insert(adData);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: const Text('🚀 تم نشر الإعلان بنجاح!'), backgroundColor: _primaryColor),
        );
        _titleController.clear();
        _descController.clear();
        _imageUrlController.clear();
        _targetUrlController.clear();
        _priorityController.clear();
        setState(() => _isActive = true);
        _fetchExistingAds(); // تحديث القائمة فوراً بعد الإضافة
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('❌ حدث خطأ: $e'), backgroundColor: Colors.redAccent),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    String? hint,
    TextInputType keyboardType = TextInputType.text,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: Colors.white70, fontSize: 14),
        hintText: hint,
        hintStyle: const TextStyle(color: Colors.white30, fontSize: 12),
        prefixIcon: Icon(icon, color: _primaryColor),
        filled: true,
        fillColor: Colors.white.withValues(alpha: 0.03),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Colors.white12)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: _primaryColor, width: 1.5)),
        errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Colors.redAccent)),
        focusedErrorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Colors.redAccent, width: 1.5)),
      ),
      validator: validator,
    );
  }

  Widget _buildGlassContainer({required Widget child, double radius = 24, EdgeInsets? padding}) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
        child: Container(
          padding: padding ?? const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: const Color(0xff090D1A).withValues(alpha: 0.75),
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
          ),
          child: child,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _backgroundColor,
      appBar: AppBar(
        title: const Text('إدارة الإعلانات', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.black.withValues(alpha: 0.3),
        elevation: 0,
        centerTitle: true,
        leading: IconButton(icon: const Icon(Icons.arrow_back_ios, color: Colors.white), onPressed: () => Navigator.pop(context)),
      ),
      body: Stack(
        children: [
          Positioned(
            top: -50, left: -50,
            child: Container(width: 300, height: 300, decoration: BoxDecoration(shape: BoxShape.circle, boxShadow: [BoxShadow(color: _primaryColor.withValues(alpha: 0.05), blurRadius: 100, spreadRadius: 50)])),
          ),

          if (!_isAuthenticated)
            Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: _buildGlassContainer(
                  radius: 30,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.lock_outline, color: _primaryColor, size: 50),
                      const SizedBox(height: 16),
                      const Text('بوابة الأمان العليا', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 24),
                      TextField(
                        controller: _passwordController,
                        obscureText: true,
                        style: const TextStyle(color: Colors.white, letterSpacing: 2),
                        textAlign: TextAlign.center,
                        decoration: InputDecoration(
                          hintText: '••••••••',
                          filled: true, fillColor: Colors.white.withValues(alpha: 0.03),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: _primaryColor)),
                        ),
                        onSubmitted: (_) => _verifyPassword(),
                      ),
                      const SizedBox(height: 20),
                      SizedBox(
                        width: double.infinity, height: 50,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(backgroundColor: _primaryColor, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                          onPressed: _verifyPassword,
                          child: const Text('تأكيد الهوية 🔑', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
                        ),
                      ),
                    ],
                  ),
                ).animate().fade().scale(curve: Curves.easeOutBack),
              ),
            ),

          if (_isAuthenticated)
            Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(24),
                physics: const BouncingScrollPhysics(),
                children: [
                  // 📝 قسم الإضافة
                  _buildGlassContainer(
                    radius: 24,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(children: [Icon(Icons.add_circle, color: _primaryColor), const SizedBox(width: 10), const Text('إضافة إعلان جديد', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold))]),
                        const Divider(color: Colors.white10, height: 24),
                        _buildTextField(controller: _titleController, label: 'العنوان *', icon: Icons.title, validator: (val) => val!.trim().isEmpty ? 'مطلوب' : null),
                        const SizedBox(height: 12),
                        _buildTextField(controller: _descController, label: 'الوصف', icon: Icons.description),
                        const SizedBox(height: 12),
                        _buildTextField(controller: _imageUrlController, label: 'رابط الصورة (URL) *', icon: Icons.image, validator: (val) => val!.trim().isEmpty ? 'مطلوب' : null),
                        const SizedBox(height: 12),
                        _buildTextField(controller: _targetUrlController, label: 'رابط التوجيه عند الضغط', icon: Icons.link),
                        const SizedBox(height: 12),
                        
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('مُفعل حالياً؟', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                            Switch(value: _isActive, onChanged: (val) => setState(() => _isActive = val), activeThumbColor: Colors.black, activeTrackColor: _primaryColor),
                          ],
                        ),
                        const SizedBox(height: 20),
                        SizedBox(
                          width: double.infinity, height: 50,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(backgroundColor: _primaryColor, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                            onPressed: _isLoading ? null : _saveAd,
                            child: _isLoading ? const CircularProgressIndicator(color: Colors.black) : const Text('نشر الإعلان 🚀', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
                          ),
                        ),
                      ],
                    ),
                  ).animate().slideY(begin: 0.2),

                  const SizedBox(height: 30),
                  const Text('الإعلانات الحالية', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 10),

                  // 🗂️ قسم عرض الإعلانات للتحكم فيها
                  if (_isLoadingAds)
                    const Center(child: CircularProgressIndicator())
                  else if (_existingAds.isEmpty)
                    const Center(child: Padding(padding: EdgeInsets.all(20.0), child: Text("لا توجد إعلانات بعد", style: TextStyle(color: Colors.white54))))
                  else
                    ..._existingAds.map((ad) {
                      bool isActive = ad['is_active'] ?? false;
                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.05),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: isActive ? _primaryColor.withValues(alpha: 0.3) : Colors.white10),
                        ),
                        child: Row(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: Image.network(
                                ad['image_url'], width: 60, height: 60, fit: BoxFit.cover,
                                errorBuilder: (c, e, s) => Container(width: 60, height: 60, color: Colors.white10, child: const Icon(Icons.image, color: Colors.white54)),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(ad['title'] ?? '', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold), maxLines: 1, overflow: TextOverflow.ellipsis),
                                  Text(isActive ? 'نشط ويظهر للركاب' : 'متوقف', style: TextStyle(color: isActive ? Colors.greenAccent : Colors.redAccent, fontSize: 11)),
                                ],
                              ),
                            ),
                            Switch(
                              value: isActive,
                              onChanged: (val) => _toggleAdStatus(ad['id'], isActive),
                              activeThumbColor: Colors.black, activeTrackColor: _primaryColor,
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                              onPressed: () => _deleteAd(ad['id']),
                            ),
                          ],
                        ),
                      ).animate().fade();
                    }),
                ],
              ),
            ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _passwordController.dispose();
    _titleController.dispose();
    _descController.dispose();
    _imageUrlController.dispose();
    _targetUrlController.dispose();
    _priorityController.dispose();
    super.dispose();
  }
}