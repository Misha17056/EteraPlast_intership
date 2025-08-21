import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

// ---------------------------
// Моделі даних
// ---------------------------

class Category {
  final int? id;
  final String name;
  Category({this.id, required this.name});

  factory Category.fromMap(Map<String, dynamic> map) => Category(
    id: map['id'],
    name: map['name'],
  );
  Map<String, dynamic> toMap() => {'id': id, 'name': name};
}

class Subcategory {
  final int? id;
  final String name;
  final int categoryId;
  Subcategory({this.id, required this.name, required this.categoryId});

  factory Subcategory.fromMap(Map<String, dynamic> map) => Subcategory(
    id: map['id'],
    name: map['name'],
    categoryId: map['category_id'],
  );
  Map<String, dynamic> toMap() => {
    'id': id,
    'name': name,
    'category_id': categoryId,
  };
}

class Component {
  final int? id;
  final String name;
  final String article;
  final String? color;
  final String? material;
  final String? drawingPath;
  final int subcategoryId;
  final int quantity;
  Component({
    this.id,
    required this.name,
    required this.article,
    this.color,
    this.material,
    this.drawingPath,
    required this.subcategoryId,
    this.quantity = 0,
  });
  factory Component.fromMap(Map<String, dynamic> map) => Component(
    id: map['id'],
    name: map['name'],
    article: map['article'],
    color: map['color'],
    material: map['material'],
    drawingPath: map['drawing_path'],
    subcategoryId: map['subcategory_id'],
    quantity: map['quantity'] ?? 0,
  );
  Map<String, dynamic> toMap() => {
    'id': id,
    'name': name,
    'article': article,
    'color': color,
    'material': material,
    'drawing_path': drawingPath,
    'subcategory_id': subcategoryId,
    'quantity': quantity,
  };
}

class Report {
  final int? id;
  final String name;
  final String created;
  final String updated;
  final String? description;
  
  Report({
    this.id, 
    required this.name, 
    required this.created, 
    required this.updated,
    this.description,
  });
  
  factory Report.fromMap(Map<String, dynamic> map) => Report(
    id: map['id'],
    name: map['name'],
    created: map['created'],
    updated: map['updated'],
    description: map['description'],
  );
  
  Map<String, dynamic> toMap() => {
    'id': id,
    'name': name,
    'created': created,
    'updated': updated,
    'description': description,
  };
}

class ReportItem {
  final int? id;
  final int reportId;
  final int componentId;
  final double quantity;
  final String unit;
  final String? color;
  final String? material;
  ReportItem({
    this.id,
    required this.reportId,
    required this.componentId,
    required this.quantity,
    required this.unit,
    this.color,
    this.material,
  });
  factory ReportItem.fromMap(Map<String, dynamic> map) => ReportItem(
    id: map['id'],
    reportId: map['report_id'],
    componentId: map['component_id'],
    quantity: (map['quantity'] as num).toDouble(),
    unit: map['unit'],
    color: map['color'],
    material: map['material'],
  );
  Map<String, dynamic> toMap() => {
    'id': id,
    'report_id': reportId,
    'component_id': componentId,
    'quantity': quantity,
    'unit': unit,
    'color': color,
    'material': material,
  };
}

// ---------------------------
// DatabaseHelper: CRUD для кожної таблиці
// ---------------------------

class DatabaseHelper {
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  factory DatabaseHelper() => _instance;
  DatabaseHelper._internal();

  static Database? _db;
  static String? _customDbPath;
  static void setCustomDbPath(String? path) {
    _customDbPath = path;
    _db = null;
  }

  /// Закриває поточне підключення до БД і скидає кешований інстанс.
  Future<void> closeDatabase() async {
    if (_db != null) {
      await _db!.close();
      _db = null;
    }
  }

  Future<Database> get db async {
    if (_db != null) return _db!;
    _db = await _initDb();
    return _db!;
  }

