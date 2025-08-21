import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:pdf/pdf.dart' as pdf;
import 'package:pdf/widgets.dart' as pw;
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter/material.dart';
import '../ui/responsive.dart';
import 'package:intl/intl.dart';
import '../db/database_helper.dart' as model;
import 'report_details_screen.dart';

class ReportsTab extends StatefulWidget {
  const ReportsTab({super.key});

  @override
  State<ReportsTab> createState() => _ReportsTabState();
}

class _ReportsTabState extends State<ReportsTab> {
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _horizontalScrollController = ScrollController();
  List<model.Report> _reports = [];
  bool _loading = true;
  DateTimeRange? _dateRange;
  final DateFormat _dateFormat = DateFormat('dd.MM.yyyy');

  @override
  void initState() {
    super.initState();
    _loadReports();
  }

  Future<void> _exportReportPdf(model.Report report) async {
    try {
    final db = model.DatabaseHelper();
    final items = await db.getReportItems(report.id!);
    final components = await db.getComponents();

    // Побудова PDF звіту
    final bytes = await _buildReportPdf(report, items, components);

    final suggestedName =
        'report_${report.id ?? ''}_${DateFormat('yyyyMMdd_HHmm').format(DateTime.now())}.pdf';

    if (Platform.isAndroid || Platform.isIOS) {
      final savedPath = await FilePicker.platform.saveFile(
        dialogTitle: 'Зберегти звіт як...',
        fileName: suggestedName,
        type: FileType.custom,
        allowedExtensions: ['pdf'],
        bytes: bytes,
      );
      if (savedPath == null) return;
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Експортовано (PDF): $savedPath')),
        );
      }
    } else {
      final savePath = await FilePicker.platform.saveFile(
        dialogTitle: 'Зберегти звіт як...',
        fileName: suggestedName,
        type: FileType.custom,
        allowedExtensions: ['pdf'],
      );
      if (savePath == null) return;
      final file = File(savePath);
      await file.writeAsBytes(bytes, flush: true);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Експортовано (PDF): $savePath')),
        );
      }
    }
    // end of if/else inside try
  }
  catch (e) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Помилка експорту PDF: $e')),
      );
    }
  }
  // close _exportReportPdf
}


  Future<Uint8List> _buildReportPdf(
  model.Report report,
  List<model.ReportItem> items,
  List<model.Component> components,
) async {
  // Завантажуємо кириличний шрифт, без fallback
  final regularData = await rootBundle.load('assets/fonts/NotoSans-Regular.ttf');
  final boldData = await rootBundle.load('assets/fonts/NotoSans-Bold.ttf');
  final baseFont = pw.Font.ttf(regularData.buffer.asByteData());
  final boldFont = pw.Font.ttf(boldData.buffer.asByteData());
  final theme = pw.ThemeData.withFont(base: baseFont, bold: boldFont);

  final doc = pw.Document();
  final numberFmt = NumberFormat('#,##0', 'uk_UA');

  String norm(String? v) => (v == null || v.trim().isEmpty) ? '—' : v.trim();
  String normNum(num? n) => n == null ? '0' : numberFmt.format(n);

  // Будуємо таблицю
  List<List<String>> rows = [
    ['Компонент', 'Артикул', 'Кількість', 'Одиниця', 'Колір', 'Матеріал'],
  ];

  for (final item in items) {
    final comp = components.firstWhere(
      (c) => c.id == item.componentId,
      orElse: () => model.Component(
        id: -1,
        name: 'Невідомий компонент',
        article: 'N/A',
        subcategoryId: -1,
        quantity: 0,
      ),
    );
    rows.add([
      norm(comp.name),
      norm(comp.article),
      normNum(item.quantity),
      norm(item.unit),
      norm(item.color),
      norm(item.material),
    ]);
  }

  // Додаємо сторінку зі звітом
  doc.addPage(
    pw.MultiPage(
      pageTheme: pw.PageTheme(
        margin: const pw.EdgeInsets.all(24),
        theme: theme,
      ),
      build: (context) => [
        pw.Text(
          'Звіт: ${report.name}',
          style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold),
        ),
        pw.SizedBox(height: 6),
        pw.Text('Створено: ${_formatDate(report.created)}'),
        pw.Text('Оновлено: ${_formatDate(report.updated)}'),
        pw.SizedBox(height: 6),
        pw.Text('Опис: ${norm(report.description)}'),
        pw.SizedBox(height: 16),
        pw.TableHelper.fromTextArray(
          headers: rows.first,
          data: rows.sublist(1),
          headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold),
          headerDecoration: pw.BoxDecoration(color: pdf.PdfColors.grey300),
          cellAlignment: pw.Alignment.centerLeft,
          cellPadding: const pw.EdgeInsets.symmetric(vertical: 6, horizontal: 4),
          border: pw.TableBorder.all(color: pdf.PdfColors.grey400, width: 0.5),
        ),
      ],
    ),
  );

  return await doc.save();
}

  Future<void> _loadReports() async {
    setState(() => _loading = true);
    try {
      final reports = await model.DatabaseHelper().getReports();
      setState(() {
        _reports = reports;
        _loading = false;
      });
    } catch (e) {
      setState(() => _loading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Помилка завантаження звітів: $e')),
        );
      }
    }
  }

  List<model.Report> get _filteredReports {
    var filtered = _reports;
    
    if (_searchController.text.isNotEmpty) {
      final searchTerm = _searchController.text.toLowerCase();
      filtered = filtered.where((report) => 
        report.name.toLowerCase().contains(searchTerm) ||
        (report.description?.toLowerCase().contains(searchTerm) ?? false)
      ).toList();
    }
    
    if (_dateRange != null) {
      filtered = filtered.where((report) {
        final reportDate = DateTime.parse(report.created).toLocal();
        return !reportDate.isBefore(_dateRange!.start) && 
               !reportDate.isAfter(_dateRange!.end.add(const Duration(days: 1)));
      }).toList();
    }
    
    return filtered;
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isNarrow = constraints.maxWidth < 800;
        final searchWidth = isNarrow ? constraints.maxWidth : 300.0;
        return Padding(
          padding: Responsive.pagePadding(context),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: Responsive.controlGap(context),
                runSpacing: Responsive.controlGap(context),
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  SizedBox(
                    width: searchWidth,
                    child: TextField(
                      controller: _searchController,
                      decoration: const InputDecoration(
                        labelText: 'Пошук',
                        prefixIcon: Icon(Icons.search),
                      ),
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: _selectDateRange,
                    icon: const Icon(Icons.date_range),
                    label: Text(
                      _dateRange == null
                          ? 'Всі дати'
                          : '${_dateFormat.format(_dateRange!.start)} - ${_dateFormat.format(_dateRange!.end)}',
                    ),
                  ),
                  ElevatedButton.icon(
                    onPressed: _createNewReport,
                    icon: const Icon(Icons.add),
                    label: const Text('Новий звіт'),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _buildReportsList(),
            ],
          ),
        );
      },
    );
  }

 Future<void> _exportReport(model.Report report) async {
  try {
    // Fetch details fresh
    final db = model.DatabaseHelper();
    final items = await db.getReportItems(report.id!);
    final components = await db.getComponents();

    // Build CSV bytes
    final csvBytes = _buildReportCsv(report, items, components);

    final suggestedName =
        'report_${report.id ?? ''}_${DateFormat('yyyyMMdd_HHmm').format(DateTime.now())}.csv';

    if (Platform.isAndroid || Platform.isIOS) {
      final savedPath = await FilePicker.platform.saveFile(
        dialogTitle: 'Зберегти звіт як...',
        fileName: suggestedName,
        type: FileType.custom,
        allowedExtensions: ['csv'],
        bytes: csvBytes,
      );
      if (savedPath == null) return; // canceled
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Експортовано: $savedPath')),
        );
      }
    } else {
      final savePath = await FilePicker.platform.saveFile(
        dialogTitle: 'Зберегти звіт як...',
        fileName: suggestedName,
        type: FileType.custom,
        allowedExtensions: ['csv'],
      );
      if (savePath == null) return; // canceled
      final file = File(savePath);
      await file.writeAsBytes(csvBytes, flush: true);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Експортовано: $savePath')),
        );
      }
    }
  } catch (e) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Помилка експорту: $e')),
      );
    }
  }
}

