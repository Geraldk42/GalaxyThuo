import 'dart:io';
import 'package:drift/drift.dart' show Value;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import '../../../../core/constants/app_categories.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/providers/multi_shop_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/uuid_generator.dart';
import '../../../../shared/widgets/barcode_scanner_modal.dart';
import '../data/providers/product_management_provider.dart';

class AddEditProductScreen extends ConsumerStatefulWidget {
  final Product? product;

  const AddEditProductScreen({super.key, this.product});

  @override
  ConsumerState<AddEditProductScreen> createState() =>
      _AddEditProductScreenState();
}

class _AddEditProductScreenState extends ConsumerState<AddEditProductScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _priceController;
  late final TextEditingController _stockController;
  late final TextEditingController _thresholdController;
  late final TextEditingController _barcodeController;
  late String _selectedCategory;
  late bool _isActive;
  String? _selectedEmoji;
  String? _imagePath;
  final _picker = ImagePicker();

  final _productEmojis = AppCategories.productEmojis;

  @override
  void initState() {
    super.initState();
    final p = widget.product;
    _nameController = TextEditingController(text: p?.name ?? '');
    _priceController = TextEditingController(
      text: p != null ? p.price.toStringAsFixed(0) : '',
    );
    _stockController = TextEditingController(
      text: p != null ? p.stockQuantity.toString() : '20',
    );
    _thresholdController = TextEditingController(
      text: p != null ? p.lowStockThreshold.toString() : '5',
    );
    _barcodeController = TextEditingController(text: p?.barcode ?? '');
    _selectedCategory = p?.category ?? AppCategories.defaultCategoryDbValue;
    _isActive = p?.isActive ?? true;
    _imagePath = p?.imageUrl;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _priceController.dispose();
    _stockController.dispose();
    _thresholdController.dispose();
    _barcodeController.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      // Compress at capture: 600x600 px at 70% quality reduces size to ~40-60KB without visible quality loss
      final picked = await _picker.pickImage(
        source: source,
        maxWidth: 600,
        maxHeight: 600,
        imageQuality: 70,
      );
      if (picked != null) {
        // Save to persistent application documents directory so Android cache clean does not erase it
        final docsDir = await getApplicationDocumentsDirectory();
        final imagesDir = Directory('${docsDir.path}/product_images');
        if (!imagesDir.existsSync()) {
          await imagesDir.create(recursive: true);
        }
        final fileName = 'prod_${DateTime.now().millisecondsSinceEpoch}.jpg';
        final savedFile = await File(picked.path).copy('${imagesDir.path}/$fileName');

        setState(() {
          _imagePath = savedFile.path;
          _selectedEmoji = null;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not pick image: $e')),
        );
      }
    }
  }

  Future<void> _onSave() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final name = _nameController.text.trim();
    final price = double.parse(_priceController.text.trim());
    final stock = int.tryParse(_stockController.text.trim()) ?? 0;
    final threshold = int.tryParse(_thresholdController.text.trim()) ?? 5;
    final now = DateTime.now().toIso8601String();
    final id = widget.product?.id ?? generateId();

    final barcode = _barcodeController.text.trim();

    final companion = ProductsCompanion(
      id: Value(id),
      name: Value(name),
      category: Value(_selectedCategory),
      price: Value(price),
      imageUrl: Value(_imagePath),
      stockQuantity: Value(stock),
      lowStockThreshold: Value(threshold),
      barcode: Value(barcode.isNotEmpty ? barcode : null),
      isActive: Value(_isActive),
      createdAt: Value(widget.product?.createdAt ?? now),
      updatedAt: Value(now),
      syncedAt: const Value(null),
    );

    final controller = ref.read(productManagementControllerProvider);
    await controller.saveProduct(companion);

    if (mounted) {
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.product == null
                ? '$name added to inventory'
                : '$name updated successfully',
          ),
          backgroundColor: AppColors.primary,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.product != null;

    return Scaffold(
      backgroundColor: context.scaffoldBg,
      appBar: AppBar(
        backgroundColor: context.scaffoldBg,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, color: context.inkColor, size: 18),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          isEditing ? 'Edit Product' : 'Add New Product',
          style: GoogleFonts.inter(
            fontWeight: FontWeight.w700,
            fontSize: 18,
            letterSpacing: -0.3,
            color: context.inkColor,
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: TextButton(
              onPressed: _onSave,
              child: Text(
                'Save',
                style: GoogleFonts.inter(
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                  color: AppColors.primary,
                ),
              ),
            ),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            // Image / Emoji Preview Card
            Center(
              child: Stack(
                alignment: Alignment.bottomRight,
                children: [
                  Container(
                    width: 110,
                    height: 110,
                    decoration: BoxDecoration(
                      color: AppColors.categoryBg(_selectedCategory, isDark: context.isDarkMode),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: context.cardBg, width: 4),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.06),
                          blurRadius: 14,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Center(
                      child: _imagePath != null && File(_imagePath ?? '').existsSync()
                          ? ClipRRect(
                              borderRadius: BorderRadius.circular(20),
                              child: Image.file(
                                File(_imagePath ?? ''),
                                width: 110,
                                height: 110,
                                fit: BoxFit.cover,
                              ),
                            )
                          : Text(
                              _selectedEmoji ?? AppColors.categoryEmoji(_selectedCategory),
                              style: const TextStyle(fontSize: 52),
                            ),
                    ),
                  ),
                  PopupMenuButton<String>(
                    onSelected: (action) {
                      if (action == 'camera') _pickImage(ImageSource.camera);
                      if (action == 'gallery') _pickImage(ImageSource.gallery);
                    },
                    itemBuilder: (_) => [
                      const PopupMenuItem(
                        value: 'camera',
                        child: Row(children: [
                          Icon(Icons.camera_alt_outlined, size: 20),
                          SizedBox(width: 8),
                          Text('Take Photo'),
                        ]),
                      ),
                      const PopupMenuItem(
                        value: 'gallery',
                        child: Row(children: [
                          Icon(Icons.photo_library_outlined, size: 20),
                          SizedBox(width: 8),
                          Text('Choose from Gallery'),
                        ]),
                      ),
                    ],
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: const BoxDecoration(
                        color: AppColors.primary,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.camera_alt_rounded, color: Colors.white, size: 16),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Emoji fast selector row
            Center(
              child: Text(
                'Quick Emoji Icon',
                style: GoogleFonts.inter(fontSize: 12, color: AppColors.textLight),
              ),
            ),
            const SizedBox(height: 8),
            Center(
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.center,
                children: _productEmojis.map((emoji) {
                  final isSelected = _selectedEmoji == emoji;
                  return InkWell(
                    onTap: () {
                      setState(() {
                        _selectedEmoji = emoji;
                        _imagePath = null;
                      });
                    },
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: isSelected
                            ? AppColors.primaryLight.withValues(alpha: 0.3)
                            : context.cardBg,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isSelected ? AppColors.primary : context.borderColor,
                          width: isSelected ? 1.5 : 1,
                        ),
                      ),
                      child: Center(
                        child: Text(emoji, style: const TextStyle(fontSize: 22)),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 24),

            // Product Name
            _buildSectionLabel('Product Name'),
            TextFormField(
              controller: _nameController,
              textCapitalization: TextCapitalization.words,
              style: GoogleFonts.poppins(fontSize: 15, fontWeight: FontWeight.w600, color: context.inkColor),
              decoration: _inputDecoration('e.g. Tusker Lager 500ml', Icons.fastfood_outlined),
              validator: (v) {
                if (v == null || v.trim().isEmpty) return 'Please enter a product name';
                return null;
              },
            ),
            const SizedBox(height: 16),

            // Category Dropdown + Create New Category Button
            _buildSectionLabel('Category'),
            Row(
              children: [
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    decoration: BoxDecoration(
                      color: context.cardBg,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: context.borderColor),
                    ),
                    child: Builder(
                      builder: (context) {
                        final allCategories = ref.watch(allCategoriesMetaProvider);
                        final hasMatch = allCategories.any((c) => c.dbValue == _selectedCategory);
                        final dropdownValue = hasMatch
                            ? _selectedCategory
                            : AppCategories.defaultCategoryDbValue;
                        return DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: dropdownValue,
                            isExpanded: true,
                            dropdownColor: context.cardBg,
                            style: GoogleFonts.inter(
                              color: context.inkColor,
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                            ),
                            icon: const Icon(Icons.keyboard_arrow_down_rounded, color: AppColors.primary),
                            items: allCategories
                                .map((cat) => DropdownMenuItem(
                                      value: cat.dbValue,
                                      child: Text('${cat.emoji} ${cat.label}'),
                                    ))
                                .toList(),
                            onChanged: (cat) {
                              if (cat != null) setState(() => _selectedCategory = cat);
                            },
                          ),
                        );
                      },
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                SizedBox(
                  height: 50,
                  child: OutlinedButton.icon(
                    onPressed: _showCreateCategoryDialog,
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: Text(
                      'New',
                      style: GoogleFonts.inter(fontWeight: FontWeight.w700, fontSize: 13),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.primary,
                      side: BorderSide(color: AppColors.primary.withValues(alpha: 0.45)),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Price Field
            _buildSectionLabel('Price (KES)'),
            TextFormField(
              controller: _priceController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              style: GoogleFonts.poppins(fontSize: 15, fontWeight: FontWeight.w600, color: context.inkColor),
              decoration: _inputDecoration('e.g. 150', Icons.payments_outlined, prefixText: 'KES '),
              validator: (v) {
                if (v == null || v.trim().isEmpty) return 'Please enter a price';
                final n = double.tryParse(v.trim());
                if (n == null || n <= 0) return 'Please enter a valid price greater than 0';
                if (n > 10000000) return 'Price exceeds maximum allowed';
                return null;
              },
            ),
            const SizedBox(height: 16),

            // Barcode / SKU
            _buildSectionLabel('Barcode / SKU (Optional)'),
            TextFormField(
              controller: _barcodeController,
              keyboardType: TextInputType.text,
              style: GoogleFonts.poppins(fontSize: 15, fontWeight: FontWeight.w600, color: context.inkColor),
              decoration: _inputDecoration(
                'Scan or enter barcode',
                Icons.qr_code_2_outlined,
                suffixIcon: IconButton(
                  icon: const Icon(Icons.qr_code_scanner_rounded, color: AppColors.primary),
                  tooltip: 'Scan Barcode',
                  onPressed: () async {
                    final scanned = await BarcodeScannerModal.show(context);
                    if (scanned != null && scanned.isNotEmpty) {
                      _barcodeController.text = scanned;
                    }
                  },
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Inventory & Stock Tracking
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildSectionLabel('Stock Quantity'),
                      TextFormField(
                        controller: _stockController,
                        keyboardType: TextInputType.number,
                        style: GoogleFonts.poppins(fontSize: 15, fontWeight: FontWeight.w600, color: context.inkColor),
                        decoration: _inputDecoration('e.g. 25', Icons.inventory_2_outlined),
                        validator: (v) {
                          if (v == null || v.trim().isEmpty) return 'Enter stock';
                          final n = int.tryParse(v.trim());
                          if (n == null || n < 0) return 'Invalid';
                          if (n > 999999) return 'Max 999,999';
                          return null;
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildSectionLabel('Alert At Stock ≤'),
                      TextFormField(
                        controller: _thresholdController,
                        keyboardType: TextInputType.number,
                        style: GoogleFonts.poppins(fontSize: 15, fontWeight: FontWeight.w600, color: context.inkColor),
                        decoration: _inputDecoration('e.g. 5', Icons.notification_important_outlined),
                        validator: (v) {
                          if (v == null || v.trim().isEmpty) return 'Enter alert qty';
                          final n = int.tryParse(v.trim());
                          if (n == null || n < 0) return 'Invalid';
                          if (n > 99999) return 'Max 99,999';
                          return null;
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Active Toggle
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Material(
                color: Colors.transparent,
                borderRadius: BorderRadius.circular(16),
                child: SwitchListTile(
                  value: _isActive,
                  activeThumbColor: AppColors.primary,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  title: Text(
                    'Available for Sale',
                    style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 14),
                  ),
                  subtitle: Text(
                    _isActive
                        ? 'Item will appear on Cashier Sell Screen'
                        : 'Item is hidden from Cashier Sell Screen',
                    style: GoogleFonts.inter(fontSize: 12, color: AppColors.textLight),
                  ),
                  onChanged: (val) => setState(() => _isActive = val),
                ),
              ),
            ),
            const SizedBox(height: 32),

            // Big Save Button
            SizedBox(
              height: 52,
              child: ElevatedButton.icon(
                onPressed: _onSave,
                icon: const Icon(Icons.check_circle_rounded, size: 20),
                label: Text(
                  isEditing ? 'Update Product' : 'Add to Inventory',
                  style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 16),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  elevation: 0,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showCreateCategoryDialog() async {
    final nameCtrl = TextEditingController();
    String pickedEmoji = '🏷️';
    const categoryEmojis = [
      '🏷️', '🥃', '🍺', '🍷', '🍸', '🥤', '🍽️', '🍔', '🍕', '🥩', '🍿', '☕', '🫖', '💨', '🍫', '🧊',
    ];

    final created = await showDialog<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: ctx.cardBg,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text(
            'New Product Category',
            style: GoogleFonts.inter(fontWeight: FontWeight.w700, fontSize: 17, color: ctx.inkColor),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: nameCtrl,
                textCapitalization: TextCapitalization.words,
                autofocus: true,
                style: GoogleFonts.inter(fontSize: 14, color: ctx.inkColor, fontWeight: FontWeight.w600),
                decoration: InputDecoration(
                  hintText: 'e.g. Snacks, Whiskey, Shisha',
                  filled: true,
                  fillColor: ctx.elevatedBg,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Pick an icon',
                style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w600, color: ctx.inkSecondaryColor),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: categoryEmojis.map((e) {
                  final selected = e == pickedEmoji;
                  return GestureDetector(
                    onTap: () => setDialogState(() => pickedEmoji = e),
                    child: Container(
                      width: 38,
                      height: 38,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: selected ? AppColors.primary.withValues(alpha: 0.16) : ctx.elevatedBg,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: selected ? AppColors.primary : ctx.borderColor,
                          width: selected ? 1.5 : 1,
                        ),
                      ),
                      child: Text(e, style: const TextStyle(fontSize: 18)),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text('Cancel', style: GoogleFonts.inter(color: ctx.inkSecondaryColor)),
            ),
            ElevatedButton(
              onPressed: () async {
                final label = nameCtrl.text.trim();
                if (label.isEmpty) return;
                final cat = await ref
                    .read(multiShopControllerProvider)
                    .addCustomCategory(label: label, emoji: pickedEmoji);
                if (ctx.mounted) Navigator.of(ctx).pop(cat.dbValue);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              child: const Text('Create'),
            ),
          ],
        ),
      ),
    );

    if (created != null && mounted) {
      setState(() => _selectedCategory = created);
    }
  }

  Widget _buildSectionLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6, left: 4),
      child: Text(
        text,
        style: GoogleFonts.poppins(
          fontWeight: FontWeight.w700,
          fontSize: 13,
          color: context.inkColor,
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(String hint, IconData icon, {String? prefixText, Widget? suffixIcon}) {
    return InputDecoration(
      hintText: hint,
      hintStyle: GoogleFonts.inter(color: context.inkMutedColor, fontSize: 14),
      prefixText: prefixText,
      prefixStyle: GoogleFonts.inter(color: context.inkSecondaryColor, fontWeight: FontWeight.w600),
      prefixIcon: Icon(icon, color: context.inkMutedColor, size: 20),
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: context.cardBg,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: context.borderColor),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: context.borderColor),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AppColors.primary, width: 2),
      ),
    );
  }
}
