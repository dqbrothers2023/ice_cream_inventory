import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  runApp(const IceCreamInventoryApp());
}

class IceCreamInventoryApp extends StatelessWidget {
  const IceCreamInventoryApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Ice Cream Inventory',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.pinkAccent),
        useMaterial3: true,
      ),
      home: const InventoryHomePage(),
    );
  }
}

class IceCreamItem {
  String id;
  String flavor;
  String category;
  int quantity;
  double price;

  IceCreamItem({
    required this.id,
    required this.flavor,
    required this.category,
    required this.quantity,
    required this.price,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'flavor': flavor,
    'category': category,
    'quantity': quantity,
    'price': price,
  };

  factory IceCreamItem.fromJson(Map<String, dynamic> json) => IceCreamItem(
    id: json['id'],
    flavor: json['flavor'],
    category: json['category'],
    quantity: json['quantity'],
    price: (json['price'] as num).toDouble(),
  );
}

class InventoryHomePage extends StatefulWidget {
  const InventoryHomePage({super.key});

  @override
  State<InventoryHomePage> createState() => _InventoryHomePageState();
}

class _InventoryHomePageState extends State<InventoryHomePage> {
  final SharedPreferencesAsync _prefs = SharedPreferencesAsync();
  List<IceCreamItem> _inventory = [];
  String _searchQuery = '';
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadInventory();
  }

  Future<void> _loadInventory() async {
    final String? savedData = await _prefs.getString('ice_cream_stock');
    if (savedData != null) {
      final List<dynamic> decoded = jsonDecode(savedData);
      setState(() {
        _inventory = decoded.map((e) => IceCreamItem.fromJson(e)).toList();
        _isLoading = false;
      });
    } else {
      _inventory = [
        IceCreamItem(
          id: '1',
          flavor: 'Madagascar Vanilla',
          category: 'Tub (5L)',
          quantity: 12,
          price: 18.50,
        ),
        IceCreamItem(
          id: '2',
          flavor: 'Belgian Chocolate',
          category: 'Tub (5L)',
          quantity: 3,
          price: 20.00,
        ),
        IceCreamItem(
          id: '3',
          flavor: 'Strawberry Swirl',
          category: 'Cup (120ml)',
          quantity: 25,
          price: 3.50,
        ),
      ];
      await _saveInventory();
      setState(() => _isLoading = false);
    }
  }

  Future<void> _saveInventory() async {
    final String encoded = jsonEncode(_inventory.map((e) => e.toJson()).toList());
    await _prefs.setString('ice_cream_stock', encoded);
  }

  void _updateQuantity(IceCreamItem item, int change) {
    setState(() {
      final newQty = item.quantity + change;
      item.quantity = newQty < 0 ? 0 : newQty;
    });
    _saveInventory();
  }

  void _deleteItem(String id) {
    setState(() {
      _inventory.removeWhere((item) => item.id == id);
    });
    _saveInventory();
  }

  void _showAddFlavorDialog() {
    final flavorController = TextEditingController();
    final qtyController = TextEditingController();
    final priceController = TextEditingController();
    String selectedCategory = 'Tub (5L)';

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Add Ice Cream Flavor'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: flavorController,
                      decoration: const InputDecoration(
                        labelText: 'Flavor Name (e.g., Mango Sorbet)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: selectedCategory,
                      decoration: const InputDecoration(
                        labelText: 'Package Type',
                        border: OutlineInputBorder(),
                      ),
                      items: ['Tub (5L)', 'Cup (120ml)', 'Cone', 'Stick / Bar']
                          .map((cat) => DropdownMenuItem(
                        value: cat,
                        child: Text(cat),
                      ))
                          .toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setDialogState(() => selectedCategory = val);
                        }
                      },
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: qtyController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Initial Stock Quantity',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: priceController,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'Unit Price (\$)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: () {
                    final flavor = flavorController.text.trim();
                    final qty = int.tryParse(qtyController.text) ?? 0;
                    final price = double.tryParse(priceController.text) ?? 0.0;

                    if (flavor.isNotEmpty) {
                      setState(() {
                        _inventory.add(
                          IceCreamItem(
                            id: DateTime.now().millisecondsSinceEpoch.toString(),
                            flavor: flavor,
                            category: selectedCategory,
                            quantity: qty,
                            price: price,
                          ),
                        );
                      });
                      _saveInventory();
                      Navigator.pop(context);
                    }
                  },
                  child: const Text('Add Stock'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final filteredList = _inventory
        .where((item) =>
    item.flavor.toLowerCase().contains(_searchQuery.toLowerCase()) ||
        item.category.toLowerCase().contains(_searchQuery.toLowerCase()))
        .toList();

    final int totalUnits = _inventory.fold(0, (sum, item) => sum + item.quantity);
    final int lowStockCount = _inventory.where((item) => item.quantity <= 5).length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Ice Cream Inventory'),
        backgroundColor: Theme.of(context).colorScheme.primaryContainer,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12.0),
            child: Row(
              children: [
                _SummaryCard(
                  title: 'Flavors',
                  value: '${_inventory.length}',
                  color: Colors.pink.shade100,
                ),
                const SizedBox(width: 8),
                _SummaryCard(
                  title: 'Total Units',
                  value: '$totalUnits',
                  color: Colors.blue.shade100,
                ),
                const SizedBox(width: 8),
                _SummaryCard(
                  title: 'Low Stock',
                  value: '$lowStockCount',
                  color: lowStockCount > 0
                      ? Colors.orange.shade200
                      : Colors.green.shade100,
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12.0),
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Search flavor or package...',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                contentPadding: const EdgeInsets.symmetric(vertical: 0),
              ),
              onChanged: (value) => setState(() => _searchQuery = value),
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: filteredList.isEmpty
                ? const Center(child: Text('No ice cream flavors found.'))
                : ListView.builder(
              itemCount: filteredList.length,
              padding: const EdgeInsets.only(bottom: 80),
              itemBuilder: (context, index) {
                final item = filteredList[index];
                final isLowStock = item.quantity <= 5;

                return Card(
                  margin: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 6),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: isLowStock
                          ? Colors.orange.shade100
                          : Colors.pink.shade50,
                      child: Icon(
                        Icons.icecream,
                        color: isLowStock
                            ? Colors.deepOrange
                            : Colors.pink,
                      ),
                    ),
                    title: Text(
                      item.flavor,
                      style: const TextStyle(
                          fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text(
                      '${item.category} • \$${item.price.toStringAsFixed(2)}'
                          '${isLowStock ? " • LOW STOCK" : ""}',
                      style: TextStyle(
                        color: isLowStock
                            ? Colors.deepOrange
                            : Colors.grey.shade700,
                      ),
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.remove_circle_outline),
                          onPressed: () => _updateQuantity(item, -1),
                        ),
                        Text(
                          '${item.quantity}',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.add_circle_outline),
                          onPressed: () => _updateQuantity(item, 1),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete_outline,
                              color: Colors.redAccent),
                          onPressed: () => _deleteItem(item.id),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddFlavorDialog,
        icon: const Icon(Icons.add),
        label: const Text('Add Flavor'),
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final String title;
  final String value;
  final Color color;

  const _SummaryCard({
    required this.title,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            git push -u origin main      Text(
              value,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            Text(title, style: const TextStyle(fontSize: 12)),
          ],
        ),
      ),
    );
  }
}