  Future<Database> _initDb() async {
    final dbPath = _customDbPath ?? await getDatabasesPath();
    final path = _customDbPath ?? join(dbPath, 'furniture_inventory.db');
    return await openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE categories (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL
          );
        ''');
        await db.execute('''
          CREATE TABLE subcategories (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            category_id INTEGER NOT NULL,
            FOREIGN KEY (category_id) REFERENCES categories(id) ON DELETE CASCADE
          );
        ''');
        await db.execute('''
          CREATE TABLE components (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            article TEXT NOT NULL,
            color TEXT,
            material TEXT,
            drawing_path TEXT,
            subcategory_id INTEGER NOT NULL,
            quantity INTEGER DEFAULT 0,
            FOREIGN KEY (subcategory_id) REFERENCES subcategories(id) ON DELETE CASCADE
          );
        ''');
        await db.execute('''
          CREATE TABLE reports (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            created TEXT NOT NULL,
            updated TEXT NOT NULL,
            description TEXT
          );
        ''');
        await db.execute('''
          CREATE TABLE report_items (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            report_id INTEGER NOT NULL,
            component_id INTEGER NOT NULL,
            quantity REAL NOT NULL,
            unit TEXT NOT NULL,
            color TEXT,
            material TEXT,
            FOREIGN KEY(report_id) REFERENCES reports(id) ON DELETE CASCADE,
            FOREIGN KEY(component_id) REFERENCES components(id)
          );
        ''');
      },
    );
  }

  // ---------------------------
  // CRUD для categories
  // ---------------------------
  Future<int> insertCategory(Category category) async {
    final dbClient = await db;
    return await dbClient.insert('categories', category.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }
  Future<List<Category>> getCategories() async {
    final dbClient = await db;
    final maps = await dbClient.query('categories');
    return maps.map((m) => Category.fromMap(m)).toList();
  }
  Future<int> updateCategory(Category category) async {
    final dbClient = await db;
    return await dbClient.update('categories', category.toMap(), where: 'id = ?', whereArgs: [category.id]);
  }
  Future<int> deleteCategory(int id) async {
    final dbClient = await db;
    return await dbClient.delete('categories', where: 'id = ?', whereArgs: [id]);
  }

  // ---------------------------
  // CRUD для subcategories
  // ---------------------------
  Future<int> insertSubcategory(Subcategory subcategory) async {
    final dbClient = await db;
    return await dbClient.insert('subcategories', subcategory.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }
  Future<List<Subcategory>> getSubcategories({int? categoryId}) async {
    final dbClient = await db;
    final maps = await dbClient.query(
      'subcategories',
      where: categoryId != null ? 'category_id = ?' : null,
      whereArgs: categoryId != null ? [categoryId] : null,
    );
    return maps.map((m) => Subcategory.fromMap(m)).toList();
  }
  Future<int> updateSubcategory(Subcategory subcategory) async {
    final dbClient = await db;
    return await dbClient.update('subcategories', subcategory.toMap(), where: 'id = ?', whereArgs: [subcategory.id]);
  }
  Future<int> deleteSubcategory(int id) async {
    final dbClient = await db;
    return await dbClient.delete('subcategories', where: 'id = ?', whereArgs: [id]);
  }

  // ---------------------------
  // CRUD для components
  // ---------------------------
  Future<int> insertComponent(Component component) async {
    final dbClient = await db;
    return await dbClient.insert('components', component.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }
  Future<List<Component>> getComponents({int? subcategoryId}) async {
    final dbClient = await db;
    final maps = await dbClient.query(
      'components',
      where: subcategoryId != null ? 'subcategory_id = ?' : null,
      whereArgs: subcategoryId != null ? [subcategoryId] : null,
    );
    return maps.map((m) => Component.fromMap(m)).toList();
  }
  Future<int> updateComponent(Component component) async {
    final dbClient = await db;
    return await dbClient.update('components', component.toMap(), where: 'id = ?', whereArgs: [component.id]);
  }
  Future<int> deleteComponent(int id) async {
    final dbClient = await db;
    return await dbClient.delete('components', where: 'id = ?', whereArgs: [id]);
  }

  // ---------------------------
  // CRUD для reports
  // ---------------------------
  Future<int> insertReport(Report report) async {
    final dbClient = await db;
    return await dbClient.insert('reports', report.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }
  Future<List<Report>> getReports() async {
    final dbClient = await db;
    final maps = await dbClient.query('reports', orderBy: 'created DESC');
    return maps.map((m) => Report.fromMap(m)).toList();
  }
  Future<int> updateReport(Report report) async {
    final dbClient = await db;
    return await dbClient.update('reports', report.toMap(), where: 'id = ?', whereArgs: [report.id]);
  }
  Future<int> deleteReport(int id) async {
    final dbClient = await db;
    return await dbClient.delete('reports', where: 'id = ?', whereArgs: [id]);
  }

  // ---------------------------
  // CRUD для report_items
  // ---------------------------
  Future<int> insertReportItem(ReportItem item) async {
    final dbClient = await db;
    return await dbClient.insert('report_items', item.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }
  Future<List<ReportItem>> getReportItems(int reportId) async {
    final dbClient = await db;
    final maps = await dbClient.query('report_items', where: 'report_id = ?', whereArgs: [reportId]);
    return maps.map((m) => ReportItem.fromMap(m)).toList();
  }
  Future<int> updateReportItem(ReportItem item) async {
    final dbClient = await db;
    return await dbClient.update('report_items', item.toMap(), where: 'id = ?', whereArgs: [item.id]);
  }
  Future<int> deleteReportItem(int id) async {
    final dbClient = await db;
    return await dbClient.delete('report_items', where: 'id = ?', whereArgs: [id]);
  }
}
