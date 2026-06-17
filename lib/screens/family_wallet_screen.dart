// lib/screens/family_wallet_screen.dart
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FamilyWalletScreen extends StatefulWidget {
  const FamilyWalletScreen({super.key});

  @override
  State<FamilyWalletScreen> createState() => _FamilyWalletScreenState();
}

class _FamilyWalletScreenState extends State<FamilyWalletScreen> {
  final Color _primaryColor = const Color(0xFF00E5FF);
  final Color _backgroundColor = const Color(0xFF050914);
  
  final TextEditingController _phoneController = TextEditingController();
  List<Map<String, dynamic>> _familyMembers = [];
  bool _isLoading = true;
  String? _currentUserId;

  @override
  void initState() {
    super.initState();
    _loadFamilyData();
  }

  Future<void> _loadFamilyData() async {
    final prefs = await SharedPreferences.getInstance();
    _currentUserId = prefs.getString('user_id');
    if (_currentUserId == null) return;

    try {
      final supabase = Supabase.instance.client;
      final response = await supabase
          .from('family_links')
          .select('id, member_phone, status, member:profiles!family_links_member_id_fkey(full_name)')
          .eq('sponsor_id', _currentUserId!);
      
      if (mounted) {
        setState(() {
          _familyMembers = List<Map<String, dynamic>>.from(response);
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint("خطأ في جلب بيانات العائلة: $e");
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _inviteFamilyMember() async {
    final phone = _phoneController.text.trim();
    if (phone.isEmpty || phone.length < 9) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('الرجاء إدخال رقم هاتف صحيح')));
      return;
    }

    setState(() => _isLoading = true);
    try {
      final supabase = Supabase.instance.client;
      
      // التحقق إذا كان الرقم مسجل في التطبيق
      final userCheck = await supabase.from('profiles').select('id').eq('phone_number', phone).maybeSingle();
      final memberId = userCheck?['id'];

      await supabase.from('family_links').insert({
        'sponsor_id': _currentUserId,
        'member_phone': phone,
        'member_id': memberId,
        'status': memberId != null ? 'active' : 'pending', // إذا مسجل يتفعل فوراً، وإلا يبقى معلق
      });

      _phoneController.clear();
      await _loadFamilyData();
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تمت إضافة $phone للعائلة بنجاح! 🎉'), backgroundColor: Colors.green),
        );
      }
    } catch (e) {
      debugPrint("خطأ في إضافة العضو: $e");
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('حدث خطأ أثناء الإضافة'), backgroundColor: Colors.red));
      setState(() => _isLoading = false);
    }
  }

  Future<void> _removeMember(String linkId) async {
    try {
      await Supabase.instance.client.from('family_links').delete().eq('id', linkId);
      _loadFamilyData();
    } catch (e) {
      debugPrint("خطأ في الحذف: $e");
    }
  }

  Widget _buildGlassContainer({required Widget child}) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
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
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text('المحفظة العائلية 👨‍👩‍👧‍👦', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        centerTitle: true,
        leading: IconButton(icon: const Icon(Icons.arrow_back_ios, color: Colors.white), onPressed: () => Navigator.pop(context)),
      ),
      body: _isLoading 
        ? Center(child: CircularProgressIndicator(color: _primaryColor))
        : Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildGlassContainer(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('إضافة فرد جديد', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 8),
                      const Text('سيتمكن الأفراد المضافون من الدفع لمشاويرهم من محفظتك مباشرة.', style: TextStyle(color: Colors.white54, fontSize: 12)),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _phoneController,
                              keyboardType: TextInputType.phone,
                              style: const TextStyle(color: Colors.white),
                              decoration: InputDecoration(
                                hintText: 'رقم جوال الفرد (مثال: 09... )',
                                hintStyle: const TextStyle(color: Colors.white38),
                                filled: true,
                                fillColor: Colors.black.withValues(alpha: 0.3),
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Container(
                            decoration: BoxDecoration(color: _primaryColor, borderRadius: BorderRadius.circular(15)),
                            child: IconButton(
                              icon: const Icon(Icons.person_add, color: Colors.black),
                              onPressed: _inviteFamilyMember,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ).animate().slideY(begin: 0.2),

                const SizedBox(height: 30),
                const Text('أفراد العائلة', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 10),

                Expanded(
                  child: _familyMembers.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.family_restroom, color: Colors.white.withValues(alpha: 0.2), size: 80),
                            const SizedBox(height: 16),
                            const Text('لم تقم بإضافة أي فرد لعائلتك بعد', style: TextStyle(color: Colors.white54)),
                          ],
                        ).animate().fade(),
                      )
                    : ListView.builder(
                        physics: const BouncingScrollPhysics(),
                        itemCount: _familyMembers.length,
                        itemBuilder: (context, index) {
                          final member = _familyMembers[index];
                          final memberName = member['member']?['full_name'] ?? 'مستخدم غير مسجل بعد';
                          final status = member['status'];
                          
                          return Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.03),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: status == 'active' ? _primaryColor.withValues(alpha: 0.3) : Colors.white10),
                            ),
                            child: Row(
                              children: [
                                CircleAvatar(
                                  backgroundColor: status == 'active' ? _primaryColor.withValues(alpha: 0.2) : Colors.white10,
                                  child: Icon(Icons.person, color: status == 'active' ? _primaryColor : Colors.white54),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(memberName, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                                      Text(member['member_phone'], style: const TextStyle(color: Colors.white54, fontSize: 12)),
                                    ],
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: status == 'active' ? Colors.green.withValues(alpha: 0.2) : Colors.orange.withValues(alpha: 0.2),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    status == 'active' ? 'مفعل' : 'قيد الانتظار',
                                    style: TextStyle(color: status == 'active' ? Colors.greenAccent : Colors.orangeAccent, fontSize: 10),
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.remove_circle_outline, color: Colors.redAccent),
                                  onPressed: () => _removeMember(member['id']),
                                ),
                              ],
                            ),
                          ).animate().fade(delay: (index * 100).ms).slideX(begin: 0.1);
                        },
                      ),
                ),
              ],
            ),
          ),
    );
  }
}