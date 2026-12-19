import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_constants.dart';
import '../../core/widgets/kaamhub_ui.dart';
import '../../models/category_model.dart';
import '../../services/mock_category_service.dart';
import 'admin_shell.dart';

/// Admin screen for managing service categories (CRUD + enable/disable).
class AdminCategoriesScreen extends StatefulWidget {
  const AdminCategoriesScreen({super.key});

  @override
  State<AdminCategoriesScreen> createState() => _AdminCategoriesScreenState();
}

class _AdminCategoriesScreenState extends State<AdminCategoriesScreen> {
  final MockCategoryService _service = MockCategoryService();
  List<CategoryModel> _categories = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadCategories();
  }

  Future<void> _loadCategories() async {
    setState(() => _isLoading = true);
    final cats = await _service.getAllCategories();
    if (mounted) {
      setState(() {
        _categories = cats;
        _isLoading = false;
      });
    }
  }

  Future<void> _toggleCategory(CategoryModel cat) async {
    await _service.toggleCategory(cat.id, !cat.isEnabled);
    _loadCategories();
  }

  void _showAddEditDialog({CategoryModel? existing}) {
    final nameController = TextEditingController(text: existing?.name ?? '');
    final nameUrduController =
        TextEditingController(text: existing?.nameUrdu ?? '');
    final descController =
        TextEditingController(text: existing?.description ?? '');

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(existing == null ? 'Add Category' : 'Edit Category'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                decoration: const InputDecoration(labelText: 'Name (English)'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: nameUrduController,
                decoration: const InputDecoration(labelText: 'نام (اردو)'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: descController,
                decoration: const InputDecoration(labelText: 'Description'),
                maxLines: 2,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
            onPressed: () async {
              Navigator.pop(ctx);
              if (existing == null) {
                final id =
                    'cat_${nameController.text.toLowerCase().replaceAll(' ', '_')}_${DateTime.now().millisecondsSinceEpoch}';
                await _service.addCategory(
                  CategoryModel(
                    id: id,
                    name: nameController.text.trim(),
                    nameUrdu: nameUrduController.text.trim(),
                    description: descController.text.trim(),
                    sortOrder: _categories.length + 1,
                  ),
                );
              } else {
                await _service.updateCategory(
                  existing.copyWith(
                    name: nameController.text.trim(),
                    nameUrdu: nameUrduController.text.trim(),
                    description: descController.text.trim(),
                  ),
                );
              }
              _loadCategories();
            },
            child: Text(
              existing == null ? 'Add' : 'Save',
              style: const TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  void _confirmDelete(CategoryModel cat) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete Category'),
        content: Text(
          'Are you sure you want to delete "${cat.name}"? This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.emergency),
            onPressed: () async {
              Navigator.pop(context);
              await _service.deleteCategory(cat.id);
              _loadCategories();
            },
            child: const Text('Delete', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AdminShell(
      activeIndex: 5,
      pendingCount: 12,
      title: 'Service categories',
      subtitle: 'Add, edit, enable or disable trade categories',
      backLabel: 'Back to dashboard',
      onBack: () => Navigator.pop(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(
            alignment: Alignment.centerRight,
            child: SizedBox(
              width: 190,
              child: KhActionButton.primary(
                label: 'Add category',
                icon: Icons.add_rounded,
                height: 44,
                onPressed: () => _showAddEditDialog(),
              ),
            ),
          ),
          const SizedBox(height: 14),
          if (_isLoading)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: CircularProgressIndicator(),
              ),
            )
          else if (_categories.isEmpty)
            const KhCard(
              padding: EdgeInsets.all(24),
              child: Center(child: Text('No categories found.')),
            )
          else
            ..._categories.map((cat) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: KhCard(
                  color: cat.isEnabled ? AppColors.surface : AppColors.background,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  child: Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: cat.isEnabled
                              ? AppColors.primaryTint
                              : AppColors.surfaceMuted,
                          borderRadius: BorderRadius.circular(AppConstants.radiusS),
                        ),
                        child: Icon(
                          Icons.handyman_outlined,
                          color: cat.isEnabled
                              ? AppColors.primary
                              : AppColors.textMuted,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              cat.name,
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: cat.isEnabled
                                    ? AppColors.textPrimary
                                    : AppColors.textMuted,
                              ),
                            ),
                            Text(
                              cat.nameUrdu.isNotEmpty
                                  ? '${cat.nameUrdu} · ${cat.subCategories.length} sub-cats'
                                  : '${cat.subCategories.length} sub-categories',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      KhSwitch(
                        value: cat.isEnabled,
                        onChanged: (_) => _toggleCategory(cat),
                      ),
                      PopupMenuButton<String>(
                        onSelected: (val) {
                          if (val == 'edit') _showAddEditDialog(existing: cat);
                          if (val == 'delete') _confirmDelete(cat);
                        },
                        itemBuilder: (_) => const [
                          PopupMenuItem(value: 'edit', child: Text('Edit')),
                          PopupMenuItem(
                            value: 'delete',
                            child: Text(
                              'Delete',
                              style: TextStyle(color: AppColors.emergency),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }
}
