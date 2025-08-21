import 'package:flutter/material.dart';
import 'db/database_helper.dart' as model;
import 'package:flutter/foundation.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'startup_screen.dart';
import 'screens/main_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (!kIsWeb && (defaultTargetPlatform == TargetPlatform.windows || defaultTargetPlatform == TargetPlatform.linux || defaultTargetPlatform == TargetPlatform.macOS)) {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  }

  runApp(const DbSelectorApp());
}

class DbSelectorApp extends StatefulWidget {
  const DbSelectorApp({super.key});
  @override
  State<DbSelectorApp> createState() => _DbSelectorAppState();
}

class _DbSelectorAppState extends State<DbSelectorApp> {
  String? _dbPath;

  void _onDbSelected(String path) {
    setState(() => _dbPath = path);
    model.DatabaseHelper.setCustomDbPath(path);
  }

  @override
  Widget build(BuildContext context) {
    if (_dbPath == null) {
      return MaterialApp(
        title: 'Облік меблевих компонентів',
        theme: ThemeData(
          useMaterial3: true,
          colorScheme: const ColorScheme(
            brightness: Brightness.light,
            primary: Color(0xFFFFC700),
            onPrimary: Color(0xFF000000),
            secondary: Color(0xFF1A1A1A),
            onSecondary: Colors.white,
            background: Color(0xFFFAFAFA),
            onBackground: Color(0xFF1A1A1A),
            surface: Colors.white,
            onSurface: Color(0xFF1A1A1A),
            error: Color(0xFFE53935),
            onError: Colors.white,
          ),
        ),
        home: StartupScreen(onDbSelected: _onDbSelected),
      );
    } else {
      return FurnitureApp(
        onCloseDb: () async {
          // Close DB and return to startup menu
          await model.DatabaseHelper().closeDatabase();
          model.DatabaseHelper.setCustomDbPath(null);
          setState(() => _dbPath = null);
        },
      );
    }
  }
}

/// Головний клас застосунку з налаштуванням теми та домашньої сторінки
class FurnitureApp extends StatelessWidget {
  final Future<void> Function() onCloseDb;
  const FurnitureApp({super.key, required this.onCloseDb});

  @override
  Widget build(BuildContext context) {
    // MaterialApp з кастомною темою та головним екраном
    return MaterialApp(
      title: 'Облік меблевих компонентів',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: const ColorScheme(
          brightness: Brightness.light,
          primary: Color(0xFFFFC700),      // Жовтий (кнопки, підкреслення)
          onPrimary: Color(0xFF000000),    // Чорний текст на жовтому
          secondary: Color(0xFF1A1A1A),    // Темно-сірий текст
          onSecondary: Colors.white,
          background: Color(0xFFFAFAFA),   // Світлий фон
          onBackground: Color(0xFF1A1A1A), // Темний текст на фоні
          surface: Colors.white,
          onSurface: Color(0xFF1A1A1A),
          error: Color(0xFFE53935),
          onError: Colors.white,
        ),
        scaffoldBackgroundColor: const Color(0xFFFAFAFA),
        cardTheme: CardThemeData(
          color: Colors.white,
          elevation: 2,
          shadowColor: const Color(0xFFE0E0E0),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
          margin: const EdgeInsets.symmetric(vertical: 10, horizontal: 0),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: Color(0xFFE0E0E0), width: 1.2),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: Color(0xFFE0E0E0)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: Color(0xFFFFC700), width: 2),
          ),
          labelStyle: const TextStyle(color: Color(0xFF1A1A1A), fontWeight: FontWeight.w600),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ButtonStyle(
            backgroundColor: MaterialStateProperty.resolveWith<Color>((states) {
              if (states.contains(MaterialState.hovered) || states.contains(MaterialState.pressed)) {
                return const Color(0xFFE6B800); // Темніший жовтий при hover
              }
              return const Color(0xFFFFC700);
            }),
            foregroundColor: MaterialStateProperty.all<Color>(const Color(0xFF000000)),
            shape: MaterialStateProperty.all<RoundedRectangleBorder>(
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
            ),
            textStyle: MaterialStateProperty.all<TextStyle>(
              const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, letterSpacing: 0.2),
            ),
            elevation: MaterialStateProperty.all<double>(1),
            minimumSize: MaterialStateProperty.all<Size>(const Size(120, 48)),
            padding: MaterialStateProperty.all<EdgeInsets>(
              const EdgeInsets.symmetric(horizontal: 32, vertical: 14),
            ),
          ),
        ),
        textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(
            foregroundColor: const Color(0xFF1A1A1A),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
            textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
            minimumSize: const Size(100, 44),
          ),
        ),
        iconButtonTheme: IconButtonThemeData(
          style: IconButton.styleFrom(
            foregroundColor: const Color(0xFF1A1A1A),
            backgroundColor: const Color(0xFFFFC700),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            elevation: 1,
            shadowColor: const Color(0xFFE0E0E0),
            minimumSize: const Size(44, 44),
          ),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.white,
          foregroundColor: Color(0xFF1A1A1A),
          elevation: 1,
          centerTitle: true,
          shadowColor: Color(0xFFE0E0E0),
        ),
        drawerTheme: DrawerThemeData(
          backgroundColor: Colors.white,
          elevation: 8,
          shadowColor: const Color(0xFFE0E0E0),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.only(topRight: Radius.circular(24), bottomRight: Radius.circular(24)),
          ),
        ),
        dataTableTheme: DataTableThemeData(
          headingRowColor: MaterialStateProperty.all(Color(0xFFFFC700)),
          headingTextStyle: const TextStyle(color: Color(0xFF1A1A1A), fontWeight: FontWeight.bold, fontSize: 16),
          dataRowColor: MaterialStateProperty.all(Colors.white),
          dataTextStyle: const TextStyle(color: Color(0xFF1A1A1A), fontSize: 15),
          dividerThickness: 1.1,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(4),
            boxShadow: [
              BoxShadow(
                color: Color(0xFFE0E0E0),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
        ),
      ),
      home: MainScreen(onCloseDb: onCloseDb),
      debugShowCheckedModeBanner: false,
    );
  }
}
