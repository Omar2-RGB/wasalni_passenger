import 'package:flutter/material.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _searchController = TextEditingController();

  // قائمة وهمية كمثال (تقدر تعدلها بأسماء القرى والمناطق اللي بيخدمها التطبيق)
  final List<String> _popularPlaces = [
    'المحطة الرئيسية',
    'الجامع الكبير',
    'المستوصف',
    'الكراجات',
  ];

  void _submitDestination(String destination) {
    // نرجع النص اللي اختاره الراكب للشاشة السابقة
    Navigator.pop(context, destination);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black87),
        title: const Text('تحديد الوجهة', style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold, fontFamily: 'Cairo')),
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // حقل البحث
            TextField(
              controller: _searchController,
              autofocus: true,
              decoration: InputDecoration(
                hintText: 'اكتب اسم القرية أو المَعْلم...',
                hintStyle: const TextStyle(fontFamily: 'Cairo'),
                prefixIcon: const Icon(Icons.search_rounded, color: Color(0xFFFF5722)),
                suffixIcon: IconButton(
                  icon: const Icon(Icons.check_circle_rounded, color: Color(0xFF1E1E1E), size: 30),
                  onPressed: () {
                    if (_searchController.text.isNotEmpty) {
                      _submitDestination(_searchController.text.trim());
                    }
                  },
                ),
                filled: true,
                fillColor: const Color(0xFFF8F9FA),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
              ),
              onSubmitted: _submitDestination,
            ),
            const SizedBox(height: 30),
            const Text(
              'أماكن شائعة 🔥',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87, fontFamily: 'Cairo'),
            ),
            const SizedBox(height: 16),
            // قائمة الأماكن الشائعة
            Expanded(
              child: ListView.separated(
                itemCount: _popularPlaces.length,
                separatorBuilder: (context, index) => Divider(color: Colors.grey[200]),
                itemBuilder: (context, index) {
                  return ListTile(
                    leading: const Icon(Icons.location_on_rounded, color: Colors.grey),
                    title: Text(_popularPlaces[index], style: const TextStyle(fontFamily: 'Cairo', fontSize: 16)),
                    onTap: () => _submitDestination(_popularPlaces[index]),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}