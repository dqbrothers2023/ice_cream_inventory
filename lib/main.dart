import 'dart:convert';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _ink = Color(0xFF302132);
const _mutedInk = Color(0xFF867986);
const _berry = Color(0xFFB63F73);
const _pageColor = Color(0xFFFFF8FA);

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
        colorScheme: ColorScheme.fromSeed(
          seedColor: _berry,
          surface: _pageColor,
        ),
        useMaterial3: true,
        scaffoldBackgroundColor: _pageColor,
        textTheme: ThemeData.light().textTheme.apply(
          bodyColor: _ink,
          displayColor: _ink,
        ),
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
  final TextEditingController _searchController = TextEditingController();
  List<IceCreamItem> _inventory = [];
  String _searchQuery = '';
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadInventory();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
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
    final String encoded = jsonEncode(
      _inventory.map((e) => e.toJson()).toList(),
    );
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

  void _showFlavorDialog({IceCreamItem? item}) {
    showDialog<void>(
      context: context,
      builder: (_) => _FlavorDialog(
        item: item,
        onSave: (flavor, category, quantity, price) {
          setState(() {
            if (item == null) {
              _inventory.add(
                IceCreamItem(
                  id: DateTime.now().millisecondsSinceEpoch.toString(),
                  flavor: flavor,
                  category: category,
                  quantity: quantity,
                  price: price,
                ),
              );
            } else {
              item
                ..flavor = flavor
                ..category = category
                ..quantity = quantity
                ..price = price;
            }
          });
          _saveInventory();
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filteredList = _inventory
        .where(
          (item) =>
              item.flavor.toLowerCase().contains(_searchQuery.toLowerCase()) ||
              item.category.toLowerCase().contains(_searchQuery.toLowerCase()),
        )
        .toList();

    final int totalUnits = _inventory.fold(
      0,
      (sum, item) => sum + item.quantity,
    );
    final int lowStockCount = _inventory
        .where((item) => item.quantity <= 5)
        .length;

    return Scaffold(
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: _berry))
          : Stack(
              children: [
                const Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [_pageColor, Color(0xFFF9F1F7)],
                      ),
                    ),
                  ),
                ),
                SafeArea(
                  bottom: false,
                  child: CustomScrollView(
                    slivers: [
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                        sliver: SliverToBoxAdapter(
                          child: _HomeHeader(flavorCount: _inventory.length),
                        ),
                      ),
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                        sliver: SliverToBoxAdapter(
                          child: Row(
                            children: [
                              _SummaryCard(
                                title: 'Flavors',
                                value: '${_inventory.length}',
                                icon: Icons.icecream_outlined,
                                accent: _berry,
                              ),
                              const SizedBox(width: 10),
                              _SummaryCard(
                                title: 'Total units',
                                value: '$totalUnits',
                                icon: Icons.inventory_2_outlined,
                                accent: const Color(0xFF7660B4),
                              ),
                              const SizedBox(width: 10),
                              _SummaryCard(
                                title: 'Low stock',
                                value: '$lowStockCount',
                                icon: Icons.notifications_none_rounded,
                                accent: lowStockCount > 0
                                    ? const Color(0xFFDB8A3B)
                                    : const Color(0xFF4F9A78),
                              ),
                            ],
                          ),
                        ),
                      ),
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(20, 22, 20, 18),
                        sliver: SliverToBoxAdapter(
                          child: _GlassPanel(
                            radius: 20,
                            child: TextField(
                              controller: _searchController,
                              onChanged: (value) =>
                                  setState(() => _searchQuery = value),
                              style: const TextStyle(
                                color: _ink,
                                fontWeight: FontWeight.w500,
                              ),
                              decoration: InputDecoration(
                                hintText: 'Search flavors or packages',
                                hintStyle: const TextStyle(color: _mutedInk),
                                prefixIcon: const Icon(
                                  Icons.search_rounded,
                                  color: _berry,
                                ),
                                suffixIcon: _searchQuery.isEmpty
                                    ? null
                                    : IconButton(
                                        tooltip: 'Clear search',
                                        onPressed: () {
                                          _searchController.clear();
                                          setState(() => _searchQuery = '');
                                        },
                                        icon: const Icon(
                                          Icons.close_rounded,
                                          color: _mutedInk,
                                        ),
                                      ),
                                border: InputBorder.none,
                                contentPadding: const EdgeInsets.symmetric(
                                  vertical: 17,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                        sliver: SliverToBoxAdapter(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              const Expanded(
                                child: Text(
                                  'Your collection',
                                  style: TextStyle(
                                    color: _ink,
                                    fontSize: 20,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.5,
                                  ),
                                ),
                              ),
                              Text(
                                '${filteredList.length} ${filteredList.length == 1 ? 'item' : 'items'}',
                                style: const TextStyle(
                                  color: _mutedInk,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (filteredList.isEmpty)
                        SliverFillRemaining(
                          hasScrollBody: false,
                          child: Center(
                            child: Padding(
                              padding: const EdgeInsets.only(bottom: 100),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.icecream_outlined,
                                    size: 38,
                                    color: _berry.withValues(alpha: 0.55),
                                  ),
                                  const SizedBox(height: 10),
                                  Text(
                                    _inventory.isEmpty
                                        ? 'Your freezer is waiting'
                                        : 'No flavors found',
                                    style: const TextStyle(
                                      color: _ink,
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  const Text(
                                    'Try another search or add a new flavor.',
                                    style: TextStyle(color: _mutedInk),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        )
                      else
                        SliverPadding(
                          padding: const EdgeInsets.fromLTRB(20, 0, 20, 112),
                          sliver: SliverList(
                            delegate: SliverChildBuilderDelegate((
                              context,
                              index,
                            ) {
                              final item = filteredList[index];
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: _InventoryCard(
                                  item: item,
                                  onDecrease: () => _updateQuantity(item, -1),
                                  onIncrease: () => _updateQuantity(item, 1),
                                  onEdit: () => _showFlavorDialog(item: item),
                                  onDelete: () => _deleteItem(item.id),
                                ),
                              );
                            }, childCount: filteredList.length),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showFlavorDialog,
        icon: const Icon(Icons.add),
        label: const Text('Add Flavor'),
        backgroundColor: _berry,
        foregroundColor: Colors.white,
        elevation: 5,
      ),
    );
  }
}

class _FlavorDialog extends StatefulWidget {
  final IceCreamItem? item;
  final void Function(
    String flavor,
    String category,
    int quantity,
    double price,
  )
  onSave;

  const _FlavorDialog({required this.item, required this.onSave});

  @override
  State<_FlavorDialog> createState() => _FlavorDialogState();
}

class _FlavorDialogState extends State<_FlavorDialog> {
  late final TextEditingController _flavorController;
  late final TextEditingController _quantityController;
  late final TextEditingController _priceController;
  final _formKey = GlobalKey<FormState>();
  late String _selectedCategory;

  @override
  void initState() {
    super.initState();
    final item = widget.item;
    _flavorController = TextEditingController(text: item?.flavor ?? '');
    _quantityController = TextEditingController(
      text: item?.quantity.toString() ?? '',
    );
    _priceController = TextEditingController(
      text: item?.price.toStringAsFixed(2) ?? '',
    );
    _selectedCategory = item?.category ?? 'Tub (5L)';
  }

  @override
  void dispose() {
    _flavorController.dispose();
    _quantityController.dispose();
    _priceController.dispose();
    super.dispose();
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;

    widget.onSave(
      _flavorController.text.trim(),
      _selectedCategory,
      int.parse(_quantityController.text),
      double.parse(_priceController.text),
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.item != null;

    return AlertDialog(
      title: Text(isEditing ? 'Edit Flavor' : 'Add Ice Cream Flavor'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _flavorController,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Flavor Name',
                  border: OutlineInputBorder(),
                ),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Enter a flavor name'
                    : null,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _selectedCategory,
                decoration: const InputDecoration(
                  labelText: 'Package Type',
                  border: OutlineInputBorder(),
                ),
                items: ['Tub (5L)', 'Cup (120ml)', 'Cone', 'Stick / Bar']
                    .map(
                      (category) => DropdownMenuItem(
                        value: category,
                        child: Text(category),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value != null) {
                    setState(() => _selectedCategory = value);
                  }
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _quantityController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Stock Quantity',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  final quantity = int.tryParse(value ?? '');
                  return quantity == null || quantity < 0
                      ? 'Enter a valid quantity'
                      : null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _priceController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Unit Price (\$)',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  final price = double.tryParse(value ?? '');
                  return price == null || price < 0
                      ? 'Enter a valid price'
                      : null;
                },
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _save,
          child: Text(isEditing ? 'Save Changes' : 'Add Stock'),
        ),
      ],
    );
  }
}

class _HomeHeader extends StatelessWidget {
  final int flavorCount;

  const _HomeHeader({required this.flavorCount});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(30),
      child: Stack(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(22, 20, 22, 24),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFFDB7197), Color(0xFF9B4D83)],
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.storefront_rounded,
                      size: 17,
                      color: Colors.white70,
                    ),
                    const SizedBox(width: 7),
                    const Text(
                      'SCOOP & STOCK',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.8,
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.18),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.28),
                        ),
                        borderRadius: BorderRadius.circular(30),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.circle,
                            size: 7,
                            color: Color(0xFFBFF1D4),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            '$flavorCount flavors',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 25),
                const Text(
                  'A little sweeter.',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 29,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.8,
                    height: 1.1,
                  ),
                ),
                const SizedBox(height: 7),
                const Text(
                  'Your stock, beautifully in order.',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            right: -36,
            bottom: -72,
            child: Container(
              width: 170,
              height: 170,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.12),
                  width: 24,
                ),
              ),
            ),
          ),
          Positioned(
            right: 68,
            top: -56,
            child: Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.08),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color accent;

  const _SummaryCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: _GlassPanel(
        radius: 20,
        padding: const EdgeInsets.fromLTRB(12, 13, 10, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 18, color: accent),
            const SizedBox(height: 10),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                style: const TextStyle(
                  color: _ink,
                  fontSize: 23,
                  height: 1,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.6,
                ),
              ),
            ),
            const SizedBox(height: 5),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                title,
                style: const TextStyle(
                  color: _mutedInk,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InventoryCard extends StatelessWidget {
  final IceCreamItem item;
  final VoidCallback onDecrease;
  final VoidCallback onIncrease;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _InventoryCard({
    required this.item,
    required this.onDecrease,
    required this.onIncrease,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final isLowStock = item.quantity <= 5;
    final accent = isLowStock ? const Color(0xFFCF7537) : _berry;

    return _GlassPanel(
      radius: 22,
      padding: const EdgeInsets.fromLTRB(14, 14, 12, 12),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.11),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Icon(Icons.icecream_rounded, color: accent, size: 23),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.flavor,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: _ink,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${item.category}  ·  \$${item.price.toStringAsFixed(2)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: _mutedInk,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Edit ${item.flavor}',
                onPressed: onEdit,
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.edit_outlined, color: _berry, size: 20),
              ),
              IconButton(
                tooltip: 'Delete ${item.flavor}',
                onPressed: onDelete,
                visualDensity: VisualDensity.compact,
                icon: const Icon(
                  Icons.delete_outline_rounded,
                  color: _mutedInk,
                  size: 21,
                ),
              ),
            ],
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Divider(height: 1, color: Color(0x1A867986)),
          ),
          Row(
            children: [
              if (isLowStock)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF0E4),
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: const Row(
                    children: [
                      Icon(
                        Icons.warning_amber_rounded,
                        size: 13,
                        color: Color(0xFFCF7537),
                      ),
                      SizedBox(width: 4),
                      Text(
                        'LOW STOCK',
                        style: TextStyle(
                          color: Color(0xFFB6662C),
                          fontSize: 9,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.6,
                        ),
                      ),
                    ],
                  ),
                )
              else
                const Text(
                  'IN STOCK',
                  style: TextStyle(
                    color: Color(0xFF4F9A78),
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.8,
                  ),
                ),
              const Spacer(),
              _QuantityButton(
                icon: Icons.remove_rounded,
                onPressed: onDecrease,
              ),
              SizedBox(
                width: 42,
                child: Text(
                  '${item.quantity}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: _ink,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              _QuantityButton(
                icon: Icons.add_rounded,
                onPressed: onIncrease,
                isPrimary: true,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _QuantityButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onPressed;
  final bool isPrimary;

  const _QuantityButton({
    required this.icon,
    required this.onPressed,
    this.isPrimary = false,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: isPrimary ? _berry : const Color(0xFFF4EAF0),
      borderRadius: BorderRadius.circular(11),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(11),
        child: SizedBox(
          width: 34,
          height: 34,
          child: Icon(icon, size: 18, color: isPrimary ? Colors.white : _ink),
        ),
      ),
    );
  }
}

class _GlassPanel extends StatelessWidget {
  final Widget child;
  final double radius;
  final EdgeInsetsGeometry padding;

  const _GlassPanel({
    required this.child,
    this.radius = 20,
    this.padding = const EdgeInsets.all(12),
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.72),
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.9),
              width: 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF70465E).withValues(alpha: 0.055),
                blurRadius: 22,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: child,
        ),
      ),
    );
  }
}
