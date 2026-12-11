import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

const dataUrl =
    'https://raw.githubusercontent.com/doaa272duu/recipes/main/makeup.json';
const pink = Color(0xFFD63A7A);

void main() => runApp(const GlamApp());

class GlamApp extends StatelessWidget {
  const GlamApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Glam Store',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorSchemeSeed: pink,
        scaffoldBackgroundColor: const Color(0xFFFFF5F9),
      ),
      builder: (context, child) =>
          Directionality(textDirection: TextDirection.rtl, child: child!),
      home: const StoreScreen(),
    );
  }
}

// ===== Model =====
class Product {
  final String brand, name, category, emoji, details, image;
  final num price;

  Product.fromJson(Map<String, dynamic> json)
      : brand = json['brand'] as String,
        name = json['name'] as String,
        category = json['category'] as String,
        emoji = json['emoji'] as String,
        details = json['details'] as String,
        image = json['image'] as String? ?? '',
        price = json['price'] as num;
}

// ===== Networking =====
Future<List<Product>> fetchProducts() async {
  final response = await http
      .get(Uri.parse(dataUrl))
      .timeout(const Duration(seconds: 10));
  if (response.statusCode != 200) {
    throw Exception('فشل الطلب: ${response.statusCode}');
  }
  final data = jsonDecode(utf8.decode(response.bodyBytes));
  return (data['products'] as List)
      .map((p) => Product.fromJson(p as Map<String, dynamic>))
      .toList();
}

Widget productImage(Product p, double size) {
  final fallback = Center(child: Text(p.emoji, style: TextStyle(fontSize: size)));
  if (p.image.isEmpty) return fallback;
  return Image.network(
    p.image,
    fit: BoxFit.contain,
    // يستخدم وسم img بدل XHR، فيتجاوز منع CORS على الويب
    webHtmlElementStrategy: WebHtmlElementStrategy.prefer,
    errorBuilder: (_, __, ___) => fallback,
  );
}

// ===== الشاشة الرئيسية مع الفلتر =====
class StoreScreen extends StatefulWidget {
  const StoreScreen({super.key});

  @override
  State<StoreScreen> createState() => _StoreScreenState();
}

class _StoreScreenState extends State<StoreScreen> {
  late Future<List<Product>> _products = fetchProducts();
  String _brand = 'الكل';
  String _category = 'الكل';
  String _query = '';
  bool _cheapFirst = true;

  Widget chips(Iterable<String> values, String selected,
      void Function(String) onPick) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final v in ['الكل', ...values])
          ChoiceChip(
            label: Text(v),
            selected: v == selected,
            onSelected: (_) => setState(() => onPick(v)),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Glam Store 💄'),
        centerTitle: true,
        backgroundColor: pink,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            tooltip: 'ترتيب السعر',
            icon: Icon(_cheapFirst ? Icons.arrow_upward : Icons.arrow_downward),
            onPressed: () => setState(() {
              _cheapFirst = !_cheapFirst;
            }),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 700),
          child: FutureBuilder<List<Product>>(
            future: _products,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return Center(
                  child: FilledButton.icon(
                    onPressed: () => setState(() {
                      _products = fetchProducts();
                    }),
                    icon: const Icon(Icons.refresh),
                    label: const Text('تعذر التحميل - Retry'),
                  ),
                );
              }

              final all = snapshot.data!;
              final list = all
                  .where((p) =>
                      (_brand == 'الكل' || p.brand == _brand) &&
                      (_category == 'الكل' || p.category == _category) &&
                      p.name.toLowerCase().contains(_query.toLowerCase()))
                  .toList()
                ..sort((a, b) => _cheapFirst
                    ? a.price.compareTo(b.price)
                    : b.price.compareTo(a.price));

              return ListView.builder(
                padding: const EdgeInsets.all(14),
                itemCount: list.length + 1,
                itemBuilder: (context, i) {
                  // العنصر الأول: البحث والفلاتر
                  if (i == 0) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        TextField(
                          onChanged: (v) => setState(() => _query = v),
                          decoration: const InputDecoration(
                            hintText: 'ابحثي عن منتج',
                            prefixIcon: Icon(Icons.search),
                          ),
                        ),
                        const SizedBox(height: 12),
                        chips(all.map((p) => p.brand).toSet(), _brand,
                            (v) => _brand = v),
                        const SizedBox(height: 8),
                        chips(all.map((p) => p.category).toSet(), _category,
                            (v) => _category = v),
                        const SizedBox(height: 12),
                        Text('${list.length} منتج'),
                      ],
                    );
                  }
                  final p = list[i - 1];
                  return Card(
                    margin: const EdgeInsets.only(top: 10),
                    child: ListTile(
                      contentPadding: const EdgeInsets.all(10),
                      leading: SizedBox(width: 60, child: productImage(p, 36)),
                      title: Text(p.name,
                          style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text('${p.brand} • ${p.category}'),
                      trailing: Text('\$${p.price}',
                          style: const TextStyle(fontSize: 18, color: pink)),
                      onTap: () => showDetails(context, p),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }

  void showDetails(BuildContext context, Product p) {
    showDialog(
      context: context,
      builder: (context) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: Text(p.name),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(height: 120, child: productImage(p, 72)),
              Text('${p.brand} • ${p.category}'),
              const SizedBox(height: 8),
              Text(p.details, textAlign: TextAlign.center),
              const SizedBox(height: 8),
              Text('السعر: \$${p.price}',
                  style: const TextStyle(fontSize: 20, color: pink)),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('إغلاق'),
            ),
          ],
        ),
      ),
    );
  }
}
