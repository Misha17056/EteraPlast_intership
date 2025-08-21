import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../db/database_helper.dart' as model;
import '../ui/responsive.dart';

class ReportDetailsScreen extends StatefulWidget {
  final model.Report report;

  const ReportDetailsScreen({super.key, required this.report});

  @override
  State<ReportDetailsScreen> createState() => _ReportDetailsScreenState();
}

class _ReportDetailsScreenState extends State<ReportDetailsScreen> {
  late model.Report _report;
  bool _loading = true;
  List<model.ReportItem> _reportItems = [];
  List<model.Component> _components = [];
  final DateFormat _dateFormat = DateFormat('dd.MM.yyyy HH:mm');
  static const String _prefsRecentColorsKey = 'recent_colors';
  static const String _prefsRecentMaterialsKey = 'recent_materials';
  static const String _prefsRecentUnitsKey = 'recent_units';
  final ScrollController _hScrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _report = widget.report;
    _loadReportDetails();
  }

  @override
  void dispose() {
    _hScrollController.dispose();
    super.dispose();
  }

  Future<void> _loadReportDetails() async {
    setState(() => _loading = true);
    try {
      final db = model.DatabaseHelper();
      final items = await db.getReportItems(_report.id!);
      final components = await db.getComponents();
      setState(() {
        _reportItems = items;
        _components = components;
        _loading = false;
      });
    } catch (e) {
      setState(() => _loading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Помилка завантаження даних: $e')),
        );
      }
    }
  }

  Future<List<String>> _loadRecentList(String key) async {
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList(key) ?? const [];
    final seen = <String>{};
    final result = <String>[];
    for (final raw in list) {
      final v = raw.trim();
      if (v.isEmpty) continue;
      final low = v.toLowerCase();
      if (seen.add(low)) result.add(v);
    }
    return result.take(20).toList();
  }

  Future<void> _saveToRecentList(String key, String value, {int maxItems = 20}) async {
    final v = value.trim();
    if (v.isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    final existing = prefs.getStringList(key) ?? <String>[];

    final filtered = <String>[];
    final lowNew = v.toLowerCase();
    for (final item in existing) {
      if (item.trim().toLowerCase() != lowNew) filtered.add(item);
    }
    filtered.insert(0, v);

    if (filtered.length > maxItems) {
      filtered.removeRange(maxItems, filtered.length);
    }
    await prefs.setStringList(key, filtered);
  }

  // Helper method to get component name by id
  String _getComponentName(int componentId) {
    try {
      return _components.firstWhere(
        (c) => c.id == componentId,
        orElse: () => model.Component(
          id: -1,
          name: 'Невідомий компонент',
          article: 'N/A',
          subcategoryId: -1,
          quantity: 0,
        ),
      ).name;
    } catch (e) {
      return 'Помилка завантаження';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Звіт: ${_report.name}'),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit),
            onPressed: _editReport,
            tooltip: 'Редагувати звіт',
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: Responsive.pagePadding(context),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildReportInfoCard(),
                  const SizedBox(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Елементи звіту',
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _reportItems.isEmpty
                      ? _buildEmptyState()
                      : _buildReportItemsTable(),
                ],
              ),
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addReportItem,
        icon: const Icon(Icons.add),
        label: const Text('Додати елемент'),
      ),
    );
  }

  Widget _buildReportInfoCard() {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _report.name,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            if (_report.description?.isNotEmpty ?? false) ...[
              const SizedBox(height: 8),
              Text(
                _report.description!,
                style: Theme.of(context).textTheme.bodyLarge,
              ),
            ],
            const Divider(height: 32),
            LayoutBuilder(
              builder: (context, constraints) {
                final gap = Responsive.controlGap(context);
                return Wrap(
                  spacing: gap,
                  runSpacing: gap,
                  alignment: WrapAlignment.spaceBetween,
                  children: [
                    _buildInfoRow(
                      'Створено:',
                      _formatDate(_report.created),
                    ),
                    _buildInfoRow(
                      'Оновлено:',
                      _formatDate(_report.updated),
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).textTheme.bodySmall?.color?.withOpacity(0.7),
              ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: Theme.of(context).textTheme.bodyLarge,
        ),
      ],
    );
  }

  Widget _buildReportItemsTable() {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      child: LayoutBuilder(
        builder: (context, constraints) => Scrollbar(
          controller: _hScrollController,
          thumbVisibility: true,
          child: SingleChildScrollView(
            controller: _hScrollController,
            scrollDirection: Axis.horizontal,
            child: ConstrainedBox(
              constraints: BoxConstraints(minWidth: constraints.maxWidth),
              child: DataTable(
                columns: const [
                  DataColumn(label: Text('Компонент')),
                  DataColumn(label: Text('Кількість')),
                  DataColumn(label: Text('Одиниця виміру')),
                  DataColumn(label: Text('Колір')),
                  DataColumn(label: Text('Матеріал')),
                  DataColumn(label: Text('Дії')),
                ],
                rows: _reportItems.map((item) {
                  final componentName = _getComponentName(item.componentId);
                  return DataRow(
                    cells: [
                      DataCell(Text(componentName)),
                      DataCell(Text(item.quantity.toString())),
                      DataCell(Text(item.unit)),
                      DataCell(Text(item.color ?? '—')),
                      DataCell(Text(item.material ?? '—')),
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
                            onPressed: () => _editReportItem(item),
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
                            onPressed: () => _deleteReportItem(item),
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
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.list_alt, size: 64, color: Colors.grey),
          const SizedBox(height: 16),
          Text(
            'Немає елементів у звіті',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: Colors.grey,
                ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Додайте елементи за допомогою кнопки "Додати елемент"',
            style: TextStyle(color: Colors.grey),
          ),
        ],
      ),
    );
  }

  Future<void> _addReportItem() async {
  if (_components.isEmpty) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Немає доступних компонентів для додавання')),
      );
    }
    return;
  }

  // Load local history
  final recentColors = await _loadRecentList(_prefsRecentColorsKey);
  final recentMaterials = await _loadRecentList(_prefsRecentMaterialsKey);
  final recentUnits = await _loadRecentList(_prefsRecentUnitsKey);

  model.Component? selectedComponent = _components.first;
  final quantityController = TextEditingController(text: '1');
  final unitController = TextEditingController(text: '');
  final colorController = TextEditingController(text: selectedComponent.color ?? '');
  final materialController = TextEditingController(text: selectedComponent.material ?? '');

  List<String> _buildColorSuggestions() {
    final set = <String>{};
    final compColor = (selectedComponent?.color ?? '').trim();
    if (compColor.isNotEmpty) set.add(compColor);
    for (final c in recentColors) {
      final v = c.trim();
      if (v.isNotEmpty) set.add(v);
    }
    return set.toList();
  }

  List<String> _buildMaterialSuggestions() {
    final set = <String>{};
    final compMat = (selectedComponent?.material ?? '').trim();
    if (compMat.isNotEmpty) set.add(compMat);
    for (final m in recentMaterials) {
      final v = m.trim();
      if (v.isNotEmpty) set.add(v);
    }
    return set.toList();
  }

  final result = await showDialog<bool>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setState) {
        final colorSuggestions = _buildColorSuggestions();
        final materialSuggestions = _buildMaterialSuggestions();
        // Load unit suggestions (combine default and recent)
        final unitSuggestions = (() {
          final set = <String>{'шт.'};
          final current = unitController.text.trim();
          if (current.isNotEmpty) set.add(current);
          for (final u in recentUnits) {
            final v = u.trim();
            if (v.isNotEmpty) set.add(v);
          }
          return set.toList();
        })();

        return AlertDialog(
          title: const Text('Додати елемент до звіту'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<model.Component>(
                  value: selectedComponent,
                  decoration: const InputDecoration(
                    labelText: 'Компонент *',
                    border: OutlineInputBorder(),
                  ),
                  items: _components
                      .map((c) => DropdownMenuItem(
                            value: c,
                            child: Text('${c.article} - ${c.name}'),
                          ))
                      .toList(),
                  onChanged: (component) {
                    if (component != null) {
                      setState(() {
                        selectedComponent = component;
                        final c = (component.color ?? '').trim();
                        final m = (component.material ?? '').trim();
                        if (c.isNotEmpty) colorController.text = c;
                        if (m.isNotEmpty) materialController.text = m;
                      });
                    }
                  },
                ),
                const SizedBox(height: 16),

                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: quantityController,
                        decoration: const InputDecoration(
                          labelText: 'Кількість *',
                          border: OutlineInputBorder(),
                        ),
                        keyboardType: TextInputType.number,
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Autocomplete<String>(
                        optionsBuilder: (TextEditingValue tev) {
                          final q = tev.text.toLowerCase();
                          final src = unitSuggestions;
                          if (q.isEmpty) return src;
                          return src.where((s) => s.toLowerCase().contains(q));
                        },
                        onSelected: (String sel) {
                          unitController.text = sel;
                          setState(() {});
                        },
                        fieldViewBuilder: (context, controller, focusNode, onEditingComplete) {
                          controller.text = unitController.text;
                          controller.selection = TextSelection.fromPosition(
                            TextPosition(offset: controller.text.length),
                          );
                          return TextField(
                            controller: controller,
                            focusNode: focusNode,
                            onEditingComplete: onEditingComplete,
                            decoration: const InputDecoration(
                              labelText: 'Од. виміру *',
                              hintText: 'шт.',
                              border: OutlineInputBorder(),
                            ),
                            onChanged: (v) {
                              unitController.text = v;
                              setState(() {});
                            },
                          );
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Color autocomplete + history
                Autocomplete<String>(
                  optionsBuilder: (TextEditingValue tev) {
                    final q = tev.text.toLowerCase();
                    final src = colorSuggestions;
                    if (q.isEmpty) return src;
                    return src.where((s) => s.toLowerCase().contains(q));
                  },
                  onSelected: (String sel) => colorController.text = sel,
                  fieldViewBuilder: (context, controller, focusNode, onEditingComplete) {
                    controller.text = colorController.text;
                    controller.selection = TextSelection.fromPosition(
                      TextPosition(offset: controller.text.length),
                    );
                    return TextField(
                      controller: controller,
                      focusNode: focusNode,
                      onEditingComplete: onEditingComplete,
                      decoration: const InputDecoration(
                        labelText: 'Колір',
                        border: OutlineInputBorder(),
                      ),
                      onChanged: (v) => colorController.text = v,
                    );
                  },
                ),
                const SizedBox(height: 16),

                // Material autocomplete + history
                Autocomplete<String>(
                  optionsBuilder: (TextEditingValue tev) {
                    final q = tev.text.toLowerCase();
                    final src = materialSuggestions;
                    if (q.isEmpty) return src;
                    return src.where((s) => s.toLowerCase().contains(q));
                  },
                  onSelected: (String sel) => materialController.text = sel,
                  fieldViewBuilder: (context, controller, focusNode, onEditingComplete) {
                    controller.text = materialController.text;
                    controller.selection = TextSelection.fromPosition(
                      TextPosition(offset: controller.text.length),
                    );
                    return TextField(
                      controller: controller,
                      focusNode: focusNode,
                      onEditingComplete: onEditingComplete,
                      decoration: const InputDecoration(
                        labelText: 'Матеріал',
                        border: OutlineInputBorder(),
                      ),
                      onChanged: (v) => materialController.text = v,
                    );
                  },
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
              onPressed: quantityController.text.trim().isEmpty ||
                      unitController.text.trim().isEmpty ||
                      selectedComponent == null
                  ? null
                  : () => Navigator.of(context).pop(true),
              child: const Text('Додати'),
            ),
          ],
        );
      },
    ),
  );

  if (result == true && selectedComponent != null) {
    try {
      final quantity = double.tryParse(quantityController.text) ?? 0;
      final item = model.ReportItem(
        reportId: _report.id!,
        componentId: selectedComponent!.id!,
        quantity: quantity,
        unit: unitController.text.trim(),
        color: colorController.text.trim().isEmpty ? null : colorController.text.trim(),
        material: materialController.text.trim().isEmpty ? null : materialController.text.trim(),
      );
      await model.DatabaseHelper().insertReportItem(item);

      // Save to recent history
      if (colorController.text.trim().isNotEmpty) {
        await _saveToRecentList(_prefsRecentColorsKey, colorController.text.trim());
      }
      if (materialController.text.trim().isNotEmpty) {
        await _saveToRecentList(_prefsRecentMaterialsKey, materialController.text.trim());
      }
      if (unitController.text.trim().isNotEmpty) {
        await _saveToRecentList(_prefsRecentUnitsKey, unitController.text.trim());
      }

      if (mounted) {
        await _loadReportDetails();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Елемент додано до звіту')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Помилка додавання елемента: $e')),
        );
      }
    }
  }
}


  Future<void> _editReportItem(model.ReportItem item) async {
    final component = _components.firstWhere(
      (c) => c.id == item.componentId,
      orElse: () => model.Component(
        id: -1,
        name: 'Невідомий компонент',
        article: 'N/A',
        subcategoryId: -1,
        quantity: 0,
      ),
    );

    model.Component? selectedComponent = component;
    final quantityController = TextEditingController(text: item.quantity.toString());
    final unitController = TextEditingController(text: item.unit);
    final colorController = TextEditingController(text: item.color ?? '');
    final materialController = TextEditingController(text: item.material ?? '');

    // Load recent lists for suggestions
    final recentUnits = await _loadRecentList(_prefsRecentUnitsKey);

    final result = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Редагувати елемент'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<model.Component>(
                  value: selectedComponent,
                  decoration: const InputDecoration(
                    labelText: 'Компонент *',
                    border: OutlineInputBorder(),
                  ),
                  items: _components.map((c) => DropdownMenuItem(
                    value: c,
                    child: Text('${c.article} - ${c.name}'),
                  )).toList(),
                  onChanged: (component) {
                    if (component != null) {
                      setState(() {
                        selectedComponent = component;
                        colorController.text = component.color ?? colorController.text;
                        materialController.text = component.material ?? materialController.text;
                        if (unitController.text.isEmpty || unitController.text == 'шт.') {
                          unitController.text = component.material ?? 'шт.';
                        }
                      });
                    }
                  },
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: quantityController,
                        decoration: const InputDecoration(
                          labelText: 'Кількість *',
                          border: OutlineInputBorder(),
                        ),
                        keyboardType: TextInputType.number,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Autocomplete<String>(
                        optionsBuilder: (TextEditingValue tev) {
                          final q = tev.text.toLowerCase();
                          final base = <String>{'шт.'};
                          final current = unitController.text.trim();
                          if (current.isNotEmpty) base.add(current);
                          for (final u in recentUnits) {
                            final v = u.trim();
                            if (v.isNotEmpty) base.add(v);
                          }
                          final src = base.toList();
                          if (q.isEmpty) return src;
                          return src.where((s) => s.toLowerCase().contains(q));
                        },
                        onSelected: (String sel) {
                          unitController.text = sel;
                          setState(() {});
                        },
                        fieldViewBuilder: (context, controller, focusNode, onEditingComplete) {
                          controller.text = unitController.text;
                          controller.selection = TextSelection.fromPosition(
                            TextPosition(offset: controller.text.length),
                          );
                          return TextField(
                            controller: controller,
                            focusNode: focusNode,
                            onEditingComplete: onEditingComplete,
                            decoration: const InputDecoration(
                              labelText: 'Од. виміру *',
                              hintText: 'шт.',
                              border: OutlineInputBorder(),
                            ),
                            onChanged: (v) {
                              unitController.text = v;
                              setState(() {});
                            },
                          );
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: colorController,
                  decoration: const InputDecoration(
                    labelText: 'Колір',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: materialController,
                  decoration: const InputDecoration(
                    labelText: 'Матеріал',
                    border: OutlineInputBorder(),
                  ),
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
              onPressed: quantityController.text.trim().isEmpty ||
                      unitController.text.trim().isEmpty ||
                      selectedComponent == null
                  ? null
                  : () => Navigator.of(context).pop(true),
              child: const Text('Зберегти'),
            ),
          ],
        ),
      ),
    );

    if (result == true && selectedComponent != null) {
      try {
        final quantity = double.tryParse(quantityController.text) ?? 0;
        final updatedItem = model.ReportItem(
          id: item.id,
          reportId: item.reportId,
          componentId: selectedComponent!.id!,
          quantity: quantity,
          unit: unitController.text.trim(),
          color: colorController.text.trim().isEmpty ? null : colorController.text.trim(),
          material: materialController.text.trim().isEmpty ? null : materialController.text.trim(),
        );
        await model.DatabaseHelper().updateReportItem(updatedItem);
        // Save to recent history
        if (colorController.text.trim().isNotEmpty) {
          await _saveToRecentList(_prefsRecentColorsKey, colorController.text.trim());
        }
        if (materialController.text.trim().isNotEmpty) {
          await _saveToRecentList(_prefsRecentMaterialsKey, materialController.text.trim());
        }
        if (unitController.text.trim().isNotEmpty) {
          await _saveToRecentList(_prefsRecentUnitsKey, unitController.text.trim());
        }
        if (mounted) {
          await _loadReportDetails();
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Зміни збережено')),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Помилка оновлення елемента: $e')),
          );
        }
      }
    }
  }

  Future<void> _deleteReportItem(model.ReportItem item) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Видалити елемент?'),
        content: Text('Ви дійсно хочете видалити елемент зі звіту?'),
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
      try {
        await model.DatabaseHelper().deleteReportItem(item.id!);
        if (mounted) {
          await _loadReportDetails();
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Елемент видалено зі звіту')),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Помилка видалення елемента: $e')),
          );
        }
      }
    }
  }

  Future<void> _editReport() async {
    final nameController = TextEditingController(text: _report.name);
    final descriptionController = TextEditingController(text: _report.description ?? '');

    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Редагувати звіт'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: const InputDecoration(
                labelText: 'Назва звіту *',
                border: OutlineInputBorder(),
              ),
              autofocus: true,
            ),
            const SizedBox(height: 16),
            TextField(
              controller: descriptionController,
              decoration: const InputDecoration(
                labelText: 'Опис',
                border: OutlineInputBorder(),
                alignLabelWithHint: true,
              ),
              maxLines: 3,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Скасувати'),
          ),
          ElevatedButton(
            onPressed: nameController.text.trim().isEmpty
                ? null
                : () => Navigator.of(context).pop(true),
            child: const Text('Зберегти'),
          ),
        ],
      ),
    );

    if (result == true) {
      try {
        final updatedReport = model.Report(
          id: _report.id,
          name: nameController.text.trim(),
          description: descriptionController.text.trim().isEmpty
              ? null
              : descriptionController.text.trim(),
          created: _report.created,
          updated: DateTime.now().toIso8601String(),
        );
        await model.DatabaseHelper().updateReport(updatedReport);
        if (mounted) {
          setState(() => _report = updatedReport);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Зміни збережено')),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Помилка оновлення звіту: $e')),
          );
        }
      }
    }
  }

  

  String _formatDate(String dateString) {
    try {
      final date = DateTime.parse(dateString).toLocal();
      return _dateFormat.format(date);
    } catch (e) {
      return dateString;
    }
  }
}
