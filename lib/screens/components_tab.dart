import 'package:flutter/material.dart';
import '../db/database_helper.dart' as model;
import '../ui/responsive.dart';

class ComponentsTab extends StatefulWidget {
  final bool isWide;
  const ComponentsTab({super.key, required this.isWide});

  @override
  State<ComponentsTab> createState() => _ComponentsTabState();
}

class _ComponentsTabState extends State<ComponentsTab> {
  final TextEditingController _articleController = TextEditingController();
  model.Category? _selectedCategory;
  final ScrollController _horizontalScrollController = ScrollController();
  List<model.Category> _categories = [];
  List<model.Component> _components = [];
  List<model.Subcategory> _subcategories = [];
  Map<int, String> _subcategoryNames = {};
  Map<int, int> _subcategoryToCategory = {}; // subcategoryId -> categoryId
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadCategoriesAndComponents();
  }

  Future<void> _loadCategoriesAndComponents() async {
    setState(() => _loading = true);
    try {
      final cats = await model.DatabaseHelper().getCategories();
      final comps = await model.DatabaseHelper().getComponents();
      final subs = await model.DatabaseHelper().getSubcategories();
      final subMap = {for (var s in subs) s.id!: s.name};
      final subToCat = {for (var s in subs) s.id!: s.categoryId};
      setState(() {
        _categories = cats;
        _components = comps;
        _subcategories = subs;
        _subcategoryNames = subMap;
        _subcategoryToCategory = subToCat;
        // Синхронізувати _selectedCategory з _categories
        if (_selectedCategory != null) {
          final match = _categories.where((c) => c.id == _selectedCategory!.id);
          _selectedCategory = match.isNotEmpty ? match.first : null;
        }
        _loading = false;
      });
    } catch (e, st) {
      setState(() => _loading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Помилка завантаження: $e')),
        );
      }
    }
  }

  // Class-level dialog helpers used by multiple flows
  Future<String?> _showAddCategoryDialog(BuildContext context) async {
    String name = '';
    return showDialog<String>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) => AlertDialog(
            title: const Text('Нова категорія'),
            content: TextField(
              autofocus: true,
              onChanged: (v) {
                name = v;
                setState(() {});
              },
              decoration: const InputDecoration(labelText: 'Назва категорії'),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Скасувати'),
              ),
              ElevatedButton(
                onPressed: name.trim().isEmpty ? null : () => Navigator.pop(context, name.trim()),
                child: const Text('Додати'),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<String?> _showAddSubcategoryDialog(BuildContext context) async {
    String name = '';
    return showDialog<String>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) => AlertDialog(
            title: const Text('Нова підкатегорія'),
            content: TextField(
              autofocus: true,
              onChanged: (v) {
                name = v;
                setState(() {});
              },
              decoration: const InputDecoration(labelText: 'Назва підкатегорії'),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Скасувати'),
              ),
              ElevatedButton(
                onPressed: name.trim().isEmpty ? null : () => Navigator.pop(context, name.trim()),
                child: const Text('Додати'),
              ),
            ],
          ),
        );
      },
    );
  }

  // Restored: filter components by article and selected category
  List<model.Component> get _filteredComponents {
    return _components.where((c) {
      final byArticle = _articleController.text.isEmpty ||
          c.article.toLowerCase().contains(_articleController.text.toLowerCase());
      final byCategory = _selectedCategory == null ||
          (_subcategoryToCategory[c.subcategoryId] == _selectedCategory!.id);
      return byArticle && byCategory;
    }).toList();
  }

  Future<void> _showAddComponentDialog() async {
    final nameController = TextEditingController();
    final articleController = TextEditingController();
    final colorController = TextEditingController();
    final materialController = TextEditingController();
    List<model.Category> categories = [];
    List<model.Subcategory> subcategories = [];
    model.Category? selectedCategory;
    model.Subcategory? selectedSubcategory;
    try {
      categories = await model.DatabaseHelper().getCategories();
      if (categories.isNotEmpty) {
        selectedCategory = categories.first;
        subcategories = await model.DatabaseHelper().getSubcategories(categoryId: selectedCategory.id);
        if (subcategories.isNotEmpty) {
          selectedSubcategory = subcategories.first;
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Не вдалося завантажити категорії/підкатегорії: $e')),
        );
      }
      return;
    }
    if (categories.isEmpty) {
      // Створення категорії
      final catName = await _showAddCategoryDialog(context);
      if (catName == null || catName.trim().isEmpty) return;

      final catId = await model.DatabaseHelper().insertCategory(
        model.Category(name: catName.trim())
      );

      categories = await model.DatabaseHelper().getCategories();
      selectedCategory = categories.firstWhere((c) => c.id == catId, orElse: () => categories.first);

      // Створення підкатегорії
      final subName = await _showAddSubcategoryDialog(context);
      if (subName == null || subName.trim().isEmpty) return;

      final subId = await model.DatabaseHelper().insertSubcategory(
        model.Subcategory(name: subName.trim(), categoryId: selectedCategory!.id!)
      );

      subcategories = await model.DatabaseHelper().getSubcategories(
        categoryId: selectedCategory!.id!
      );
      selectedSubcategory = subcategories.firstWhere((s) => s.id == subId, orElse: () => subcategories.first);
    }

    if (subcategories.isEmpty) {
      final subName = await _showAddSubcategoryDialog(context);
      if (subName == null || subName.trim().isEmpty) return;

      final subId = await model.DatabaseHelper().insertSubcategory(
        model.Subcategory(name: subName.trim(), categoryId: selectedCategory!.id!)
      );

      subcategories = await model.DatabaseHelper().getSubcategories(
        categoryId: selectedCategory!.id!
      );
      selectedSubcategory = subcategories.firstWhere((s) => s.id == subId, orElse: () => subcategories.first);
    }

    await showDialog<bool>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            Future<void> reloadCategories({int? selectId}) async {
              categories = await model.DatabaseHelper().getCategories();
              if (categories.isNotEmpty) {
                if (selectId != null) {
                  selectedCategory = categories.firstWhere((c) => c.id == selectId, orElse: () => categories.first);
                } else if (selectedCategory != null) {
                  selectedCategory = categories.firstWhere((c) => c.id == selectedCategory!.id, orElse: () => categories.first);
                } else {
                  selectedCategory = categories.first;
                }
                setState(() {});
              }
            }
            Future<void> reloadSubcategories({int? selectId}) async {
              if (selectedCategory != null) {
                subcategories = await model.DatabaseHelper().getSubcategories(categoryId: selectedCategory!.id);
                if (subcategories.isNotEmpty) {
                  if (selectId != null) {
                    selectedSubcategory = subcategories.firstWhere((s) => s.id == selectId, orElse: () => subcategories.first);
                  } else if (selectedSubcategory != null) {
                    selectedSubcategory = subcategories.firstWhere((s) => s.id == selectedSubcategory!.id, orElse: () => subcategories.first);
                  } else {
                    selectedSubcategory = subcategories.first;
                  }
                } else {
                  selectedSubcategory = null;
                }
                setState(() {});
              }
            }
            return AlertDialog(
              title: const Text('Додати компонент'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: nameController,
                      autofocus: true,
                      decoration: const InputDecoration(labelText: 'Назва *'),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: articleController,
                      decoration: const InputDecoration(labelText: 'Артикул *'),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: colorController,
                      decoration: const InputDecoration(labelText: 'Колір'),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: materialController,
                      decoration: const InputDecoration(labelText: 'Матеріал'),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<model.Category>(
                            value: selectedCategory,
                            decoration: const InputDecoration(labelText: 'Категорія *'),
                            items: categories.map((cat) => DropdownMenuItem<model.Category>(
                              value: cat,
                              child: Text(cat.name, overflow: TextOverflow.ellipsis),
                            )).toList(),
                            onChanged: (cat) async {
                              selectedCategory = cat;
                              subcategories = await model.DatabaseHelper().getSubcategories(categoryId: selectedCategory!.id);
                              selectedSubcategory = subcategories.isNotEmpty ? subcategories.first : null;
                              setState(() {});
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton(
                          icon: const Icon(Icons.add, size: 20, color: Color(0xFF1A1A1A)),
                          tooltip: 'Додати категорію',
                          onPressed: () async {
                            final name = await _showAddCategoryDialog(context);
                            if (name != null) {
                              final cat = model.Category(name: name);
                              await model.DatabaseHelper().insertCategory(cat);
                              await reloadCategories(selectId: cat.id);
                            }
                          },
                        ),
                        const SizedBox(width: 8),
                        IconButton(
                          icon: const Icon(Icons.delete, size: 20, color: Color(0xFFE53935)),
                          tooltip: 'Видалити вибрану категорію',
                          onPressed: (selectedCategory == null || selectedCategory?.id == null) ? null : () async {
                            final catId = selectedCategory!.id!;
                            final action = await showDialog<String>(
                              context: context,
                              builder: (context) => AlertDialog(
                                title: const Text('Видалити категорію?'),
                                content: const Text('Видалити всі компоненти цієї категорії чи перепризначити їх на іншу категорію?'),
                                actions: [
                                  TextButton(
                                    onPressed: () => Navigator.of(context).pop('cancel'),
                                    child: const Text('Скасувати'),
                                  ),
                                  TextButton(
                                    onPressed: () => Navigator.of(context).pop('delete'),
                                    child: const Text('Видалити всі'),
                                  ),
                                  TextButton(
                                    onPressed: () => Navigator.of(context).pop('reassign'),
                                    child: const Text('Перепризначити'),
                                  ),
                                ],
                              ),
                            );
                            if (action == 'delete') {
                              final subcats = await model.DatabaseHelper().getSubcategories(categoryId: catId);
                              for (final sub in subcats) {
                                final comps = await model.DatabaseHelper().getComponents(subcategoryId: sub.id!);
                                for (final comp in comps) {
                                  await model.DatabaseHelper().deleteComponent(comp.id!);
                                }
                                await model.DatabaseHelper().deleteSubcategory(sub.id!);
                              }
                              await model.DatabaseHelper().deleteCategory(catId);
                              if (_selectedCategory?.id == catId) {
                                setState(() {
                                  _selectedCategory = null; // Скинути фільтр
                                });
                              }
                              await _loadCategoriesAndComponents();
                            } else if (action == 'reassign') {
                              final otherCats = categories.where((c) => c.id != catId).toList();
                              if (otherCats.isEmpty) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('Немає інших категорій для перепризначення!')),
                                );
                                return;
                              }
                              final newCat = await showDialog<model.Category>(
                                context: context,
                                builder: (context) => SimpleDialog(
                                  title: const Text('Оберіть нову категорію'),
                                  children: otherCats.map((c) => SimpleDialogOption(
                                    child: Text(c.name),
                                    onPressed: () => Navigator.of(context).pop(c),
                                  )).toList(),
                                ),
                              );
                              if (newCat != null) {
                                final subcats = await model.DatabaseHelper().getSubcategories(categoryId: catId);
                                for (final sub in subcats) {
                                  final updatedSub = model.Subcategory(id: sub.id, name: sub.name, categoryId: newCat.id!);
                                  await model.DatabaseHelper().updateSubcategory(updatedSub);
                                }
                                await model.DatabaseHelper().deleteCategory(catId);
                                if (_selectedCategory?.id == catId) {
                                  setState(() {
                                    _selectedCategory = null;
                                  });
                                }
                                await _loadCategoriesAndComponents();
                              }
                            }
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<model.Subcategory>(
                            value: selectedSubcategory,
                            decoration: const InputDecoration(labelText: 'Підкатегорія *'),
                            items: subcategories.map((sub) => DropdownMenuItem<model.Subcategory>(
                              value: sub,
                              child: Text(sub.name, overflow: TextOverflow.ellipsis),
                            )).toList(),
                            onChanged: (sub) => setState(() => selectedSubcategory = sub),
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton(
                          icon: const Icon(Icons.add, size: 20, color: Color(0xFF1A1A1A)),
                          tooltip: 'Додати підкатегорію',
                          onPressed: (selectedCategory == null) ? null : () async {
                            final name = await _showAddSubcategoryDialog(context);
                            if (name != null) {
                              final sub = model.Subcategory(name: name, categoryId: selectedCategory!.id!);
                              await model.DatabaseHelper().insertSubcategory(sub);
                              await reloadSubcategories(selectId: sub.id);
                            }
                          },
                        ),
                        const SizedBox(width: 8),
                        IconButton(
                          icon: const Icon(Icons.delete, size: 20, color: Color(0xFFE53935)),
                          tooltip: 'Видалити вибрану підкатегорію',
                          onPressed: (selectedSubcategory == null || selectedSubcategory?.id == null) ? null : () async {
                            final subId = selectedSubcategory!.id!;
                            final action = await showDialog<String>(
                              context: context,
                              builder: (context) => AlertDialog(
                                title: const Text('Видалити підкатегорію?'),
                                content: const Text('Видалити всі компоненти цієї підкатегорії чи перепризначити їх на іншу підкатегорію?'),
                                actions: [
                                  TextButton(
                                    onPressed: () => Navigator.of(context).pop('cancel'),
                                    child: const Text('Скасувати'),
                                  ),
                                  TextButton(
                                    onPressed: () => Navigator.of(context).pop('delete'),
                                    child: const Text('Видалити всі'),
                                  ),
                                  TextButton(
                                    onPressed: () => Navigator.of(context).pop('reassign'),
                                    child: const Text('Перепризначити'),
                                  ),
                                ],
                              ),
                            );
                            if (action == 'delete') {
                              final comps = await model.DatabaseHelper().getComponents(subcategoryId: subId);
                              for (final comp in comps) {
                                await model.DatabaseHelper().deleteComponent(comp.id!);
                              }
                              await model.DatabaseHelper().deleteSubcategory(subId);
                              await _loadCategoriesAndComponents();
                            } else if (action == 'reassign') {
                              final otherSubs = subcategories.where((s) => s.id != subId).toList();
                              if (otherSubs.isEmpty) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('Немає інших підкатегорій для перепризначення!')),
                                );
                                return;
                              }
                              final newSub = await showDialog<model.Subcategory>(
                                context: context,
                                builder: (context) => SimpleDialog(
                                  title: const Text('Оберіть нову підкатегорію'),
                                  children: otherSubs.map((s) => SimpleDialogOption(
                                    child: Text(s.name),
                                    onPressed: () => Navigator.of(context).pop(s),
                                  )).toList(),
                                ),
                              );
                              if (newSub != null) {
                                final comps = await model.DatabaseHelper().getComponents(subcategoryId: subId);
                                for (final comp in comps) {
                                  final updated = model.Component(
                                    id: comp.id,
                                    name: comp.name,
                                    article: comp.article,
                                    color: comp.color,
                                    material: comp.material,
                                    subcategoryId: newSub.id!,
                                  );
                                  await model.DatabaseHelper().updateComponent(updated);
                                }
                                await model.DatabaseHelper().deleteSubcategory(subId);
                                await _loadCategoriesAndComponents();
                              }
                            }
                          },
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(false),
                  child: const Text('Скасувати'),
                ),
                ElevatedButton(
                  onPressed: () async {
                    if (nameController.text.trim().isEmpty || articleController.text.trim().isEmpty || selectedCategory == null || selectedSubcategory == null) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Заповніть обовʼязкові поля!')),
                      );
                      return;
                    }
                    final component = model.Component(
                      name: nameController.text.trim(),
                      article: articleController.text.trim(),
                      color: colorController.text.trim().isEmpty ? null : colorController.text.trim(),
                      material: materialController.text.trim().isEmpty ? null : materialController.text.trim(),
                      subcategoryId: selectedSubcategory!.id!,
                    );
                    await model.DatabaseHelper().insertComponent(component);
                    if (mounted) {
                      Navigator.of(context).pop(true);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Компонент додано!')),
                      );
                    }
                    await _loadCategoriesAndComponents();
                  },
                  child: const Text('Додати'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _showEditComponentDialog(model.Component comp) async {
    final nameController = TextEditingController(text: comp.name);
    final articleController = TextEditingController(text: comp.article);
    final colorController = TextEditingController(text: comp.color ?? '');
    final materialController = TextEditingController(text: comp.material ?? '');
    List<model.Category> categories = await model.DatabaseHelper().getCategories();
    model.Category? selectedCategory = categories.firstWhere((c) => c.id == _subcategoryToCategory[comp.subcategoryId], orElse: () => categories.first);
    List<model.Subcategory> subcategories = await model.DatabaseHelper().getSubcategories(categoryId: selectedCategory.id);
    model.Subcategory? selectedSubcategory;
    if (subcategories.isNotEmpty) {
      try {
        selectedSubcategory = subcategories.firstWhere((s) => s.id == comp.subcategoryId);
      } catch (_) {
        selectedSubcategory = subcategories.first;
      }
    } else {
      selectedSubcategory = null;
    }
    await showDialog<bool>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            Future<void> reloadCategories({int? selectId}) async {
              categories = await model.DatabaseHelper().getCategories();
              if (categories.isNotEmpty) {
                if (selectId != null) {
                  selectedCategory = categories.firstWhere((c) => c.id == selectId, orElse: () => categories.first);
                } else if (selectedCategory != null) {
                  selectedCategory = categories.firstWhere((c) => c.id == selectedCategory!.id, orElse: () => categories.first);
                } else {
                  selectedCategory = categories.first;
                }
                setState(() {});
              }
            }
            Future<void> reloadSubcategories({int? selectId}) async {
              if (selectedCategory != null) {
                subcategories = await model.DatabaseHelper().getSubcategories(categoryId: selectedCategory!.id);
                if (subcategories.isNotEmpty) {
                  if (selectId != null) {
                    selectedSubcategory = subcategories.firstWhere((s) => s.id == selectId, orElse: () => subcategories.first);
                  } else if (selectedSubcategory != null) {
                    selectedSubcategory = subcategories.firstWhere((s) => s.id == selectedSubcategory!.id, orElse: () => subcategories.first);
                  } else {
                    selectedSubcategory = subcategories.first;
                  }
                } else {
                  selectedSubcategory = null;
                }
                setState(() {});
              }
            }
            return AlertDialog(
              title: const Text('Редагувати компонент'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: nameController,
                      autofocus: true,
                      decoration: const InputDecoration(labelText: 'Назва *'),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: articleController,
                      decoration: const InputDecoration(labelText: 'Артикул *'),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: colorController,
                      decoration: const InputDecoration(labelText: 'Колір'),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: materialController,
                      decoration: const InputDecoration(labelText: 'Матеріал'),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<model.Category>(
                            value: selectedCategory,
                            decoration: const InputDecoration(labelText: 'Категорія *'),
                            items: categories.map((cat) => DropdownMenuItem<model.Category>(
                              value: cat,
                              child: Text(cat.name, overflow: TextOverflow.ellipsis),
                            )).toList(),
                            onChanged: (cat) async {
                              selectedCategory = cat;
                              subcategories = await model.DatabaseHelper().getSubcategories(categoryId: selectedCategory!.id);
                              selectedSubcategory = subcategories.isNotEmpty ? subcategories.first : null;
                              setState(() {});
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton(
                          icon: const Icon(Icons.add, size: 20, color: Color(0xFF1A1A1A)),
                          tooltip: 'Додати категорію',
                          onPressed: () async {
                            String name = '';
                            final newName = await showDialog<String>(
                              context: context,
                              builder: (context) => AlertDialog(
                                title: const Text('Нова категорія'),
                                content: TextField(
                                  autofocus: true,
                                  onChanged: (v) => name = v,
                                  decoration: const InputDecoration(labelText: 'Назва категорії'),
                                ),
                                actions: [
                                  TextButton(onPressed: () => Navigator.pop(context), child: const Text('Скасувати')),
                                  ElevatedButton(onPressed: () => Navigator.pop(context, name), child: const Text('Додати')),
                                ],
                              ),
                            );
                            if (newName != null && newName.trim().isNotEmpty) {
                              final cat = model.Category(name: newName.trim());
                              await model.DatabaseHelper().insertCategory(cat);
                              await reloadCategories(selectId: cat.id);
                              await reloadSubcategories();
                            }
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<model.Subcategory>(
                            value: selectedSubcategory,
                            decoration: const InputDecoration(labelText: 'Підкатегорія *'),
                            items: subcategories.map((sub) => DropdownMenuItem<model.Subcategory>(
                              value: sub,
                              child: Text(sub.name, overflow: TextOverflow.ellipsis),
                            )).toList(),
                            onChanged: (sub) => setState(() => selectedSubcategory = sub),
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton(
                          icon: const Icon(Icons.add, size: 20, color: Color(0xFF1A1A1A)),
                          tooltip: 'Додати підкатегорію',
                          onPressed: selectedCategory == null ? null : () async {
                            String name = '';
                            final newName = await showDialog<String>(
                              context: context,
                              builder: (context) => AlertDialog(
                                title: const Text('Нова підкатегорія'),
                                content: TextField(
                                  autofocus: true,
                                  onChanged: (v) => name = v,
                                  decoration: const InputDecoration(labelText: 'Назва підкатегорії'),
                                ),
                                actions: [
                                  TextButton(onPressed: () => Navigator.pop(context), child: const Text('Скасувати')),
                                  ElevatedButton(onPressed: () => Navigator.pop(context, name), child: const Text('Додати')),
                                ],
                              ),
                            );
                            if (newName != null && newName.trim().isNotEmpty) {
                              final sub = model.Subcategory(name: newName.trim(), categoryId: selectedCategory!.id!);
                              await model.DatabaseHelper().insertSubcategory(sub);
                              await reloadSubcategories(selectId: sub.id);
                            }
                          },
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(false),
                  child: const Text('Скасувати'),
                ),
                ElevatedButton(
                  onPressed: () async {
                    if (nameController.text.trim().isEmpty || articleController.text.trim().isEmpty || selectedCategory == null || selectedSubcategory == null) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Заповніть обовʼязкові поля!')),
                      );
                      return;
                    }
                    final updated = model.Component(
                      id: comp.id,
                      name: nameController.text.trim(),
                      article: articleController.text.trim(),
                      color: colorController.text.trim().isEmpty ? null : colorController.text.trim(),
                      material: materialController.text.trim().isEmpty ? null : materialController.text.trim(),
                      subcategoryId: selectedSubcategory!.id!,
                    );
                    await model.DatabaseHelper().updateComponent(updated);
                    if (mounted) {
                      Navigator.of(context).pop(true);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Компонент оновлено!')),
                      );
                    }
                    await _loadCategoriesAndComponents();
                  },
                  child: const Text('Зберегти'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  void dispose() {
    _articleController.dispose();
    _horizontalScrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: Responsive.pagePadding(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final gap = Responsive.controlGap(context);
              final isNarrow = constraints.maxWidth < 800;
              final searchWidth = isNarrow ? constraints.maxWidth : 240.0;
              final categoryWidth = isNarrow ? constraints.maxWidth : 260.0;
              return Wrap(
                spacing: gap,
                runSpacing: gap,
                crossAxisAlignment: WrapCrossAlignment.center,
                alignment: WrapAlignment.spaceBetween,
                children: [
                  SizedBox(
                    width: searchWidth,
                    child: TextField(
                      controller: _articleController,
                      decoration: const InputDecoration(
                        labelText: 'Артикул',
                        prefixIcon: Icon(Icons.search),
                      ),
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                  SizedBox(
                    width: categoryWidth,
                    child: DropdownButtonFormField<model.Category?>(
                      value: _selectedCategory,
                      decoration: const InputDecoration(
                        labelText: 'Категорія',
                        prefixIcon: Icon(Icons.category),
                      ),
                      items: [
                        const DropdownMenuItem<model.Category?>(
                          value: null,
                          child: Text('Усі категорії', style: TextStyle(fontStyle: FontStyle.italic)),
                        ),
                        ..._categories.map((cat) => DropdownMenuItem<model.Category?>(
                              value: cat,
                              child: Text(cat.name, overflow: TextOverflow.ellipsis),
                            )),
                      ],
                      onChanged: (model.Category? cat) async {
                        setState(() => _selectedCategory = cat);
                        await _loadCategoriesAndComponents();
                      },
                      isExpanded: true,
                      menuMaxHeight: 300,
                    ),
                  ),
                  ElevatedButton.icon(
                    onPressed: _showAddComponentDialog,
                    icon: const Icon(Icons.add),
                    label: const Text('Додати компонент'),
                  ),
                ],
              );
            },
          ),
          SizedBox(height: Responsive.sectionGap(context)),
          _loading
              ? const Center(child: CircularProgressIndicator())
              : Expanded(
                  child: Card(
                    elevation: 2,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    child: LayoutBuilder(
                      builder: (context, constraints) => Scrollbar(
                        controller: _horizontalScrollController,
                        thumbVisibility: true,
                        child: SingleChildScrollView(
                          controller: _horizontalScrollController,
                          scrollDirection: Axis.horizontal,
                          child: ConstrainedBox(
                            constraints: BoxConstraints(minWidth: constraints.maxWidth),
                            child: DataTable(
                              columns: const [
                                DataColumn(label: Text('Артикул', style: TextStyle(fontWeight: FontWeight.bold))),
                                DataColumn(label: Text('Назва', style: TextStyle(fontWeight: FontWeight.bold))),
                                DataColumn(label: Text('Категорія', style: TextStyle(fontWeight: FontWeight.bold))),
                                DataColumn(label: Text('Підкатегорія', style: TextStyle(fontWeight: FontWeight.bold))),
                                DataColumn(label: Text('Колір', style: TextStyle(fontWeight: FontWeight.bold))),
                                DataColumn(label: Text('Матеріал', style: TextStyle(fontWeight: FontWeight.bold))),
                                DataColumn(label: Text('Дії', style: TextStyle(fontWeight: FontWeight.bold))),
                              ],
                              rows: _filteredComponents.map((comp) {
                                  final subcatName = _subcategoryNames[comp.subcategoryId] ?? '—';
                                  final catId = _subcategoryToCategory[comp.subcategoryId];
                                  final catName = catId != null ? _categories.firstWhere((c) => c.id == catId, orElse: () => model.Category(id: null, name: '—')).name : '—';
                                  return DataRow(
                                    cells: [
                                      DataCell(Text(comp.article)),
                                      DataCell(Text(comp.name)),
                                      DataCell(Text(catName)),
                                      DataCell(Text(subcatName)),
                                      DataCell(Text(comp.color ?? '—')),
                                      DataCell(Text(comp.material ?? '—')),
                                      DataCell(Row(
                                        children: [
                                          IconButton(
                                            icon: const Icon(Icons.edit),
                                            tooltip: 'Редагувати',
                                            splashRadius: 22,
                                            color: const Color(0xFF1A1A1A),
                                            style: IconButton.styleFrom(
                                              backgroundColor: Colors.transparent,
                                              elevation: 0,
                                            ),
                                            onPressed: () => _showEditComponentDialog(comp),
                                          ),
                                          IconButton(
                                            icon: const Icon(Icons.delete),
                                            tooltip: 'Видалити',
                                            splashRadius: 22,
                                            color: const Color(0xFFE53935),
                                            style: IconButton.styleFrom(
                                              backgroundColor: Colors.transparent,
                                              elevation: 0,
                                            ),
                                            onPressed: () async {
                                              final confirm = await showDialog<bool>(
                                                context: context,
                                                builder: (context) => AlertDialog(
                                                  title: const Text('Видалити компонент?'),
                                                  content: Text('Ви дійсно хочете видалити компонент "${comp.name}"?'),
                                                  actions: [
                                                    TextButton(
                                                      onPressed: () => Navigator.of(context).pop(false),
                                                      child: const Text('Скасувати'),
                                                    ),
                                                    ElevatedButton(
                                                      onPressed: () => Navigator.of(context).pop(true),
                                                      style: ElevatedButton.styleFrom(
                                                        backgroundColor: const Color(0xFFE53935),
                                                        foregroundColor: Colors.white,
                                                      ),
                                                      child: const Text('Видалити'),
                                                    ),
                                                  ],
                                                ),
                                              );
                                              if (confirm == true) {
                                                await model.DatabaseHelper().deleteComponent(comp.id!);
                                                await _loadCategoriesAndComponents();
                                                if (mounted) {
                                                  ScaffoldMessenger.of(context).showSnackBar(
                                                    const SnackBar(content: Text('Компонент видалено!')),
                                                  );
                                                }
                                              }
                                            },
                                          ),
                                        ],
                                      )),
                                    ],
                                  );
                                }).toList(),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
        ],
      ),
    );
  }
}