/// Створює CSV-звіт у вигляді байтів (UTF-8 з BOM)
Uint8List _buildReportCsv(
  model.Report report,
  List<model.ReportItem> items,
  List<model.Component> components,
) {
  final sb = StringBuffer();

  // Допоміжні функції для лапкування
  String esc(String? v) =>
      '"${(v?.trim().isEmpty ?? true ? '—' : v!).replaceAll('"', '""')}"';
  String escNum(num? v) => '"${v ?? 0}"';

  // Шапка звіту
  sb.writeln('Звіт;${esc(report.name)}');
  sb.writeln('Створено;${esc(_formatDate(report.created))}');
  sb.writeln('Оновлено;${esc(_formatDate(report.updated))}');
  sb.writeln('Опис;${esc(report.description)}');
  sb.writeln();

  // Заголовок таблиці
  sb.writeln('Компонент;Артикул;Кількість;Одиниця;Колір;Матеріал');

  // Рядки таблиці
  for (final item in items) {
    final comp = components.firstWhere(
      (c) => c.id == item.componentId,
      orElse: () => model.Component(
        id: -1,
        name: 'Невідомий компонент',
        article: 'N/A',
        subcategoryId: -1,
        quantity: 0,
      ),
    );
    sb.writeln([
      esc(comp.name),
      esc(comp.article),
      escNum(item.quantity),
      esc(item.unit),
      esc(item.color),
      esc(item.material),
    ].join(';'));
  }

  // Додаємо BOM
  final raw = <int>[0xEF, 0xBB, 0xBF] + utf8.encode(sb.toString());
  return Uint8List.fromList(raw);
}

  Widget _buildReportsList() {
    if (_loading) {
      return const Expanded(
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (_filteredReports.isEmpty) {
      return const Expanded(
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.receipt_long, size: 64, color: Colors.grey),
              SizedBox(height: 16),
              Text(
                'Звітів не знайдено',
                style: TextStyle(fontSize: 16, color: Colors.grey),
              ),
            ],
          ),
        ),
      );
    }

    return Expanded(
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
                    DataColumn(label: Text('Назва', style: TextStyle(fontWeight: FontWeight.bold))),
                    DataColumn(label: Text('Створено', style: TextStyle(fontWeight: FontWeight.bold))),
                    DataColumn(label: Text('Оновлено', style: TextStyle(fontWeight: FontWeight.bold))),
                    DataColumn(label: Text('Опис', style: TextStyle(fontWeight: FontWeight.bold))),
                    DataColumn(label: Text('Дії', style: TextStyle(fontWeight: FontWeight.bold))),
                  ],
                  rows: _filteredReports.map((report) {
                    return DataRow(
                      cells: [
                        DataCell(Text(report.name)),
                        DataCell(Text(_formatDate(report.created))),
                        DataCell(Text(_formatDate(report.updated))),
                        DataCell(Text(report.description ?? '—', maxLines: 2, overflow: TextOverflow.ellipsis)),
                        DataCell(Row(
                          children: [
                            Theme(
                              data: Theme.of(context).copyWith(
                                splashColor: Colors.transparent,
                                highlightColor: Colors.transparent,
                                hoverColor: Colors.transparent,
                              ),
                              child: PopupMenuButton<String>(
                                icon: const Icon(Icons.file_download),
                                style: IconButton.styleFrom(
                                  backgroundColor: Colors.transparent,
                                  elevation: 0,
                                ),
                                tooltip: 'Експортувати',
                                color: Colors.white,
                                surfaceTintColor: Colors.white,
                                splashRadius: 22,
                                itemBuilder: (context) => const [
                                  PopupMenuItem(value: 'csv', child: Text('Експорт у CSV')),
                                  PopupMenuItem(value: 'pdf', child: Text('Експорт у PDF')),
                                ],
                                onSelected: (value) {
                                  if (value == 'csv') {
                                    _exportReport(report);
                                  } else if (value == 'pdf') {
                                    _exportReportPdf(report);
                                  }
                                },
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.edit),
                              tooltip: 'Редагувати',
                              splashRadius: 22,
                              color: const Color(0xFF1A1A1A),
                              style: IconButton.styleFrom(
                                backgroundColor: Colors.transparent,
                                elevation: 0,
                              ),
                              onPressed: () => _viewReport(report),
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
                              onPressed: () => _deleteReport(report),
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
    );
  }

  Future<void> _selectDateRange() async {
    final DateTimeRange? picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      initialDateRange: _dateRange,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: Color(0xFF1A1A1A),
              onPrimary: Colors.white,
              surface: Colors.white,
              onSurface: Colors.black,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() => _dateRange = picked);
    }
  }

  String _formatDate(String dateString) {
    try {
      final date = DateTime.parse(dateString).toLocal();
      return '${date.day.toString().padLeft(2, '0')}.${date.month.toString().padLeft(2, '0')}.${date.year} ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
    } catch (e) {
      return dateString;
    }
  }

  Future<void> _createNewReport() async {
     final nameController = TextEditingController();
  final descriptionController = TextEditingController();
  bool isNameEmpty = true;

  final result = await showDialog<bool>(
    context: context,
    builder: (context) {
      return StatefulBuilder(
        builder: (context, setState) {
          nameController.addListener(() {
            final isEmpty = nameController.text.trim().isEmpty;
            if (isEmpty != isNameEmpty) {
              setState(() {
                isNameEmpty = isEmpty;
              });
            }
          });

          return AlertDialog(
            title: const Text('Новий звіт'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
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
                    ),
                    maxLines: 3,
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
                onPressed: isNameEmpty
                    ? null
                    : () => Navigator.of(context).pop(true),
                child: const Text('Створити'),
              ),
            ],
          );
        },
      );
    },
  );

    if (result == true) {
      try {
        final now = DateTime.now().toUtc().toIso8601String();
        final report = model.Report(
          name: nameController.text.trim(),
          description: descriptionController.text.trim().isEmpty 
              ? null 
              : descriptionController.text.trim(),
          created: now,
          updated: now,
        );
        
        final db = model.DatabaseHelper();
        await db.insertReport(report);
        
        if (mounted) {
          await _loadReports();
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Звіт успішно створено')),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Помилка створення звіту: $e')),
          );
        }
      }
    }
  }

  void _viewReport(model.Report report) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => ReportDetailsScreen(report: report),
      ),
    ).then((_) => _loadReports());
  }

  Future<void> _deleteReport(model.Report report) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Видалити звіт?'),
        content: Text('Ви дійсно хочете видалити звіт "${report.name}"?'),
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
        await model.DatabaseHelper().deleteReport(report.id!);
        if (mounted) {
          await _loadReports();
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Звіт видалено')),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Помилка видалення звіту: $e')),
          );
        }
      }
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _horizontalScrollController.dispose();
    super.dispose();
  }
}
