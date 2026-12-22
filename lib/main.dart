import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as p;
import 'package:intl/intl.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:pdf/pdf.dart';
import 'package:excel/excel.dart' as xls;

Color green = const Color(0xFF58AD4B);
final ValueNotifier<Color> appThemeColor = ValueNotifier<Color>(green);
final money =
    NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final db = await CajoDatabase.open();
  final profile = await db.storeProfile();
  final savedColor = int.tryParse((profile['theme_color'] as String? ?? '58AD4B'), radix: 16);
  if (savedColor != null) appThemeColor.value = Color(0xFF000000 | savedColor);
  green = appThemeColor.value;
  runApp(CajoApp(db: db));
}

class CajoApp extends StatefulWidget {
  const CajoApp({super.key, required this.db});
  final CajoDatabase db;

  @override
  State<CajoApp> createState() => _CajoAppState();
}

class _CajoAppState extends State<CajoApp> {
  @override
  Widget build(BuildContext context) => ValueListenableBuilder<Color>(
        valueListenable: appThemeColor,
        builder: (context, selectedColor, child) {
          green = selectedColor;
          return MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'POS Kasir',
        theme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(
            seedColor: green,
            brightness: Brightness.light,
          ),
          scaffoldBackgroundColor: const Color(0xFFF7F8F7),
          appBarTheme: const AppBarTheme(
            backgroundColor: Color(0xFFF7F8F7),
            foregroundColor: Color(0xFF17211B),
            elevation: 0,
            scrolledUnderElevation: 0,
            surfaceTintColor: Colors.transparent,
            titleTextStyle: TextStyle(
              color: Color(0xFF17211B),
              fontSize: 19,
              fontWeight: FontWeight.w700,
            ),
          ),
          cardTheme: CardThemeData(
            color: Colors.white,
            elevation: 0,
            margin: const EdgeInsets.symmetric(vertical: 5),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: const BorderSide(color: Color(0xFFE9EEEA)),
            ),
          ),
          inputDecorationTheme: InputDecorationTheme(
            filled: true,
            fillColor: const Color(0xFFF5F7F5),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 14,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFFE1E7E2)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFFE1E7E2)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: green, width: 1.5),
            ),
          ),
          filledButtonTheme: FilledButtonThemeData(
            style: FilledButton.styleFrom(
              backgroundColor: green,
              foregroundColor: Colors.white,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
          outlinedButtonTheme: OutlinedButtonThemeData(
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFF26352B),
              side: const BorderSide(color: Color(0xFFDCE5DD)),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
          navigationBarTheme: NavigationBarThemeData(
            backgroundColor: Colors.white,
            indicatorColor: green.withValues(alpha: 0.12),
            elevation: 0,
            labelTextStyle: WidgetStateProperty.resolveWith((states) =>
              TextStyle(
                fontSize: 11,
                fontWeight: states.contains(WidgetState.selected)
                    ? FontWeight.w700
                    : FontWeight.w500,
              )),
          ),
          chipTheme: ChipThemeData(
            backgroundColor: Colors.white,
            selectedColor: const Color(0xFFE5F2E4),
            checkmarkColor: green,
            side: const BorderSide(color: Color(0xFFE3EAE4)),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
            labelStyle: const TextStyle(
              color: Color(0xFF26352B),
              fontWeight: FontWeight.w500,
            ),
          ),
          listTileTheme: const ListTileThemeData(
            iconColor: Color(0xFF68766B),
            contentPadding: EdgeInsets.symmetric(horizontal: 16),
            minVerticalPadding: 10,
          ),
          dialogTheme: DialogThemeData(
            backgroundColor: Colors.white,
            surfaceTintColor: Colors.transparent,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
          ),
          snackBarTheme: SnackBarThemeData(
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          dividerTheme: const DividerThemeData(
            color: Color(0xFFEDF0ED),
            thickness: 1,
          ),
        ),
        home: PosHome(db: widget.db),
          );
        },
      );
}

class CajoDatabase {
  CajoDatabase(this.db);
  final Database db;

  static Future<CajoDatabase> open() async {
    final path = p.join(await getDatabasesPath(), 'cajo_pos.db');

    final db = await openDatabase(
      path,
      version: 9,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE products(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            category TEXT NOT NULL,
            unit TEXT NOT NULL,
            price INTEGER NOT NULL,
            stock INTEGER NOT NULL,
            is_active INTEGER NOT NULL DEFAULT 1
          )
        ''');

        await db.execute('''
          CREATE TABLE sales(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            created_at TEXT NOT NULL,
            total INTEGER NOT NULL,
            paid INTEGER NOT NULL,
            change_amount INTEGER NOT NULL,
            payment_method TEXT NOT NULL DEFAULT 'CASH',
            status TEXT NOT NULL DEFAULT 'ACTIVE',
            cancelled_at TEXT,
            cancel_reason TEXT
          )
        ''');

        await db.execute('''
          CREATE TABLE sale_items(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            sale_id INTEGER NOT NULL,
            product_id INTEGER NOT NULL,
            name TEXT NOT NULL,
            qty INTEGER NOT NULL,
            price INTEGER NOT NULL,
            subtotal INTEGER NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE stock_movements(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            product_id INTEGER NOT NULL,
            product_name TEXT NOT NULL,
            movement_type TEXT NOT NULL,
            qty INTEGER NOT NULL,
            note TEXT,
            created_at TEXT NOT NULL,
            sale_id INTEGER
          )
        ''');

        await db.execute('''
          CREATE TABLE cash_movements(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            movement_type TEXT NOT NULL,
            amount INTEGER NOT NULL,
            category TEXT NOT NULL,
            note TEXT,
            created_at TEXT NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE cash_sessions(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            session_date TEXT NOT NULL UNIQUE,
            opening_cash INTEGER NOT NULL,
            opened_at TEXT NOT NULL,
            closing_cash INTEGER,
            expected_cash INTEGER,
            variance INTEGER,
            cash_sales INTEGER NOT NULL DEFAULT 0,
            qris_sales INTEGER NOT NULL DEFAULT 0,
            cash_in INTEGER NOT NULL DEFAULT 0,
            cash_out INTEGER NOT NULL DEFAULT 0,
            closed_at TEXT,
            note TEXT
          )
        ''');
        await db.execute('''
          CREATE TABLE cash_session_history(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            session_id INTEGER NOT NULL,
            action TEXT NOT NULL,
            details TEXT NOT NULL,
            created_at TEXT NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE store_profile(
            id INTEGER PRIMARY KEY CHECK(id = 1),
            name TEXT NOT NULL DEFAULT 'Nama Usaha',
            address TEXT NOT NULL DEFAULT '',
            phone TEXT NOT NULL DEFAULT '',
            business_type TEXT NOT NULL DEFAULT 'Umum',
            theme_color TEXT NOT NULL DEFAULT '58AD4B',
            updated_at TEXT
          )
        ''');
        await db.insert('store_profile', {
          'id': 1,
          'name': 'Nama Usaha',
          'business_type': 'Umum',
        });
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 3) {
          await db.execute('''
            ALTER TABLE products
            ADD COLUMN is_active INTEGER NOT NULL DEFAULT 1
          ''');
        }
        if (oldVersion < 4) {
          await db.execute('''
            CREATE TABLE cash_movements(
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              movement_type TEXT NOT NULL,
              amount INTEGER NOT NULL,
              category TEXT NOT NULL,
              note TEXT,
              created_at TEXT NOT NULL
            )
          ''');
        }
        if (oldVersion < 5) {
          await db.execute("ALTER TABLE sales ADD COLUMN status TEXT NOT NULL DEFAULT 'ACTIVE'");
          await db.execute('ALTER TABLE sales ADD COLUMN cancelled_at TEXT');
          await db.execute('ALTER TABLE sales ADD COLUMN cancel_reason TEXT');
          await db.execute('''
            CREATE TABLE cash_sessions(
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              session_date TEXT NOT NULL UNIQUE,
              opening_cash INTEGER NOT NULL,
              opened_at TEXT NOT NULL,
              closing_cash INTEGER,
              expected_cash INTEGER,
              variance INTEGER,
              cash_sales INTEGER NOT NULL DEFAULT 0,
              qris_sales INTEGER NOT NULL DEFAULT 0,
              cash_in INTEGER NOT NULL DEFAULT 0,
              cash_out INTEGER NOT NULL DEFAULT 0,
              closed_at TEXT,
              note TEXT
            )
          ''');
        }
        if (oldVersion < 6) {
          await db.execute('''
            CREATE TABLE cash_session_history(
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              session_id INTEGER NOT NULL,
              action TEXT NOT NULL,
              details TEXT NOT NULL,
              created_at TEXT NOT NULL
            )
          ''');
        }
        if (oldVersion < 7) {
          await db.execute('''
            CREATE TABLE store_profile(
              id INTEGER PRIMARY KEY CHECK(id = 1),
              name TEXT NOT NULL DEFAULT 'Nama Usaha',
              address TEXT NOT NULL DEFAULT '',
              phone TEXT NOT NULL DEFAULT '',
              updated_at TEXT
            )
          ''');
          await db.insert('store_profile', {'id': 1, 'name': 'Nama Usaha'});
        }
        if (oldVersion < 8) {
          await db.execute("ALTER TABLE store_profile ADD COLUMN business_type TEXT NOT NULL DEFAULT 'Umum'");
        }
        if (oldVersion < 9) {
          await db.execute("ALTER TABLE store_profile ADD COLUMN theme_color TEXT NOT NULL DEFAULT '58AD4B'");
        }
      },
    );

    return CajoDatabase(db);
  }

  Future<List<Map<String, Object?>>> products() {
  return db.query(
    'products',
    where: 'is_active = ?',
    whereArgs: [1],
    orderBy: 'category, name',
  );
  }

  // TAMBAH MENU BARU
  Future<void> addProduct({
    required String name,
    required String category,
    required String unit,
    required int price,
    required int stock,
  }) async {
    if (name.trim().isEmpty ||
        category.trim().isEmpty ||
        unit.trim().isEmpty ||
        price <= 0 ||
        stock < 0) {
      throw Exception('Data produk tidak valid');
    }

    await db.transaction((txn) async {
      final id = await txn.insert('products', {
        'name': name.trim(),
        'category': category.trim(),
        'unit': unit.trim(),
        'price': price,
        'stock': stock,
      });

      if (stock > 0) {
        await txn.insert('stock_movements', {
          'product_id': id,
          'product_name': name.trim(),
          'movement_type': 'IN',
          'qty': stock,
          'note': 'Stok awal',
          'created_at': DateTime.now().toIso8601String(),
        });
      }
    });
  }

  // EDIT MENU DAN HARGA
  Future<void> updateProduct({
    required int id,
    required String name,
    required String category,
    required String unit,
    required int price,
  }) async {
    if (name.trim().isEmpty ||
        category.trim().isEmpty ||
        unit.trim().isEmpty ||
        price <= 0) {
      throw Exception('Data produk tidak valid');
    }

    await db.update(
      'products',
      {
        'name': name.trim(),
        'category': category.trim(),
        'unit': unit.trim(),
        'price': price,
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

 // NONAKTIFKAN MENU
Future<void> deleteProduct(int id) async {
  await db.update(
    'products',
    {'is_active': 0},
    where: 'id = ?',
    whereArgs: [id],
  );
}

  Future<List<Map<String, Object?>>> sales() {
    return db.query('sales', orderBy: 'id DESC', limit: 100);
  }

  String dateKey([DateTime? date]) {
    final d = date ?? DateTime.now();
    return '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  }

  Future<Map<String, Object?>?> todayCashSession() async {
    final rows = await db.query('cash_sessions', where: 'session_date = ?', whereArgs: [dateKey()], limit: 1);
    return rows.isEmpty ? null : rows.first;
  }

  Future<List<Map<String, Object?>>> cashSessionHistory() =>
      db.query('cash_session_history', orderBy: 'id DESC', limit: 100);

  Future<void> reopenCashSession() async {
    await db.transaction((txn) async {
      final rows = await txn.query('cash_sessions',
          where: 'session_date = ?', whereArgs: [dateKey()], limit: 1);
      if (rows.isEmpty) throw Exception('Sesi kas hari ini tidak ditemukan');
      final session = rows.first;
      if (session['closed_at'] == null) throw Exception('Kas masih berjalan');
      final now = DateTime.now().toIso8601String();
      final details = 'Kas dibuka kembali. Penutupan sebelumnya: uang dihitung ${session['closing_cash'] ?? 0}, perkiraan ${session['expected_cash'] ?? 0}, selisih ${session['variance'] ?? 0}. Catatan: ${session['note'] ?? '-'}';
      await txn.insert('cash_session_history', {
        'session_id': session['id'], 'action': 'REOPEN',
        'details': details, 'created_at': now,
      });
      await txn.update('cash_sessions', {
        'closed_at': null, 'closing_cash': null, 'expected_cash': null,
        'variance': null, 'note': null,
      }, where: 'id = ?', whereArgs: [session['id']]);
    });
  }

  Future<void> openCashSession(int openingCash) async {
    if (openingCash < 0) throw Exception('Modal awal tidak valid');
    final now = DateTime.now();
    await db.transaction((txn) async {
      final existing = await txn.query('cash_sessions',
          where: 'session_date = ?', whereArgs: [dateKey(now)], limit: 1);
      if (existing.isNotEmpty) throw Exception('Sesi kas hari ini sudah pernah dibuka');
      final sessionId = await txn.insert('cash_sessions', {
        'session_date': dateKey(now),
        'opening_cash': openingCash,
        'opened_at': now.toIso8601String(),
      });
      await txn.insert('cash_session_history', {
        'session_id': sessionId, 'action': 'OPEN',
        'details': 'Kas dibuka dengan modal awal ${money.format(openingCash)}.',
        'created_at': now.toIso8601String(),
      });
    });
  }

  Future<Map<String, int>> todayCashSummary() async {
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day).toIso8601String();
    final end = DateTime(now.year, now.month, now.day + 1).toIso8601String();
    final salesRows = await db.rawQuery('''
      SELECT
        COALESCE(SUM(CASE WHEN payment_method = 'CASH' THEN total ELSE 0 END), 0) AS cash,
        COALESCE(SUM(CASE WHEN payment_method = 'QRIS' THEN total ELSE 0 END), 0) AS qris
      FROM sales WHERE created_at >= ? AND created_at < ?
    ''', [start, end]);
    final movementRows = await db.rawQuery('''
      SELECT
        COALESCE(SUM(CASE WHEN movement_type = 'IN' THEN amount ELSE 0 END), 0) AS cash_in,
        COALESCE(SUM(CASE WHEN movement_type = 'OUT' THEN amount ELSE 0 END), 0) AS cash_out
      FROM cash_movements WHERE created_at >= ? AND created_at < ?
    ''', [start, end]);
    return {
      'cash': (salesRows.first['cash'] as int?) ?? 0,
      'qris': (salesRows.first['qris'] as int?) ?? 0,
      'cash_in': (movementRows.first['cash_in'] as int?) ?? 0,
      'cash_out': (movementRows.first['cash_out'] as int?) ?? 0,
    };
  }

  Future<void> closeCashSession(int actualCash, String note) async {
    if (actualCash < 0) throw Exception('Uang fisik tidak valid');
    await db.transaction((txn) async {
      final rows = await txn.query('cash_sessions',
          where: 'session_date = ?', whereArgs: [dateKey()], limit: 1);
      if (rows.isEmpty) throw Exception('Kas hari ini belum dibuka');
      final session = rows.first;
      if (session['closed_at'] != null) throw Exception('Kas hari ini sudah ditutup');
      final now = DateTime.now();
      final start = DateTime(now.year, now.month, now.day).toIso8601String();
      final end = DateTime(now.year, now.month, now.day + 1).toIso8601String();
      final sr = await txn.rawQuery('''
        SELECT COALESCE(SUM(CASE WHEN payment_method='CASH' THEN total ELSE 0 END),0) AS cash,
               COALESCE(SUM(CASE WHEN payment_method='QRIS' THEN total ELSE 0 END),0) AS qris
        FROM sales WHERE created_at >= ? AND created_at < ?
      ''', [start, end]);
      final mr = await txn.rawQuery('''
        SELECT COALESCE(SUM(CASE WHEN movement_type='IN' THEN amount ELSE 0 END),0) AS cash_in,
               COALESCE(SUM(CASE WHEN movement_type='OUT' THEN amount ELSE 0 END),0) AS cash_out
        FROM cash_movements WHERE created_at >= ? AND created_at < ?
      ''', [start, end]);
      final cash = (sr.first['cash'] as int?) ?? 0;
      final qris = (sr.first['qris'] as int?) ?? 0;
      final cashIn = (mr.first['cash_in'] as int?) ?? 0;
      final cashOut = (mr.first['cash_out'] as int?) ?? 0;
      final expected = (session['opening_cash'] as int) + cash + cashIn - cashOut;
      await txn.update('cash_sessions', {
        'closing_cash': actualCash, 'expected_cash': expected,
        'variance': actualCash - expected, 'cash_sales': cash,
        'qris_sales': qris, 'cash_in': cashIn, 'cash_out': cashOut,
        'closed_at': now.toIso8601String(), 'note': note.trim(),
      }, where: 'id = ?', whereArgs: [session['id']]);
      await txn.insert('cash_session_history', {
        'session_id': session['id'], 'action': 'CLOSE',
        'details': 'Kas ditutup. Uang dihitung ${money.format(actualCash)}, perkiraan ${money.format(expected)}, selisih ${money.format(actualCash - expected)}. Penjualan Cash ${money.format(cash)}, QRIS ${money.format(qris)}, Cash In ${money.format(cashIn)}, Cash Out ${money.format(cashOut)}. Catatan: ${note.trim().isEmpty ? '-' : note.trim()}.',
        'created_at': now.toIso8601String(),
      });
    });
  }

  Future<void> cancelSale(int saleId, String reason, {required bool refundCash}) async {
    if (reason.trim().isEmpty) throw Exception('Alasan pembatalan wajib diisi');
    await db.transaction((txn) async {
      final saleRows = await txn.query('sales', where: 'id = ?', whereArgs: [saleId]);
      if (saleRows.isEmpty) throw Exception('Transaksi tidak ditemukan');
      final sale = saleRows.first;
      if (sale['status'] == 'CANCELLED') throw Exception('Transaksi sudah dibatalkan');
      if (refundCash && sale['payment_method'] == 'CASH') {
        final sessions = await txn.query('cash_sessions',
            where: 'session_date = ?', whereArgs: [dateKey()], limit: 1);
        if (sessions.isEmpty || sessions.first['closed_at'] != null) {
          throw Exception('Refund tunai harus dicatat saat sesi kas hari ini masih terbuka');
        }
        final now = DateTime.now();
        final start = DateTime(now.year, now.month, now.day).toIso8601String();
        final end = DateTime(now.year, now.month, now.day + 1).toIso8601String();
        final sr = await txn.rawQuery(
          "SELECT COALESCE(SUM(total),0) AS total FROM sales WHERE payment_method='CASH' AND created_at >= ? AND created_at < ?",
          [start, end]);
        final mr = await txn.rawQuery('''
          SELECT COALESCE(SUM(CASE WHEN movement_type='IN' THEN amount ELSE -amount END),0) AS balance
          FROM cash_movements WHERE created_at >= ? AND created_at < ?
        ''', [start, end]);
        final drawer = (sessions.first['opening_cash'] as int) +
            ((sr.first['total'] as int?) ?? 0) + ((mr.first['balance'] as int?) ?? 0);
        if ((sale['total'] as int) > drawer) {
          throw Exception('Uang di laci tidak cukup untuk mengembalikan pembayaran tunai');
        }
      }
      final items = await txn.query('sale_items', where: 'sale_id = ?', whereArgs: [saleId]);
      if (items.isEmpty) throw Exception('Detail transaksi tidak ditemukan');
      final now = DateTime.now().toIso8601String();
      for (final item in items) {
        final productId = item['product_id'] as int;
        final qty = item['qty'] as int;
        final productRows = await txn.query('products', where: 'id = ?', whereArgs: [productId]);
        if (productRows.isNotEmpty) {
          await txn.rawUpdate('UPDATE products SET stock = stock + ? WHERE id = ?', [qty, productId]);
        }
        await txn.insert('stock_movements', {
          'product_id': productId,
          'product_name': item['name'],
          'movement_type': 'IN',
          'qty': qty,
          'note': 'Pembatalan transaksi #$saleId',
          'created_at': now,
          'sale_id': saleId,
        });
      }
      await txn.update('sales', {
        'status': 'CANCELLED',
        'cancelled_at': now,
        'cancel_reason': reason.trim(),
      }, where: 'id = ?', whereArgs: [saleId]);
      if (refundCash && sale['payment_method'] == 'CASH') {
        await txn.insert('cash_movements', {
          'movement_type': 'OUT',
          'amount': sale['total'],
          'category': 'Refund Pembatalan',
          'note': 'Refund transaksi #$saleId',
          'created_at': now,
        });
      }
    });
  }

  Future<Map<String, Object?>> storeProfile() async {
    final rows = await db.query('store_profile', where: 'id = ?', whereArgs: [1], limit: 1);
    return rows.isEmpty
        ? {'id': 1, 'name': 'Nama Usaha', 'address': '', 'phone': ''}
        : rows.first;
  }

  Future<void> saveThemeColor(Color color) async {
    final hex = color.value.toRadixString(16).substring(2).toUpperCase();
    await db.update('store_profile', {'theme_color': hex}, where: 'id = ?', whereArgs: [1]);
  }

  Future<void> saveStoreProfile({
    required String name,
    required String address,
    required String phone,
    required String businessType,
  }) async {
    if (name.trim().isEmpty) throw Exception('Nama usaha wajib diisi');
    await db.insert(
      'store_profile',
      {
        'id': 1,
        'name': name.trim(),
        'address': address.trim(),
        'phone': phone.trim(),
        'business_type': businessType.trim().isEmpty ? 'Umum' : businessType.trim(),
        'updated_at': DateTime.now().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<Map<String, Object?>> exportBackup() async {
    const names = ['products', 'sales', 'sale_items', 'stock_movements', 'cash_movements', 'cash_sessions', 'cash_session_history', 'store_profile'];
    final tables = await db.transaction((txn) async {
      final snapshot = <String, dynamic>{};
      for (final name in names) {
        snapshot[name] = await txn.query(name, orderBy: 'id ASC');
      }
      return snapshot;
    });
    return {
      'app': 'CAJO POS',
      'backup_version': 1,
      'exported_at': DateTime.now().toIso8601String(),
      'tables': tables,
    };
  }

  Future<void> restoreBackup(Map<String, dynamic> backup) async {
    if (backup['app'] != 'CAJO POS' || backup['backup_version'] != 1 ||
        backup['tables'] is! Map<String, dynamic>) {
      throw Exception('File bukan backup aplikasi POS yang didukung');
    }
    final tables = backup['tables'] as Map<String, dynamic>;
    const requiredNames = ['products', 'sales', 'sale_items', 'stock_movements', 'cash_movements', 'cash_sessions'];
    for (final name in requiredNames) {
      final rows = tables[name];
      if (rows is! List || rows.any((row) => row is! Map)) {
        throw Exception('Data tabel $name tidak lengkap atau rusak');
      }
    }
    final historyRows = tables['cash_session_history'] ?? <dynamic>[];
    final profileRows = tables['store_profile'] ?? <dynamic>[];
    if (profileRows is! List || profileRows.any((row) => row is! Map)) {
      throw Exception('Profil usaha tidak valid');
    }
    if (historyRows is! List || historyRows.any((row) => row is! Map)) {
      throw Exception('Data riwayat sesi kas tidak valid');
    }
    await db.transaction((txn) async {
      await txn.delete('sale_items');
      await txn.delete('stock_movements');
      await txn.delete('cash_movements');
      await txn.delete('cash_session_history');
      await txn.delete('store_profile');
      await txn.delete('cash_sessions');
      await txn.delete('sales');
      await txn.delete('products');
      for (final name in requiredNames) {
        for (final row in tables[name] as List) {
          await txn.insert(name, Map<String, Object?>.from(row as Map),
              conflictAlgorithm: ConflictAlgorithm.replace);
        }
      }
      for (final row in historyRows) {
        await txn.insert('cash_session_history', Map<String, Object?>.from(row as Map),
            conflictAlgorithm: ConflictAlgorithm.replace);
      }
      for (final row in profileRows) {
        await txn.insert('store_profile', Map<String, Object?>.from(row as Map),
            conflictAlgorithm: ConflictAlgorithm.replace);
      }
      if (profileRows.isEmpty) {
        await txn.insert('store_profile', {'id': 1, 'name': 'Nama Usaha'}, conflictAlgorithm: ConflictAlgorithm.replace);
      }
    });
  }

  Future<List<Map<String, Object?>>> stockMovements() {
    return db.query(
      'stock_movements',
      orderBy: 'id DESC',
      limit: 100,
    );
  }

  Future<List<Map<String, Object?>>> cashMovements() {
    return db.query('cash_movements', orderBy: 'id DESC', limit: 200);
  }

  Future<int> cashSalesTotal() async {
    final rows = await db.rawQuery(
      "SELECT COALESCE(SUM(total), 0) AS total FROM sales WHERE payment_method = 'CASH'",
    );
    return (rows.first['total'] as int?) ?? 0;
  }

  Future<void> addCashMovement({
    required String type,
    required int amount,
    required String category,
    required String note,
  }) async {
    if ((type != 'IN' && type != 'OUT') || amount <= 0 || category.trim().isEmpty) {
      throw Exception('Data kas tidak valid');
    }

    await db.transaction((txn) async {
      final sessions = await txn.query('cash_sessions',
          where: 'session_date = ?', whereArgs: [dateKey()], limit: 1);
      if (sessions.isEmpty) throw Exception('Buka kas harian terlebih dahulu');
      if (sessions.first['closed_at'] != null) throw Exception('Kas hari ini sudah ditutup');
      if (type == 'OUT') {
        final now = DateTime.now();
        final start = DateTime(now.year, now.month, now.day).toIso8601String();
        final end = DateTime(now.year, now.month, now.day + 1).toIso8601String();
        final sr = await txn.rawQuery(
          "SELECT COALESCE(SUM(total), 0) AS total FROM sales WHERE payment_method = 'CASH' AND created_at >= ? AND created_at < ?",
          [start, end]);
        final mr = await txn.rawQuery('''
          SELECT COALESCE(SUM(CASE WHEN movement_type='IN' THEN amount ELSE -amount END),0) AS balance
          FROM cash_movements WHERE created_at >= ? AND created_at < ?
        ''', [start, end]);
        final balance = (sessions.first['opening_cash'] as int) +
            ((sr.first['total'] as int?) ?? 0) + ((mr.first['balance'] as int?) ?? 0);
        if (amount > balance) throw Exception('Saldo kas tidak mencukupi');
      }
      await txn.insert('cash_movements', {
        'movement_type': type,
        'amount': amount,
        'category': category.trim(),
        'note': note.trim(),
        'created_at': DateTime.now().toIso8601String(),
      });
    });
  }

  // MENAMBAHKAN STOK
  Future<void> addStock(
    int productId,
    int qty,
    String note,
  ) async {
    if (qty <= 0) {
      throw Exception('Jumlah stok harus lebih dari 0');
    }

    await db.transaction((txn) async {
      final rows = await txn.query(
        'products',
        where: 'id = ?',
        whereArgs: [productId],
      );

      if (rows.isEmpty) {
        throw Exception('Produk tidak ditemukan');
      }

      final productName = rows.first['name'] as String;

      await txn.rawUpdate(
        'UPDATE products SET stock = stock + ? WHERE id = ?',
        [qty, productId],
      );

      await txn.insert('stock_movements', {
        'product_id': productId,
        'product_name': productName,
        'movement_type': 'IN',
        'qty': qty,
        'note': note,
        'created_at': DateTime.now().toIso8601String(),
      });
    });
  }

  Future<void> reduceStock(
    int productId,
    int qty,
    String note,
  ) async {
    if (qty <= 0) {
      throw Exception('Jumlah pengurangan harus lebih dari 0');
    }

    await db.transaction((txn) async {
      final rows = await txn.query(
        'products',
        where: 'id = ?',
        whereArgs: [productId],
      );

      if (rows.isEmpty) {
        throw Exception('Produk tidak ditemukan');
      }

      final productName = rows.first['name'] as String;
      final currentStock = rows.first['stock'] as int;

      if (qty > currentStock) {
        throw Exception('Stok tidak mencukupi');
      }

      await txn.rawUpdate(
        'UPDATE products SET stock = stock - ? WHERE id = ?',
        [qty, productId],
      );

      await txn.insert('stock_movements', {
        'product_id': productId,
        'product_name': productName,
        'movement_type': 'OUT',
        'qty': qty,
        'note': note,
        'created_at': DateTime.now().toIso8601String(),
      });
    });
  }

  // CHECKOUT
  Future<void> checkout(
    List<CartLine> cart,
    int paid, {
    String paymentMethod = 'CASH',
  }) async {
    final total = cart.fold<int>(
      0,
      (sum, item) => sum + item.subtotal,
    );

    if (cart.isEmpty) {
      throw Exception('Keranjang masih kosong');
    }

    if (paid < total) {
      throw Exception('Pembayaran kurang');
    }

    await db.transaction((txn) async {
      final sessions = await txn.query('cash_sessions',
          where: 'session_date = ?', whereArgs: [dateKey()], limit: 1);
      if (sessions.isEmpty) throw Exception('Buka kas harian sebelum mulai transaksi');
      if (sessions.first['closed_at'] != null) {
        throw Exception('Kas hari ini sudah ditutup. Transaksi tidak dapat dilakukan');
      }
      for (final item in cart) {
        final rows = await txn.query(
          'products',
          where: 'id = ?',
          whereArgs: [item.id],
        );

        if (rows.isEmpty || (rows.first['stock'] as int) < item.qty) {
          throw Exception('Stok ${item.name} tidak mencukupi');
        }
      }

      final saleId = await txn.insert('sales', {
        'created_at': DateTime.now().toIso8601String(),
        'total': total,
        'paid': paid,
        'change_amount': paid - total,
        'payment_method': paymentMethod,
      });

      for (final item in cart) {
        await txn.insert('sale_items', {
          'sale_id': saleId,
          'product_id': item.id,
          'name': item.name,
          'qty': item.qty,
          'price': item.price,
          'subtotal': item.subtotal,
        });

        await txn.rawUpdate(
          'UPDATE products SET stock = stock - ? WHERE id = ?',
          [item.qty, item.id],
        );

        await txn.insert('stock_movements', {
          'product_id': item.id,
          'product_name': item.name,
          'movement_type': 'OUT',
          'qty': item.qty,
          'note': 'Penjualan',
          'created_at': DateTime.now().toIso8601String(),
          'sale_id': saleId,
        });
      }
    });
  }

  // DATA LAPORAN PENJUALAN BERDASARKAN PERIODE
  Future<List<Map<String, Object?>>> saleDetails(int saleId) => db.query('sale_items', where: 'sale_id = ?', whereArgs: [saleId], orderBy: 'id ASC');

  Future<List<Map<String, Object?>>> reportAllSales(DateTime start, DateTime end) => db.query('sales', where: 'created_at >= ? AND created_at < ?', whereArgs: [start.toIso8601String(), end.toIso8601String()], orderBy: 'created_at DESC');

  Future<List<Map<String, Object?>>> reportSales(
    DateTime start,
    DateTime end,
  ) {
    return db.query(
      'sales',
      where: "created_at >= ? AND created_at < ? AND status = 'ACTIVE'",
      whereArgs: [start.toIso8601String(), end.toIso8601String()],
      orderBy: 'created_at DESC',
    );
  }

  Future<List<Map<String, Object?>>> reportTopProducts(
    DateTime start,
    DateTime end,
  ) {
    return db.rawQuery(
      '''
      SELECT sale_items.name AS name,
             SUM(sale_items.qty) AS qty,
             SUM(sale_items.subtotal) AS revenue
      FROM sale_items
      INNER JOIN sales ON sales.id = sale_items.sale_id
      WHERE sales.created_at >= ? AND sales.created_at < ?
        AND sales.status = 'ACTIVE'
      GROUP BY sale_items.product_id, sale_items.name
      ORDER BY qty DESC, revenue DESC
      ''',
      [start.toIso8601String(), end.toIso8601String()],
    );
  }

  Future<List<Map<String, Object?>>> reportSalesByCategory(
    DateTime start,
    DateTime end,
  ) {
    return db.rawQuery(
      '''
      SELECT COALESCE(NULLIF(TRIM(products.category), ''), 'Tanpa Kategori') AS category,
             SUM(sale_items.qty) AS qty,
             SUM(sale_items.subtotal) AS revenue,
             COUNT(DISTINCT sales.id) AS transactions
      FROM sale_items
      INNER JOIN sales ON sales.id = sale_items.sale_id
      LEFT JOIN products ON products.id = sale_items.product_id
      WHERE sales.created_at >= ? AND sales.created_at < ?
        AND sales.status = 'ACTIVE'
      GROUP BY COALESCE(NULLIF(TRIM(products.category), ''), 'Tanpa Kategori')
      ORDER BY revenue DESC
      ''',
      [start.toIso8601String(), end.toIso8601String()],
    );
  }

  Future<List<Map<String, Object?>>> reportPayments(
    DateTime start,
    DateTime end,
  ) {
    return db.rawQuery(
      '''
      SELECT payment_method, COUNT(*) AS transactions, SUM(total) AS revenue
      FROM sales
      WHERE created_at >= ? AND created_at < ? AND status = 'ACTIVE'
      GROUP BY payment_method
      ''',
      [start.toIso8601String(), end.toIso8601String()],
    );
  }

  Future<List<Map<String, Object?>>> reportDailySales(
    DateTime start,
    DateTime end,
  ) {
    return db.rawQuery(
      '''
      SELECT substr(created_at, 1, 10) AS day,
             SUM(total) AS revenue,
             COUNT(*) AS transactions
      FROM sales
      WHERE created_at >= ? AND created_at < ? AND status = 'ACTIVE'
      GROUP BY substr(created_at, 1, 10)
      ORDER BY day ASC
      ''',
      [start.toIso8601String(), end.toIso8601String()],
    );
  }
}

class _StoreInformationForm extends StatefulWidget {
  const _StoreInformationForm({
    required this.initialName,
    required this.initialAddress,
    required this.initialPhone,
    required this.initialBusinessType,
    required this.onSave,
  });
  final String initialName;
  final String initialAddress;
  final String initialPhone;
  final String initialBusinessType;
  final Future<void> Function(String, String, String, String) onSave;

  @override
  State<_StoreInformationForm> createState() => _StoreInformationFormState();
}

class _StoreInformationFormState extends State<_StoreInformationForm> {
  late final TextEditingController nameController;
  late final TextEditingController addressController;
  late final TextEditingController phoneController;
  bool saving = false;
  String businessType = 'Umum';

  static const businessTypes = [
    'Umum',
    'Retail',
    'Makanan & Minuman',
    'Jasa',
    'Fashion',
    'Elektronik',
    'Lainnya',
  ];

  @override
  void initState() {
    super.initState();
    nameController = TextEditingController(text: widget.initialName);
    addressController = TextEditingController(text: widget.initialAddress);
    phoneController = TextEditingController(text: widget.initialPhone);
    businessType = widget.initialBusinessType.trim().isEmpty
        ? 'Umum'
        : widget.initialBusinessType;
    if (!businessTypes.contains(businessType)) businessType = 'Lainnya';
  }

  @override
  void dispose() {
    nameController.dispose();
    addressController.dispose();
    phoneController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Profil usaha', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              const SizedBox(height: 14),
              TextField(
                controller: nameController,
                decoration: const InputDecoration(labelText: 'Nama usaha', border: OutlineInputBorder(), prefixIcon: Icon(Icons.storefront)),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: addressController,
                maxLines: 2,
                decoration: const InputDecoration(labelText: 'Alamat usaha', border: OutlineInputBorder(), prefixIcon: Icon(Icons.location_on_outlined)),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: phoneController,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(labelText: 'Nomor telepon', border: OutlineInputBorder(), prefixIcon: Icon(Icons.phone_outlined)),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: businessType,
                decoration: const InputDecoration(
                  labelText: 'Jenis usaha',
                  prefixIcon: Icon(Icons.category_outlined),
                ),
                items: businessTypes
                    .map((type) => DropdownMenuItem(
                          value: type,
                          child: Text(type),
                        ))
                    .toList(),
                onChanged: (value) {
                  if (value != null) setState(() => businessType = value);
                },
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: saving ? null : () async {
                    setState(() => saving = true);
                    try {
                      await widget.onSave(
                        nameController.text,
                        addressController.text,
                        phoneController.text,
                        businessType,
                      );
                    } finally {
                      if (mounted) setState(() => saving = false);
                    }
                  },
                  icon: const Icon(Icons.save_outlined),
                  label: Text(saving ? 'Menyimpan...' : 'Simpan Profil Usaha'),
                ),
              ),
            ],
          ),
        ),
      );
}

class CartLine {
  CartLine(
      {required this.id,
      required this.name,
      required this.price,
      this.qty = 1});
  final int id;
  final String name;
  final int price;
  int qty;
  int get subtotal => price * qty;
}

class PosHome extends StatefulWidget {
  const PosHome({super.key, required this.db});
  final CajoDatabase db;
  @override
  State<PosHome> createState() => _PosHomeState();
}

class _PosHomeState extends State<PosHome> {
  int tab = 0;
  int reportSection = -1;
  List<Map<String, Object?>> products = [];
  List<Map<String, Object?>> sales = [];
  List<Map<String, Object?>> stockMovements = [];
  List<Map<String, Object?>> cashMovementRows = [];
  Map<String, Object?>? cashSession;
  List<Map<String, Object?>> cashSessionHistoryRows = [];
  Map<String, int> dailyCash = {'cash': 0, 'qris': 0, 'cash_in': 0, 'cash_out': 0};
  final List<CartLine> cart = [];
  String category = 'Semua';
  String search = '';
  Map<String, Object?> storeInfo = {'name': 'Nama Usaha', 'address': '', 'phone': ''};
  bool cartSheetOpen = false;

  int reportDays = 7;
  List<Map<String, Object?>> reportSalesData = [];
  List<Map<String, Object?>> reportTopData = [];
  List<Map<String, Object?>> reportPaymentData = [];
  List<Map<String, Object?>> reportDailyData = [];
  List<Map<String, Object?>> reportCategoryData = [];
  bool reportLoading = false;
  DateTime? customReportStart;
  DateTime? customReportEnd;

  @override
  void initState() {
    super.initState();
    refresh();
  }

  Future<void> refresh() async {
    final p = await widget.db.products();
    final s = await widget.db.sales();
    final m = await widget.db.stockMovements();
    final cm = await widget.db.cashMovements();
    final session = await widget.db.todayCashSession();
    final sessionHistory = await widget.db.cashSessionHistory();
    final summary = await widget.db.todayCashSummary();
    final profile = await widget.db.storeProfile();

    if (mounted) {
      setState(() {
        products = p;
        sales = s;
        stockMovements = m;
        cashMovementRows = cm;
        cashSession = session;
        cashSessionHistoryRows = sessionHistory;
        dailyCash = summary;
        storeInfo = profile;
      });
      if (tab == 3) {
        await refreshReport();
      }
    }
  }

  Future<void> refreshReport() async {
    if (reportLoading) return;

    setState(() => reportLoading = true);

    final now = DateTime.now();
    final start = customReportStart ?? DateTime(now.year, now.month, now.day).subtract(Duration(days: reportDays - 1));
    final end = customReportEnd == null ? DateTime(now.year, now.month, now.day + 1) : DateTime(customReportEnd!.year, customReportEnd!.month, customReportEnd!.day + 1);

    try {
      final results = await Future.wait([
        widget.db.reportSales(start, end),
        widget.db.reportTopProducts(start, end),
        widget.db.reportPayments(start, end),
        widget.db.reportDailySales(start, end),
        widget.db.reportSalesByCategory(start, end),
      ]);

      if (!mounted) return;
      setState(() {
        reportSalesData = results[0];
        reportTopData = results[1];
        reportPaymentData = results[2];
        reportDailyData = results[3];
        reportCategoryData = results[4];
        reportLoading = false;
      });
    } catch (_) {
      if (mounted) setState(() => reportLoading = false);
      rethrow;
    }
  }

  int get total => cart.fold(0, (sum, item) => sum + item.subtotal);

  void addProduct(Map<String, Object?> product) {
    final id = product['id'] as int;
    final stock = product['stock'] as int;
    final index = cart.indexWhere((e) => e.id == id);
    final qty = index < 0 ? 0 : cart[index].qty;
    if (qty >= stock) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Stok tidak mencukupi')));
      return;
    }
    setState(() {
      if (index >= 0) {
        cart[index].qty++;
      } else {
        cart.add(CartLine(
            id: id,
            name: product['name'] as String,
            price: product['price'] as int));
      }
      cartSheetOpen = false;
    });
  }

  void changeQty(CartLine line, int delta) {
    final product = products.firstWhere((e) => e['id'] == line.id);
    final qty = line.qty + delta;
    if (qty <= 0) {
      setState(() => cart.removeWhere((e) => e.id == line.id));
    } else if (qty <= (product['stock'] as int)) {
      setState(() => line.qty = qty);
    }
  }

  Future<void> pay() async {
    if (cart.isEmpty) return;
    await refresh();
    if (!mounted) return;
    if (cashSession == null || cashSession!['closed_at'] != null) {
      if (mounted) {
        setState(() => tab = 6);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Buka kas harian terlebih dahulu sebelum menerima transaksi.')),
        );
      }
      return;
    }

    // Pilih metode pembayaran
    final method = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Pilih Pembayaran'),
        content: const Text('Pilih metode pembayaran pelanggan.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, 'CASH'),
            child: const Text('Cash'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, 'QRIS'),
            child: const Text('QRIS'),
          ),
        ],
      ),
    );

    if (method == null || !mounted) return;

    int paid;

    // PEMBAYARAN CASH

    if (method == 'CASH') {
      String cashInput = total.toString();

      final cashPaid = await showDialog<int>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Pembayaran Tunai'),
          content: TextFormField(
            initialValue: total.toString(),
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Uang diterima',
              prefixText: 'Rp ',
            ),
            onChanged: (value) {
              cashInput = value;
            },
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () {
                final value = int.tryParse(cashInput);

                if (value == null || value < total) {
                  ScaffoldMessenger.of(dialogContext).showSnackBar(
                    const SnackBar(
                      content: Text('Nominal tidak valid atau kurang'),
                    ),
                  );
                  return;
                }

                Navigator.pop(dialogContext, value);
              },
              child: const Text('Bayar'),
            ),
          ],
        ),
      );

      if (cashPaid == null) return;
      paid = cashPaid;
    }

    // PEMBAYARAN QRIS
    else {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Pembayaran QRIS'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.qr_code_2,
                size: 100,
                color: green,
              ),
              const SizedBox(height: 12),
              const Text('Nominal yang harus dibayar'),
              const SizedBox(height: 4),
              Text(
                money.format(total),
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'QRIS usaha akan ditampilkan di sini. '
                'Pastikan pelanggan sudah membayar dan kasir '
                'sudah memverifikasi pembayaran.',
                textAlign: TextAlign.center,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Pembayaran Terverifikasi'),
            ),
          ],
        ),
      );

      if (confirmed != true) return;

      paid = total;
    }

    // SIMPAN TRANSAKSI
    final transactionTotal = total;
    try {
      final checkoutCart = cart
          .map(
            (e) => CartLine(
              id: e.id,
              name: e.name,
              price: e.price,
              qty: e.qty,
            ),
          )
          .toList();

      await widget.db.checkout(
        checkoutCart,
        paid,
        paymentMethod: method,
      );
      final change = paid - transactionTotal;

      setState(() => cart.clear());

      await refresh();

      if (!mounted) return;

      showDialog(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Transaksi Berhasil'),
          content: Text(
            'Metode: ${method == 'CASH' ? 'Tunai' : 'QRIS'}\n'
            'Total: ${money.format(transactionTotal)}\n'
            'Kembalian: ${money.format(change)}',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Selesai'),
            ),
          ],
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e.toString().replaceFirst('Exception: ', ''),
          ),
        ),
      );

      await refresh();
    }
  }

  Future<void> searchProducts() async {
    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        String value = search;
        return AlertDialog(
          title: const Text('Cari produk'),
          content: TextFormField(
            autofocus: true,
            initialValue: search,
            decoration: const InputDecoration(
              hintText: 'Nama produk...',
              prefixIcon: Icon(Icons.search),
              border: OutlineInputBorder(),
            ),
            onChanged: (text) => value = text,
            onFieldSubmitted: (_) => Navigator.pop(dialogContext, value),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Batal'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, ''),
              child: const Text('Hapus'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, value),
              child: const Text('Cari'),
            ),
          ],
        );
      },
    );

    if (!mounted || result == null) return;
    setState(() => search = result.trim());
  }

  @override
  Widget build(BuildContext context) => PopScope<Object?>(
        canPop: tab == 0,
        onPopInvokedWithResult: (didPop, result) {
          if (didPop || tab == 0) return;
          setState(() {
            tab = 0;
            reportSection = -1;
          });
        },
        child: Scaffold(
        appBar: AppBar(
          title: Text(
            (storeInfo['name'] as String? ?? '').trim().isEmpty
                ? 'POS Kasir'
                : storeInfo['name'] as String,
          ),
          actions: [
            IconButton(onPressed: refresh, icon: const Icon(Icons.refresh)),
            Builder(
              builder: (context) => IconButton(
                tooltip: 'Menu lainnya',
                icon: const Icon(Icons.menu),
                onPressed: () => Scaffold.of(context).openEndDrawer(),
              ),
            ),
          ],
        ),
        endDrawer: Drawer(
          child: SafeArea(
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                Container(
                  padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
                  color: green.withValues(alpha: 0.10),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 25,
                        backgroundColor: green,
                        child: Icon(Icons.storefront, color: Colors.white, size: 27),
                      ),
                      SizedBox(width: 13),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              (storeInfo['name'] as String? ?? '').trim().isEmpty
                                  ? 'POS Kasir'
                                  : storeInfo['name'] as String,
                              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            SizedBox(height: 3),
                            Text('Sistem penjualan & operasional', style: TextStyle(color: Colors.black87)),
                            SizedBox(height: 7),
                            Row(
                              children: [
                                Icon(Icons.circle, size: 9, color: green),
                                SizedBox(width: 6),
                                Text('Mode lokal', style: TextStyle(fontSize: 12, color: green, fontWeight: FontWeight.w600)),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.fromLTRB(18, 18, 18, 7),
                  child: Text('NAVIGASI', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.black54, letterSpacing: 0.8)),
                ),
                _drawerItem(Icons.home_outlined, 'Penjualan', 'Buat pesanan dan proses pembayaran', 0),
                const Divider(height: 22),
                const Padding(
                  padding: EdgeInsets.fromLTRB(18, 18, 18, 7),
                  child: Text('OPERASIONAL', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.black54, letterSpacing: 0.8)),
                ),
                _drawerItem(Icons.bar_chart, 'Laporan', 'Laporan penjualan, stok, kas, dan transaksi', 3),
                _drawerItem(Icons.history, 'Riwayat Stok', 'Catatan stok masuk dan keluar', 4),
                _drawerItem(Icons.category_outlined, 'Kelola Item', 'Kelola produk, layanan, kategori, dan harga', 5),
                const Divider(height: 22),
                const Padding(
                  padding: EdgeInsets.fromLTRB(18, 2, 18, 7),
                  child: Text('PENGELOLAAN', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.black54, letterSpacing: 0.8)),
                ),
                _drawerItem(Icons.settings_outlined, 'Pengaturan aplikasi', 'Identitas usaha, tampilan, dan preferensi', 7),
                _drawerItem(Icons.shield_outlined, 'Keamanan & data', 'Informasi perlindungan data aplikasi', 8),
                _drawerItem(Icons.backup_outlined, 'Backup & pemulihan', 'Backup dan pulihkan data usaha', 9),
                _drawerItem(Icons.assignment_outlined, 'Riwayat aktivitas', 'Catatan aktivitas yang tersedia', 10),
                _drawerItem(Icons.store_outlined, 'Profil usaha', 'Identitas dan informasi kontak usaha', 11),
                _drawerItem(Icons.info_outline, 'Tentang aplikasi', 'Versi dan informasi aplikasi', 12),
                const Divider(height: 22),
                const SizedBox(height: 12),
              ],
            ),
          ),
        ),
        body: tab == 0
            ? cashier()
            : tab == 1
                ? inventory()
                : tab == 2
                    ? history()
                    : tab == 3
                        ? reportSection == -1
                            ? reportHub()
                            : reportSection == 0
                                ? reportDashboard()
                                : reportSection == 1
                                    ? stockReportPage()
                                    : reportSection == 2
                                        ? cashMovementReportPage()
                                        : transactionReportPage()
                        : tab == 4
                            ? stockHistory()
                            : tab == 5
                                ? menuManagement()
                                : tab == 6
                                    ? cashManagement()
                                    : tab == 7
                                        ? appSettingsPage()
                                        : tab == 8
                                            ? securitySettingsPage()
                                            : tab == 9
                                                ? backupRestorePage()
                                                : tab == 10
                                                    ? activityHistoryPage()
                                                    : tab == 11
                                                        ? storeInformationPage()
                                                        : aboutPage(),
        bottomNavigationBar: tab == 0 || tab == 1 || tab == 2 || tab == 6
            ? NavigationBar(
                selectedIndex: tab == 6 ? 3 : tab,
                onDestinationSelected: (v) {
                  const destinations = [0, 1, 2, 6];
                  final nextTab = destinations[v];
                  setState(() => tab = nextTab);
                  if (nextTab == 6) refresh();
                },
                destinations: const [
                  NavigationDestination(icon: Icon(Icons.point_of_sale), label: 'Jual'),
                  NavigationDestination(icon: Icon(Icons.inventory_2_outlined), label: 'Inventori'),
                  NavigationDestination(icon: Icon(Icons.receipt_long), label: 'Transaksi'),
                  NavigationDestination(icon: Icon(Icons.account_balance_wallet), label: 'Kas'),
                ],
              )
            : null,

        ),
      );


  Widget _drawerItem(IconData icon, String title, String subtitle, int destination) =>
      ListTile(
        leading: Icon(icon, color: green),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(subtitle, style: const TextStyle(fontSize: 11)),
        selected: tab == destination,
        onTap: () {
          Navigator.pop(context);
          setState(() {
            tab = destination;
            if (destination == 3) reportSection = -1;
          });
          if (destination == 3) refreshReport();
          if (destination == 9 || destination == 10) refresh();
        },
      );

  Widget _settingsPage({
    required IconData icon,
    required String title,
    required String description,
    required List<Widget> children,
  }) =>
      ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              IconButton(
                tooltip: 'Kembali ke Kasir',
                onPressed: () => setState(() => tab = 0),
                icon: const Icon(Icons.arrow_back),
              ),
              const SizedBox(width: 4),
              Expanded(child: Text(title, style: const TextStyle(fontSize: 21, fontWeight: FontWeight.bold))),
            ],
          ),
          const SizedBox(height: 5),
          Text(description, style: const TextStyle(color: Colors.black54)),
          const SizedBox(height: 16),
          ...children,
        ],
      );

  Widget appSettingsPage() => _settingsPage(
        icon: Icons.settings,
        title: 'Pengaturan aplikasi',
        description: 'Atur preferensi dan tampilan aplikasi kasir.',
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(children: [
                    Icon(Icons.palette_outlined),
                    SizedBox(width: 10),
                    Text('Warna tema', style: TextStyle(fontWeight: FontWeight.w700)),
                  ]),
                  const SizedBox(height: 6),
                  const Text('Pilih warna aksen yang digunakan di seluruh aplikasi.'),
                  const SizedBox(height: 14),
                  Wrap(spacing: 14, runSpacing: 12, children: [
                    _themeColorOption(const Color(0xFF58AD4B), 'Hijau'),
                    _themeColorOption(const Color(0xFF2878D0), 'Biru'),
                    _themeColorOption(const Color(0xFF8B5CF6), 'Ungu'),
                    _themeColorOption(const Color(0xFFE58A24), 'Oranye'),
                    _themeColorOption(const Color(0xFFE05268), 'Merah'),
                    _themeColorOption(const Color(0xFF34495E), 'Abu-abu'),
                  ]),
                ],
              ),
            ),
          ),
          Card(
            child: ListTile(
              leading: Icon(Icons.tune),
              title: Text('Preferensi aplikasi'),
              subtitle: Text('Aplikasi berjalan secara offline dan menyimpan data di perangkat.'),
            ),
          ),
          Card(
            child: ListTile(
              leading: Icon(Icons.info_outline),
              title: Text('Status penyimpanan'),
              subtitle: Text('Data usaha disimpan secara lokal di perangkat ini.'),
            ),
          ),
        ],
      );

  Widget _themeColorOption(Color color, String label) => InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () async {
          appThemeColor.value = color;
          try {
            await widget.db.saveThemeColor(color);
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Tema $label berhasil diterapkan')),
              );
            }
          } catch (e) {
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Gagal menyimpan tema: $e')),
              );
            }
          }
        },
        child: SizedBox(
          width: 82,
          child: Column(children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
                border: Border.all(
                  color: appThemeColor.value.toARGB32() == color.toARGB32()
                      ? Theme.of(context).colorScheme.onSurface
                      : Colors.transparent,
                  width: 2,
                ),
              ),
              child: appThemeColor.value.toARGB32() == color.toARGB32()
                  ? const Icon(Icons.check, color: Colors.white)
                  : null,
            ),
            const SizedBox(height: 5),
            Text(label, style: const TextStyle(fontSize: 12)),
          ]),
        ),
      );

  Widget securitySettingsPage() => _settingsPage(
        icon: Icons.admin_panel_settings,
        title: 'Keamanan & data',
        description: 'Informasi keamanan dan perlindungan data usaha.',
        children: const [
          Card(
            child: ListTile(
              leading: Icon(Icons.person_outline),
              title: Text('Akses perangkat'),
              subtitle: Text('Gunakan perangkat kasir hanya oleh orang yang diberi wewenang.'),
            ),
          ),
           Card(
            child: ListTile(
              leading: Icon(Icons.lock_outline),
              title: Text('Keamanan data'),
              subtitle: Text('Jangan bagikan perangkat kasir kepada pihak yang tidak berwenang. Buat backup secara berkala.'),
            ),
          ),
        ],
      );

  Widget backupRestorePage() => _settingsPage(
        icon: Icons.backup,
        title: 'Backup & pemulihan',
        description: 'Simpan salinan data atau pulihkan data usaha dari file backup.',
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.backup, color: green),
                      SizedBox(width: 9),
                      Text('Backup data', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    ],
                  ),
                  const SizedBox(height: 7),
                  const Text('Ekspor produk, transaksi, stok, dan data kas ke file JSON. Simpan file di tempat yang aman.'),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: backupDatabase,
                      icon: const Icon(Icons.download),
                      label: const Text('Buat Backup Sekarang'),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.restore, color: Colors.deepOrange),
                      SizedBox(width: 9),
                      Text('Pemulihan data', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    ],
                  ),
                  const SizedBox(height: 7),
                  const Text('Restore akan mengganti data yang ada di perangkat dengan isi file backup yang dipilih.'),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: restoreDatabase,
                      icon: const Icon(Icons.upload_file),
                      label: const Text('Restore dari File Backup'),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Card(
            child: ListTile(
              leading: const Icon(Icons.cloud_off_outlined),
              title: const Text('Backup otomatis / cloud'),
              subtitle: const Text('Penjadwalan otomatis dan sinkronisasi Google Drive belum diaktifkan.'),
            ),
          ),
        ],
      );

  Widget activityHistoryPage() => _settingsPage(
        icon: Icons.assignment,
        title: 'Riwayat aktivitas',
        description: 'Riwayat perubahan sesi kas yang sudah tercatat di perangkat.',
        children: [
          if (cashSessionHistoryRows.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text('Belum ada aktivitas sesi kas yang tercatat.'),
              ),
            )
          else
            ...cashSessionHistoryRows.map((entry) {
              final when = DateTime.tryParse(entry['created_at'] as String);
              final action = entry['action'] as String;
              final label = action == 'OPEN'
                  ? 'Kas dibuka'
                  : action == 'REOPEN'
                      ? 'Kas dibuka kembali'
                      : 'Kas ditutup';
              return Card(
                child: ListTile(
                  leading: CircleAvatar(
                    child: Icon(action == 'CLOSE' ? Icons.lock : Icons.lock_open),
                  ),
                  title: Text(label),
                  subtitle: Text(
                    '${when == null ? '-' : DateFormat('dd/MM/yyyy HH:mm:ss').format(when)}\n${entry['details']}',
                  ),
                  isThreeLine: true,
                ),
              );
            }),
          const Card(
            child: ListTile(
              leading: Icon(Icons.info_outline),
              title: Text('Catatan'),
              subtitle: Text('Log login, perubahan harga, pembatalan transaksi, dan aktivitas pengguna lainnya belum tercatat dalam audit log terpusat.'),
            ),
          ),
        ],
      );

  Widget storeInformationPage() => _settingsPage(
        icon: Icons.store,
        title: 'Profil usaha',
        description: 'Lengkapi identitas usaha. Informasi ini disimpan di perangkat kasir.',
        children: [
          _StoreInformationForm(
            initialName: (storeInfo['name'] as String?) ?? 'Nama Usaha',
            initialAddress: (storeInfo['address'] as String?) ?? '',
            initialPhone: (storeInfo['phone'] as String?) ?? '',
            initialBusinessType: (storeInfo['business_type'] as String?) ?? 'Umum',
            onSave: (name, address, phone, businessType) async {
              try {
                await widget.db.saveStoreProfile(
                  name: name,
                  address: address,
                  phone: phone,
                  businessType: businessType,
                );
                await refresh();
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Profil usaha berhasil disimpan')),
                  );
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Gagal menyimpan: $e')),
                  );
                }
              }
            },
          ),
        ],
      );

  Widget aboutPage() => _settingsPage(
        icon: Icons.info_outline,
        title: 'Tentang aplikasi',
        description: 'Informasi aplikasi kasir dan pengelolaan usaha.',
        children: [
          Card(
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: green,
                child: Icon(Icons.storefront, color: Colors.white),
              ),
              title: Text('POS Kasir'),
              subtitle: Text('Aplikasi kasir offline untuk mengelola penjualan, produk, persediaan, transaksi, dan kas.'),
            ),
          ),
          ListTile(
            leading: Icon(Icons.phone_android),
            title: Text('Platform'),
            subtitle: Text('Android'),
          ),
          ListTile(
            leading: Icon(Icons.storage_outlined),
            title: Text('Penyimpanan'),
            subtitle: Text('Database lokal pada perangkat kasir.'),
          ),
        ],
      );

  Widget cashier() {
    final categories = ['Semua', ...products.map((e) => e['category'] as String).toSet()];
    final filtered = products.where((e) =>
      (category == 'Semua' || e['category'] == category) &&
      (e['name'] as String).toLowerCase().contains(search.toLowerCase())).toList();
    final lowStock = products.where((e) => (e['stock'] as int) <= 5).length;

    return LayoutBuilder(builder: (context, constraints) {
      final wide = constraints.maxWidth > 760;
      final cartPane = Container(
        width: wide ? 350 : double.infinity,
        color: Colors.white,
        child: Column(children: [
          Padding(padding: const EdgeInsets.fromLTRB(18, 14, 12, 8),
            child: Row(children: [
              const Expanded(child: Text('Pesanan saat ini', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700))),
              IconButton(onPressed: cart.isEmpty ? null : () => setState(() => cart.clear()), icon: const Icon(Icons.delete_outline)),
              if (!wide) IconButton(onPressed: () => setState(() => cartSheetOpen = false), icon: const Icon(Icons.close)),
            ])),
          const Divider(height: 1),
          Expanded(child: cart.isEmpty
            ? const Center(child: Text('Belum ada item dipilih'))
            : ListView(padding: const EdgeInsets.all(8), children: cart.map((line) => Card(
                child: Padding(padding: const EdgeInsets.all(10), child: Row(children: [
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(line.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                    Text(money.format(line.subtotal), style: TextStyle(color: green, fontWeight: FontWeight.w700)),
                  ])),
                  IconButton(visualDensity: VisualDensity.compact, onPressed: () => changeQty(line, -1), icon: const Icon(Icons.remove_circle_outline)),
                  Text('${line.qty}', style: const TextStyle(fontWeight: FontWeight.w700)),
                  IconButton(visualDensity: VisualDensity.compact, onPressed: () => changeQty(line, 1), icon: const Icon(Icons.add_circle_outline)),
                ])))).toList())),
          Padding(padding: const EdgeInsets.all(16), child: Column(children: [
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              const Text('Total pembayaran'),
              Text(money.format(total), style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: green)),
            ]),
            const SizedBox(height: 12),
            SizedBox(width: double.infinity, child: FilledButton.icon(
              onPressed: cart.isEmpty ? null : pay,
              icon: const Icon(Icons.payment), label: const Text('Lanjut ke pembayaran'))),
          ])),
        ]),
      );

      final productPane = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(padding: const EdgeInsets.fromLTRB(16, 16, 16, 8), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const Expanded(child: Text(
              'Penjualan',
              style: TextStyle(fontSize: 23, fontWeight: FontWeight.w800, letterSpacing: -0.5),
            )),
            IconButton(
              tooltip: 'Cari produk',
              onPressed: () {
                showDialog<void>(
                  context: context,
                  builder: (dialogContext) => AlertDialog(
                    title: const Text('Cari produk'),
                    content: TextField(
                      autofocus: true,
                      key: const ValueKey('universal-pos-product-search'),
                      controller: TextEditingController(text: search)
                        ..selection = TextSelection.collapsed(offset: search.length),
                      onChanged: (value) => setState(() => search = value),
                      decoration: InputDecoration(
                        hintText: 'Cari nama item atau produk...',
                        prefixIcon: const Icon(Icons.search),
                        suffixIcon: search.isEmpty ? null : IconButton(
                          onPressed: () => setState(() => search = ''),
                          icon: const Icon(Icons.close),
                        ),
                      ),
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(dialogContext),
                        child: const Text('Tutup'),
                      ),
                    ],
                  ),
                );
              },
              icon: const Icon(Icons.search, size: 23),
            ),
            if (!wide) IconButton(
              tooltip: 'Lihat pesanan',
              onPressed: () => setState(() => cartSheetOpen = true),
              icon: Badge(
                label: Text('${cart.fold<int>(0, (sum, item) => sum + item.qty)}'),
                isLabelVisible: cart.isNotEmpty,
                child: const Icon(Icons.shopping_bag_outlined, size: 23),
              ),
            ),
          ]),
          const SizedBox(height: 9),
          Row(children: [
            Expanded(child: Text('${filtered.length} item tersedia', style: const TextStyle(fontSize: 12, color: Colors.black54))),
            if (lowStock > 0) Text('\$lowStock stok menipis', style: const TextStyle(fontSize: 12, color: Color(0xFFB7791F), fontWeight: FontWeight.w600)),
          ]),
        ])),
        SizedBox(height: 46, child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 12), scrollDirection: Axis.horizontal,
          children: categories.map((c) => Padding(padding: const EdgeInsets.symmetric(horizontal: 4),
            child: ChoiceChip(label: Text(c), selected: category == c, onSelected: (_) => setState(() => category = c)))).toList(),
        )),
        Expanded(child: filtered.isEmpty
          ? Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.inventory_2_outlined, size: 42, color: Colors.grey.shade400),
              const SizedBox(height: 10),
              const Text('Item tidak ditemukan', style: TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 4),
              const Text('Coba kata kunci atau kategori lain.', style: TextStyle(color: Colors.black54, fontSize: 12)),
            ]))
          : GridView.builder(
              padding: const EdgeInsets.fromLTRB(14, 8, 14, 100),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: wide ? 3 : 2,
                childAspectRatio: wide ? 1.32 : 1.12,
                crossAxisSpacing: 10, mainAxisSpacing: 10),
              itemCount: filtered.length,
              itemBuilder: (context, i) {
                final item = filtered[i];
                final stock = item['stock'] as int;
                final available = stock > 0;
                return Card(clipBehavior: Clip.antiAlias, child: InkWell(
                  onTap: available ? () => addProduct(item) : null,
                  child: Padding(padding: const EdgeInsets.all(13), child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [
                        Container(padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(color: green.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(10)),
                          child: Icon(Icons.inventory_2_outlined, color: green, size: 19)),
                        const Spacer(),
                        Icon(available ? Icons.add_circle_outline : Icons.block,
                          color: available ? green : Colors.redAccent, size: 19),
                      ]),
                      const Spacer(),
                      Text(item['name'] as String, maxLines: 2, overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                      const SizedBox(height: 5),
                      Text(money.format(item['price'] as int),
                        style: TextStyle(color: green, fontWeight: FontWeight.w800, fontSize: 14)),
                      const SizedBox(height: 3),
                      Text(available ? 'Tersedia: $stock ${item['unit']}' : 'Stok habis',
                        style: TextStyle(fontSize: 11, color: available ? Colors.grey.shade600 : Colors.redAccent)),
                    ])),
                ));
              })),
      ]);

      if (wide) return Row(children: [Expanded(child: productPane), if (cart.isNotEmpty) cartPane]);
      return Stack(children: [
        Positioned.fill(child: productPane),
        if (cart.isNotEmpty && !cartSheetOpen)
          Positioned(left: 12, right: 12, bottom: 12, child: Material(
            elevation: 5, color: const Color(0xFF17211B), borderRadius: BorderRadius.circular(16),
            child: InkWell(borderRadius: BorderRadius.circular(16),
              onTap: () => setState(() => cartSheetOpen = true),
              child: Padding(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
                child: Row(children: [
                  const Icon(Icons.shopping_bag_outlined, color: Colors.white),
                  const SizedBox(width: 12),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                    Text('${cart.fold<int>(0, (sum, item) => sum + item.qty)} item dipilih', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                    Text(money.format(total), style: const TextStyle(color: Colors.white70, fontSize: 12)),
                  ])),
                  const Text('LIHAT PESANAN', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 11)),
                  const SizedBox(width: 5),
                  const Icon(Icons.arrow_forward, color: Colors.white, size: 18),
                ])),
            ))),
        if (cartSheetOpen && cart.isNotEmpty)
          Positioned.fill(child: ColoredBox(color: Colors.black38,
            child: Align(alignment: Alignment.bottomCenter,
              child: SizedBox(height: MediaQuery.of(context).size.height * 0.68, child: cartPane)))),
      ]);
    });
  }

  Future<DateTimeRange?> chooseReportRange() async {
    final now = DateTime.now();
    final initial = customReportStart != null && customReportEnd != null
        ? DateTimeRange(start: customReportStart!, end: customReportEnd!)
        : DateTimeRange(start: DateTime(now.year, now.month, now.day).subtract(const Duration(days: 6)), end: DateTime(now.year, now.month, now.day));
    return showDateRangePicker(context: context, firstDate: DateTime(2020), lastDate: DateTime(now.year + 2), initialDateRange: initial, helpText: 'Pilih periode laporan', saveText: 'Terapkan');
  }

  Future<void> exportReportPdf() async {
    try {
      final now = DateTime.now();
      final start = customReportStart ?? DateTime(now.year, now.month, now.day).subtract(Duration(days: reportDays - 1));
      final end = customReportEnd ?? DateTime(now.year, now.month, now.day);
      final all = await widget.db.reportAllSales(start, DateTime(end.year, end.month, end.day + 1));
      final topProducts = await widget.db.reportTopProducts(start, DateTime(end.year, end.month, end.day + 1));
      final active = all.where((e) => e['status'] != 'CANCELLED').toList();
      final omzet = active.fold<int>(0, (sum, e) => sum + (e['total'] as int));
      final cash = active.where((e) => e['payment_method'] == 'CASH').fold<int>(0, (sum, e) => sum + (e['total'] as int));
      final qris = active.where((e) => e['payment_method'] == 'QRIS').fold<int>(0, (sum, e) => sum + (e['total'] as int));
      final data = <List<String>>[
        ['ID', 'Tanggal', 'Metode', 'Status', 'Total'],
        ...all.map((e) {
          final dt = DateTime.tryParse(e['created_at'] as String);
          return ['#${e['id']}', dt == null ? '-' : DateFormat('dd/MM/yyyy HH:mm').format(dt), e['payment_method'] as String, e['status'] == 'CANCELLED' ? 'DIBATALKAN' : 'BERHASIL', money.format(e['total'] as int)];
        }),
      ];
      final doc = pw.Document();
      doc.addPage(pw.MultiPage(build: (ctx) => [
        pw.Text('LAPORAN PENJUALAN', style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold)),
        pw.Text('${DateFormat('dd/MM/yyyy').format(start)} - ${DateFormat('dd/MM/yyyy').format(end)}'),
        pw.SizedBox(height: 12),
        pw.TableHelper.fromTextArray(data: [
          ['Omzet', 'Transaksi berhasil', 'Dibatalkan', 'Cash', 'QRIS'],
          [money.format(omzet), '${active.length}', '${all.length-active.length}', money.format(cash), money.format(qris)]
        ]),
        pw.SizedBox(height: 16),
        pw.Text('Item Terlaris', style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold)),
        pw.TableHelper.fromTextArray(data: [
          ['Produk', 'Jumlah Terjual', 'Omzet'],
          ...topProducts.map((item) => [item['name'] as String, '${item['qty']}', money.format(item['revenue'] as int)]),
        ]),
        pw.SizedBox(height: 16),
        pw.TableHelper.fromTextArray(data: data, headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold), cellStyle: const pw.TextStyle(fontSize: 8)),
      ]));
      final bytes = await doc.save();
      final stamp = DateFormat('yyyyMMdd_HHmm').format(now);
      final path = await FilePicker.platform.saveFile(dialogTitle: 'Simpan Laporan PDF', fileName: 'pos_laporan_$stamp.pdf', type: FileType.custom, allowedExtensions: ['pdf'], bytes: Uint8List.fromList(bytes));
      if (path != null && mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Laporan PDF berhasil disimpan.')));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Ekspor PDF gagal: $e')));
    }
  }

  Future<void> exportReportExcel() async {
    try {
      final now = DateTime.now();
      final start = customReportStart ?? DateTime(now.year, now.month, now.day).subtract(Duration(days: reportDays - 1));
      final end = customReportEnd ?? DateTime(now.year, now.month, now.day);
      final all = await widget.db.reportAllSales(start, DateTime(end.year, end.month, end.day + 1));
      final active = all.where((e) => e['status'] != 'CANCELLED').toList();
      final book = xls.Excel.createExcel();
      final summary = book['Ringkasan'];
      summary.appendRow([xls.TextCellValue('LAPORAN PENJUALAN')]);
      summary.appendRow([xls.TextCellValue('Periode'), xls.TextCellValue(DateFormat('dd/MM/yyyy').format(start)), xls.TextCellValue('s.d.'), xls.TextCellValue(DateFormat('dd/MM/yyyy').format(end))]);
      summary.appendRow([xls.TextCellValue('Omzet berhasil'), xls.IntCellValue(active.fold<int>(0, (sum, e) => sum + (e['total'] as int)))]);
      summary.appendRow([xls.TextCellValue('Transaksi berhasil'), xls.IntCellValue(active.length)]);
      summary.appendRow([xls.TextCellValue('Transaksi dibatalkan'), xls.IntCellValue(all.length - active.length)]);
      summary.appendRow([xls.TextCellValue('Omzet Cash'), xls.IntCellValue(active.where((e) => e['payment_method'] == 'CASH').fold<int>(0, (sum, e) => sum + (e['total'] as int)))]);
      summary.appendRow([xls.TextCellValue('Omzet QRIS'), xls.IntCellValue(active.where((e) => e['payment_method'] == 'QRIS').fold<int>(0, (sum, e) => sum + (e['total'] as int)))]);
      final tx = book['Transaksi'];
      tx.appendRow([xls.TextCellValue('ID'), xls.TextCellValue('Tanggal'), xls.TextCellValue('Metode'), xls.TextCellValue('Status'), xls.TextCellValue('Total'), xls.TextCellValue('Dibayar'), xls.TextCellValue('Kembalian'), xls.TextCellValue('Alasan pembatalan')]);
      final detailSheet = book['Rincian Produk'];
      detailSheet.appendRow([xls.TextCellValue('ID Transaksi'), xls.TextCellValue('Produk'), xls.TextCellValue('Jumlah'), xls.TextCellValue('Harga Satuan'), xls.TextCellValue('Subtotal'), xls.TextCellValue('Status')]);
      for (final sale in all) {
        final dt = DateTime.tryParse(sale['created_at'] as String);
        tx.appendRow([
          xls.IntCellValue(sale['id'] as int),
          xls.TextCellValue(dt == null ? '-' : DateFormat('yyyy-MM-dd HH:mm:ss').format(dt)),
          xls.TextCellValue(sale['payment_method'] as String? ?? '-'),
          xls.TextCellValue(sale['status'] == 'CANCELLED' ? 'DIBATALKAN' : 'BERHASIL'),
          xls.IntCellValue(sale['total'] as int),
          xls.IntCellValue(sale['paid'] as int),
          xls.IntCellValue(sale['change_amount'] as int),
          xls.TextCellValue(sale['cancel_reason'] as String? ?? ''),
        ]);
        final items = await widget.db.saleDetails(sale['id'] as int);
        for (final item in items) {
          detailSheet.appendRow([
            xls.IntCellValue(sale['id'] as int), xls.TextCellValue(item['name'] as String),
            xls.IntCellValue(item['qty'] as int), xls.IntCellValue(item['price'] as int),
            xls.IntCellValue(item['subtotal'] as int),
            xls.TextCellValue(sale['status'] == 'CANCELLED' ? 'DIBATALKAN' : 'BERHASIL')
          ]);
        }
      }
      final bytes = book.save();
      if (bytes == null) throw Exception('Gagal membuat file Excel');
      final stamp = DateFormat('yyyyMMdd_HHmm').format(now);
      final path = await FilePicker.platform.saveFile(dialogTitle: 'Simpan Laporan Excel', fileName: 'pos_laporan_$stamp.xlsx', type: FileType.custom, allowedExtensions: ['xlsx'], bytes: Uint8List.fromList(bytes));
      if (path != null && mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Laporan Excel berhasil disimpan.')));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Ekspor Excel gagal: $e')));
    }
  }

  Future<void> showSaleDetail(Map<String, Object?> sale) async {
    final items = await widget.db.saleDetails(sale['id'] as int);
    if (!mounted) return;
    final dt = DateTime.tryParse(sale['created_at'] as String);
    final cancelled = sale['status'] == 'CANCELLED';
    await showDialog<void>(context: context, builder: (ctx) => AlertDialog(
      title: Text('Transaksi #${sale['id']}'),
      content: SizedBox(width: 420, child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(dt == null ? '-' : DateFormat('dd/MM/yyyy HH:mm:ss').format(dt)),
        Wrap(spacing: 6, children: [Chip(label: Text(cancelled ? 'DIBATALKAN' : 'BERHASIL')), Chip(label: Text(sale['payment_method'] as String? ?? '-'))]),
        const Divider(),
        ...items.map((item) => Padding(padding: const EdgeInsets.symmetric(vertical: 4), child: Row(children: [
          Expanded(child: Text('${item['name']}\n${item['qty']} x ${money.format(item['price'] as int)}')),
          Text(money.format(item['subtotal'] as int))
        ]))),
        const Divider(),
        _receiptRow('Total', money.format(sale['total'] as int), bold: true),
        _receiptRow('Dibayar', money.format(sale['paid'] as int)),
        _receiptRow('Kembalian', money.format(sale['change_amount'] as int)),
        if (cancelled) Text('Alasan pembatalan: ${sale['cancel_reason'] ?? '-'}'),
      ]))),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Tutup')),
        if (!cancelled) FilledButton.icon(onPressed: () { Navigator.pop(ctx); exportReceiptPdf(sale, items); }, icon: const Icon(Icons.picture_as_pdf), label: const Text('Simpan Bukti PDF')),
      ],
    ));
  }

  Widget _receiptRow(String label, String value, {bool bold = false}) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
      Text(label, style: TextStyle(fontWeight: bold ? FontWeight.bold : FontWeight.normal)),
      Text(value, style: TextStyle(fontWeight: bold ? FontWeight.bold : FontWeight.normal)),
    ]),
  );

  Future<void> exportReceiptPdf(Map<String, Object?> sale, List<Map<String, Object?>> items) async {
    try {
      final dt = DateTime.tryParse(sale['created_at'] as String);
      final doc = pw.Document();
      doc.addPage(pw.Page(pageFormat: const PdfPageFormat(230, 420, marginAll: 14), build: (ctx) => pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
        pw.Center(child: pw.Text((storeInfo['name'] as String?)?.trim().isNotEmpty == true ? storeInfo['name'] as String : 'Nama Usaha', style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold))),
        pw.Center(child: pw.Text('BUKTI PEMBAYARAN')),
        pw.SizedBox(height: 8),
        pw.Text('No: #${sale['id']}'),
        pw.Text(dt == null ? '-' : DateFormat('dd/MM/yyyy HH:mm:ss').format(dt)),
        pw.Divider(),
        ...items.map((item) => pw.Padding(padding: const pw.EdgeInsets.symmetric(vertical: 3), child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
          pw.Text(item['name'] as String),
          pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [pw.Text('${item['qty']} x ${money.format(item['price'] as int)}'), pw.Text(money.format(item['subtotal'] as int))])
        ]))),
        pw.Divider(),
        pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [pw.Text('TOTAL', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)), pw.Text(money.format(sale['total'] as int), style: pw.TextStyle(fontWeight: pw.FontWeight.bold))]),
        pw.Text('Metode: ${sale['payment_method']}'),
        pw.Text('Dibayar: ${money.format(sale['paid'] as int)}'),
        pw.Text('Kembalian: ${money.format(sale['change_amount'] as int)}'),
        pw.SizedBox(height: 10),
        pw.Center(child: pw.Text('Terima kasih')),
      ])));
      final bytes = await doc.save();
      final stamp = DateFormat('yyyyMMdd_HHmm').format(DateTime.now());
      final path = await FilePicker.platform.saveFile(dialogTitle: 'Simpan Bukti Pembayaran', fileName: 'pos_struk_${sale['id']}_$stamp.pdf', type: FileType.custom, allowedExtensions: ['pdf'], bytes: Uint8List.fromList(bytes));
      if (path != null && mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Bukti pembayaran berhasil disimpan.')));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Bukti pembayaran gagal dibuat: $e')));
    }
  }


  Widget _reportPageHeader(String title) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Row(
          children: [
            IconButton(
              tooltip: 'Kembali ke daftar laporan',
              onPressed: () => setState(() => reportSection = -1),
              icon: const Icon(Icons.arrow_back),
            ),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
      );

  Widget _reportOption(
    IconData icon,
    String title,
    String subtitle,
    int section,
  ) =>
      Card(
        elevation: 0,
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
          leading: CircleAvatar(
            backgroundColor: green.withValues(alpha: 0.12),
            child: Icon(icon, color: green),
          ),
          title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
          subtitle: Text(subtitle),
          trailing: const Icon(Icons.chevron_right),
          onTap: () {
            setState(() => reportSection = section);
            if (section == 0) refreshReport();
          },
        ),
      );

  Widget reportHub() => ListView(
    padding: const EdgeInsets.fromLTRB(16, 18, 16, 28),
    children: [
      const Text('Pusat laporan', style: TextStyle(fontSize: 23, fontWeight: FontWeight.w800, letterSpacing: -0.5)),
      const SizedBox(height: 4),
      const Text('Pantau performa usaha dari penjualan, inventori, kas, dan transaksi.', style: TextStyle(color: Colors.black54, fontSize: 12)),
      const SizedBox(height: 18),
      _reportOption(Icons.trending_up_rounded, 'Ringkasan penjualan', 'Omzet, jumlah transaksi, tren harian, dan item terlaris.', 0),
      _reportOption(Icons.inventory_2_outlined, 'Laporan inventori', 'Jumlah persediaan dan riwayat perubahannya.', 1),
      _reportOption(Icons.account_balance_wallet_outlined, 'Arus kas', 'Pantau uang masuk, uang keluar, dan pergerakan kas.', 2),
      _reportOption(Icons.receipt_long_outlined, 'Daftar transaksi', 'Periksa transaksi, metode pembayaran, dan statusnya.', 3),
    ],
  );

  Widget stockReportPage() {
    final totalStock = products.fold<int>(
      0,
      (sum, item) => sum + (item['stock'] as int),
    );
    return RefreshIndicator(
      onRefresh: refresh,
      child: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          _reportPageHeader('Laporan Stok'),
          Row(
            children: [
              Expanded(
                child: Card(
                  elevation: 0,
                  child: ListTile(
                    title: const Text('Jumlah Produk'),
                    subtitle: Text('${products.length} produk'),
                    leading: Icon(Icons.inventory_2_outlined, color: green),
                  ),
                ),
              ),
              Expanded(
                child: Card(
                  elevation: 0,
                  child: ListTile(
                    title: const Text('Total Stok'),
                    subtitle: Text('$totalStock unit'),
                    leading: Icon(Icons.stacked_bar_chart, color: green),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Text('Stok Produk Saat Ini',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          if (products.isEmpty)
            const Card(child: ListTile(title: Text('Belum ada produk.')))
          else
            ...products.map((item) => Card(
                  elevation: 0,
                  child: ListTile(
                    title: Text(item['name'] as String),
                    subtitle: Text(item['category'] as String),
                    trailing: Text(
                      '${item['stock']} ${item['unit']}',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                )),
          const SizedBox(height: 16),
          const Text('Riwayat Perubahan Stok',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          if (stockMovements.isEmpty)
            const Card(child: ListTile(title: Text('Belum ada perubahan stok.')))
          else
            ...stockMovements.take(30).map((movement) {
              final incoming = movement['movement_type'] == 'IN';
              final date = DateTime.tryParse(movement['created_at'] as String);
              return Card(
                elevation: 0,
                child: ListTile(
                  leading: Icon(incoming ? Icons.south_west : Icons.north_east,
                      color: incoming ? Colors.green : Colors.red),
                  title: Text(movement['product_name'] as String),
                  subtitle: Text(
                    '${date == null ? '-' : DateFormat('dd/MM/yyyy HH:mm').format(date)} · ${movement['note'] ?? '-'}',
                  ),
                  trailing: Text(
                    '${incoming ? '+' : '-'}${movement['qty']}',
                    style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: incoming ? Colors.green : Colors.red),
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget cashMovementReportPage() {
    final cashInTotal = cashMovementRows
        .where((item) => item['movement_type'] == 'IN')
        .fold<int>(0, (sum, item) => sum + (item['amount'] as int));
    final cashOutTotal = cashMovementRows
        .where((item) => item['movement_type'] == 'OUT')
        .fold<int>(0, (sum, item) => sum + (item['amount'] as int));
    return RefreshIndicator(
      onRefresh: refresh,
      child: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          _reportPageHeader('Laporan Cash In & Cash Out'),
          Row(
            children: [
              Expanded(
                child: Card(
                  elevation: 0,
                  child: ListTile(
                    title: const Text('Cash In'),
                    subtitle: Text(money.format(cashInTotal)),
                    leading: const Icon(Icons.south_west, color: Colors.green),
                  ),
                ),
              ),
              Expanded(
                child: Card(
                  elevation: 0,
                  child: ListTile(
                    title: const Text('Cash Out'),
                    subtitle: Text(money.format(cashOutTotal)),
                    leading: const Icon(Icons.north_east, color: Colors.red),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Text('Riwayat Cash In & Cash Out',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          if (cashMovementRows.isEmpty)
            const Card(
                child: ListTile(
                    title: Text('Belum ada catatan Cash In atau Cash Out.')))
          else
            ...cashMovementRows.map((item) {
              final incoming = item['movement_type'] == 'IN';
              final date = DateTime.tryParse(item['created_at'] as String);
              final note = (item['note'] as String?) ?? '';
              return Card(
                elevation: 0,
                child: ListTile(
                  leading: Icon(incoming ? Icons.south_west : Icons.north_east,
                      color: incoming ? Colors.green : Colors.red),
                  title: Text(
                      '${incoming ? 'Cash In' : 'Cash Out'} · ${item['category']}'),
                  subtitle: Text(
                    '${date == null ? '-' : DateFormat('dd/MM/yyyy HH:mm').format(date)}${note.isEmpty ? '' : '\n$note'}',
                  ),
                  isThreeLine: note.isNotEmpty,
                  trailing: Text(
                    '${incoming ? '+' : '-'}${money.format(item['amount'] as int)}',
                    style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: incoming ? Colors.green : Colors.red),
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget transactionReportPage() {
    final completed =
        sales.where((sale) => sale['status'] != 'CANCELLED').length;
    final cancelled = sales.length - completed;
    return RefreshIndicator(
      onRefresh: refresh,
      child: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          _reportPageHeader('Laporan Transaksi'),
          Row(
            children: [
              Expanded(
                child: Card(
                  elevation: 0,
                  child: ListTile(
                    title: const Text('Berhasil'),
                    subtitle: Text('$completed transaksi'),
                    leading:
                        const Icon(Icons.check_circle_outline, color: Colors.green),
                  ),
                ),
              ),
              Expanded(
                child: Card(
                  elevation: 0,
                  child: ListTile(
                    title: const Text('Dibatalkan'),
                    subtitle: Text('$cancelled transaksi'),
                    leading:
                        const Icon(Icons.cancel_outlined, color: Colors.red),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Text('Transaksi Terbaru',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          if (sales.isEmpty)
            const Card(child: ListTile(title: Text('Belum ada transaksi.')))
          else
            ...sales.map((sale) {
              final date = DateTime.tryParse(sale['created_at'] as String);
              final cancelledSale = sale['status'] == 'CANCELLED';
              return Card(
                elevation: 0,
                child: ListTile(
                  onTap: () => showSaleDetail(sale),
                  leading: Icon(
                    cancelledSale ? Icons.cancel_outlined : Icons.receipt_long,
                    color: cancelledSale ? Colors.red : green,
                  ),
                  title: Text('Transaksi #${sale['id']}'),
                  subtitle: Text(
                    '${date == null ? '-' : DateFormat('dd/MM/yyyy HH:mm').format(date)} · ${sale['payment_method']} · ${cancelledSale ? 'Dibatalkan' : 'Berhasil'}',
                  ),
                  trailing: Text(money.format(sale['total'] as int),
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget reportDashboard() {
    final totalRevenue = reportSalesData.fold<int>(
      0,
      (sum, sale) => sum + (sale['total'] as int),
    );
    final transactionCount = reportSalesData.length;
    final average =
        transactionCount == 0 ? 0 : (totalRevenue / transactionCount).round();
    final totalItems = reportTopData.fold<int>(
      0,
      (sum, item) => sum + (item['qty'] as int),
    );

    final dailyMap = <String, int>{
      for (final item in reportDailyData)
        item['day'] as String: item['revenue'] as int,
    };
    final now = DateTime.now();
    final firstDay = customReportStart ?? DateTime(now.year, now.month, now.day)
        .subtract(Duration(days: reportDays - 1));
    final lastDay = customReportEnd ?? DateTime(now.year, now.month, now.day);
    final visibleDays = lastDay.difference(firstDay).inDays + 1;
    final dailyValues = List.generate(visibleDays, (index) {
      final date = firstDay.add(Duration(days: index));
      final key = DateFormat('yyyy-MM-dd').format(date);
      return {
        'date': date,
        'revenue': dailyMap[key] ?? 0,
      };
    });
    final maxRevenue = dailyValues.fold<int>(
      0,
      (max, item) =>
          (item['revenue'] as int) > max ? item['revenue'] as int : max,
    );

    final cashRevenue = reportPaymentData
        .where((e) => e['payment_method'] == 'CASH')
        .fold<int>(0, (sum, e) => sum + ((e['revenue'] as int?) ?? 0));
    final qrisRevenue = reportPaymentData
        .where((e) => e['payment_method'] == 'QRIS')
        .fold<int>(0, (sum, e) => sum + ((e['revenue'] as int?) ?? 0));

    Widget metricCard(
      String title,
      String value,
      IconData icon,
      Color color,
    ) {
      return SizedBox(
        width: (MediaQuery.of(context).size.width - 44) / 2,
        child: Card(
          elevation: 0,
          color: Colors.white,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon, color: color, size: 25),
                const SizedBox(height: 10),
                Text(title, style: const TextStyle(color: Colors.black54)),
                const SizedBox(height: 5),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: refreshReport,
      child: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          _reportPageHeader('Laporan Penjualan'),
          const SizedBox(height: 4),
          const Text(
            'Pantau omzet dan aktivitas penjualan usaha.',
            style: TextStyle(color: Colors.black54),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ChoiceChip(
                label: const Text('Hari Ini'),
                selected: reportDays == 1,
                onSelected: (_) {
                  setState(() { reportDays = 1; customReportStart = null; customReportEnd = null; });
                  refreshReport();
                },
              ),
              ChoiceChip(
                label: const Text('7 Hari'),
                selected: reportDays == 7,
                onSelected: (_) {
                  setState(() { reportDays = 7; customReportStart = null; customReportEnd = null; });
                  refreshReport();
                },
              ),
              ChoiceChip(
                label: const Text('30 Hari'),
                selected: reportDays == 30,
                onSelected: (_) {
                  setState(() { reportDays = 30; customReportStart = null; customReportEnd = null; });
                  refreshReport();
                },
              ),
              OutlinedButton.icon(
                onPressed: () async {
                  final range = await chooseReportRange();
                  if (range == null || !mounted) return;
                  setState(() { customReportStart = range.start; customReportEnd = range.end; });
                  await refreshReport();
                },
                icon: const Icon(Icons.date_range),
                label: Text(customReportStart == null ? 'Pilih Tanggal' : '${DateFormat('dd/MM').format(customReportStart!)} - ${DateFormat('dd/MM').format(customReportEnd!)}'),
              ),
              IconButton(
                tooltip: 'Muat ulang laporan',
                onPressed: refreshReport,
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),
          Wrap(spacing: 8, runSpacing: 8, children: [
            OutlinedButton.icon(onPressed: exportReportPdf, icon: const Icon(Icons.picture_as_pdf), label: const Text('Ekspor PDF')),
            OutlinedButton.icon(onPressed: exportReportExcel, icon: const Icon(Icons.table_view), label: const Text('Ekspor Excel')),
          ]),
          if (reportLoading) const LinearProgressIndicator(),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              metricCard(
                'Total Penjualan',
                money.format(totalRevenue),
                Icons.point_of_sale,
                green,
              ),
              metricCard(
                'Jumlah Transaksi',
                '$transactionCount transaksi',
                Icons.receipt_long,
                Colors.blue,
              ),
              metricCard(
                'Produk Terjual',
                '$totalItems item',
                Icons.inventory_2,
                Colors.deepPurple,
              ),
              metricCard(
                'Rata-rata Transaksi',
                money.format(average),
                Icons.payments,
                Colors.orange,
              ),
            ],
          ),
          const SizedBox(height: 14),
          Card(
            elevation: 0,
            color: Colors.white,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Grafik Penjualan Harian',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 14),
                  if (transactionCount == 0)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 24),
                      child: Center(
                          child: Text('Belum ada penjualan pada periode ini')),
                    )
                  else
                    ...dailyValues.map((item) {
                      final revenue = item['revenue'] as int;
                      final fraction =
                          maxRevenue == 0 ? 0.0 : revenue / maxRevenue;
                      final date = item['date'] as DateTime;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(DateFormat('dd MMM').format(date)),
                                Text(
                                  money.format(revenue),
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w600),
                                ),
                              ],
                            ),
                            const SizedBox(height: 5),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: LinearProgressIndicator(
                                value: fraction,
                                minHeight: 10,
                                backgroundColor: const Color(0xFFE8EEE6),
                                color: green,
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Card(
            elevation: 0,
            color: Colors.white,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Produk Terlaris',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  if (reportTopData.isEmpty)
                    const Text('Belum ada data produk terjual.')
                  else
                    ...reportTopData
                        .take(5)
                        .toList()
                        .asMap()
                        .entries
                        .map((entry) {
                      final item = entry.value;
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: CircleAvatar(
                          backgroundColor: green.withValues(alpha: 0.12),
                          child: Text('${entry.key + 1}'),
                        ),
                        title: Text(item['name'] as String),
                        subtitle: Text('${item['qty']} unit terjual'),
                        trailing: Text(
                          money.format(item['revenue'] as int),
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      );
                    }),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Card(
            elevation: 0,
            color: Colors.white,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Penjualan per Kategori',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  if (reportCategoryData.isEmpty)
                    const Text('Belum ada penjualan berdasarkan kategori pada periode ini.')
                  else
                    ...reportCategoryData.map((item) => ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(item['category'] as String),
                      subtitle: Text('${item['qty']} item · ${item['transactions']} transaksi'),
                      trailing: Text(
                        money.format(item['revenue'] as int),
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    )),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Card(
            elevation: 0,
            color: Colors.white,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Ringkasan Pembayaran',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Icon(Icons.money, color: green),
                      const SizedBox(width: 10),
                      const Expanded(child: Text('Tunai / Cash')),
                      Text(
                        money.format(cashRevenue),
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                  const Divider(height: 22),
                  Row(
                    children: [
                      const Icon(Icons.qr_code, color: Colors.blue),
                      const SizedBox(width: 10),
                      const Expanded(child: Text('QRIS')),
                      Text(
                        money.format(qrisRevenue),
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Card(
            elevation: 0,
            color: Colors.white,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Aktivitas Transaksi Terbaru',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  if (reportSalesData.isEmpty)
                    const Text('Belum ada transaksi.')
                  else
                    ...reportSalesData.take(5).map((sale) {
                      final date =
                          DateTime.tryParse(sale['created_at'] as String);
                      final method =
                          sale['payment_method'] == 'QRIS' ? 'QRIS' : 'Tunai';
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(Icons.receipt_long, color: green),
                        title: Text('Transaksi #${sale['id']} â€¢ $method'),
                        subtitle: Text(
                          date == null
                              ? '-'
                              : DateFormat('dd/MM/yyyy HH:mm').format(date),
                        ),
                        trailing: Text(
                          money.format(sale['total'] as int),
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      );
                    }),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget inventory() => RefreshIndicator(
    onRefresh: refresh,
    child: ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 24), children: [
      const Text('Inventori', style: TextStyle(fontSize: 23, fontWeight: FontWeight.w800, letterSpacing: -0.5)),
      const SizedBox(height: 4),
      const Text('Pantau ketersediaan item dan perbarui jumlah persediaan.', style: TextStyle(color: Colors.black54, fontSize: 12)),
      const SizedBox(height: 16),
      Row(children: [
        Expanded(child: _inventoryMetric('Total item', '${products.length}', Icons.category_outlined)),
        const SizedBox(width: 9),
        Expanded(child: _inventoryMetric('Stok menipis', '${products.where((e) => (e['stock'] as int) <= 5).length}', Icons.warning_amber_rounded)),
      ]),
      const SizedBox(height: 18),
      Row(children: [
        const Expanded(child: Text('Daftar item', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700))),
        TextButton.icon(onPressed: () => showProductForm(), icon: const Icon(Icons.add, size: 18), label: const Text('Tambah')),
      ]),
      if (products.isEmpty)
        const Padding(padding: EdgeInsets.all(30), child: Center(child: Text('Belum ada item. Tambahkan item pertama untuk memulai.')))
      else
        ...products.map((item) {
          final stock = item['stock'] as int;
          final low = stock <= 5;
          return Card(child: Padding(padding: const EdgeInsets.symmetric(vertical: 5), child: ListTile(
            leading: Container(width: 42, height: 42,
              decoration: BoxDecoration(color: green.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(12)),
              child: Icon(Icons.inventory_2_outlined, color: green)),
            title: Text(item['name'] as String, style: const TextStyle(fontWeight: FontWeight.w700)),
            subtitle: Text('${item['category']} • ${money.format(item['price'] as int)}'),
            isThreeLine: false,
            trailing: SizedBox(width: 126, child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [
              Text('$stock ${item['unit']}', style: TextStyle(fontWeight: FontWeight.w800, color: low ? const Color(0xFFB7791F) : const Color(0xFF26352B))),
              Text(low ? 'Perlu dicek' : 'Tersedia', style: TextStyle(fontSize: 10, color: low ? const Color(0xFFB7791F) : Colors.black45)),
            ])),
            onTap: () => showProductForm(product: item),
          )));
        }),
      const SizedBox(height: 8),
      const Text('Pilih item untuk mengubah detail. Gunakan tombol pada halaman detail untuk mencatat stok masuk atau keluar.', style: TextStyle(color: Colors.black54, fontSize: 11)),
    ]),
  );

  Widget _inventoryMetric(String label, String value, IconData icon) => Card(
    child: Padding(padding: const EdgeInsets.all(14), child: Row(children: [
      Icon(icon, color: green, size: 22),
      const SizedBox(width: 10),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(value, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
        Text(label, style: const TextStyle(fontSize: 11, color: Colors.black54)),
      ])),
    ])),
  );

  Future<void> showAddStock(
    Map<String, Object?> product,
  ) async {
    final qtyController = TextEditingController();
    final noteController = TextEditingController();

    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Tambah Stok ${product['name']}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: qtyController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: 'Jumlah stok masuk',
                suffixText: product['unit'] as String,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: noteController,
              decoration: const InputDecoration(
                labelText: 'Keterangan (opsional)',
                hintText: 'Contoh: Produksi baru',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () {
              final qty = int.tryParse(qtyController.text);

              if (qty == null || qty <= 0) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Masukkan jumlah stok yang valid'),
                  ),
                );
                return;
              }

              Navigator.pop(dialogContext, true);
            },
            child: const Text('Simpan Stok'),
          ),
        ],
      ),
    );

    if (result == true) {
      try {
        final qty = int.parse(qtyController.text);

        await widget.db.addStock(
          product['id'] as int,
          qty,
          noteController.text.trim(),
        );

        await refresh();

        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Stok berhasil ditambahkan'),
          ),
        );
      } catch (e) {
        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              e.toString().replaceFirst('Exception: ', ''),
            ),
          ),
        );
      }
    }

    qtyController.dispose();
    noteController.dispose();
  }
  Future<void> showReduceStock(
    Map<String, Object?> product,
  ) async {
    final qtyController = TextEditingController();
    final noteController = TextEditingController();

    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Kurangi Stok ${product['name']}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Stok saat ini: ${product['stock']} ${product['unit']}',
            ),
            const SizedBox(height: 12),
            TextField(
              controller: qtyController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: 'Jumlah stok dikurangi',
                suffixText: product['unit'] as String,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: noteController,
              decoration: const InputDecoration(
                labelText: 'Alasan pengurangan',
                hintText: 'Contoh: Salah input stok',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Colors.red,
            ),
            onPressed: () {
              final qty = int.tryParse(qtyController.text);

              if (qty == null || qty <= 0) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Masukkan jumlah yang valid'),
                  ),
                );
                return;
              }

              Navigator.pop(dialogContext, true);
            },
            child: const Text('Kurangi Stok'),
          ),
        ],
      ),
    );

    if (result == true) {
      try {
        final qty = int.parse(qtyController.text);

        await widget.db.reduceStock(
          product['id'] as int,
          qty,
          noteController.text.trim(),
        );

        await refresh();

        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Stok berhasil dikurangi'),
          ),
        );
      } catch (e) {
        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              e.toString().replaceFirst('Exception: ', ''),
            ),
          ),
        );
      }
    }

    qtyController.dispose();
    noteController.dispose();
  }


  Widget history() => RefreshIndicator(
    onRefresh: refresh,
    child: ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 24), children: [
      const Text('Transaksi', style: TextStyle(fontSize: 23, fontWeight: FontWeight.w800, letterSpacing: -0.5)),
      const SizedBox(height: 4),
      const Text('Riwayat pembayaran dan detail setiap transaksi.', style: TextStyle(color: Colors.black54, fontSize: 12)),
      const SizedBox(height: 14),
      if (sales.isEmpty)
        const Padding(padding: EdgeInsets.all(28), child: Center(child: Text('Belum ada transaksi.')))
      else ...sales.map((sale) {
        final dt = DateTime.tryParse(sale['created_at'] as String);
        final cancelled = sale['status'] == 'CANCELLED';
        final method = sale['payment_method'] == 'QRIS' ? 'QRIS' : 'Tunai';
        return Card(child: ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
          onTap: () => showSaleDetail(sale),
          leading: Container(width: 42, height: 42,
            decoration: BoxDecoration(color: cancelled ? const Color(0xFFFFEEEE) : const Color(0xFFEAF4E9), borderRadius: BorderRadius.circular(12)),
            child: Icon(cancelled ? Icons.receipt_long_outlined : Icons.receipt_long, color: cancelled ? Colors.redAccent : green)),
          title: Text('Transaksi #${sale['id']}', style: const TextStyle(fontWeight: FontWeight.w700)),
          subtitle: Text('${dt == null ? '-' : DateFormat('dd/MM/yyyy HH:mm').format(dt)} • $method\n${cancelled ? 'Dibatalkan: ${sale['cancel_reason'] ?? '-'}' : 'Ketuk untuk melihat rincian'}', style: const TextStyle(fontSize: 11)),
          isThreeLine: true,
          trailing: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text(money.format(sale['total'] as int), style: const TextStyle(fontWeight: FontWeight.w800)),
            Text(cancelled ? 'Dibatalkan' : 'Berhasil', style: TextStyle(fontSize: 10, color: cancelled ? Colors.redAccent : green, fontWeight: FontWeight.w600)),
          ]),
        ));
      }),
    ]),
  );

  Widget stockHistory() => RefreshIndicator(
    onRefresh: refresh,
    child: ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 24), children: [
      const Text('Pergerakan inventori', style: TextStyle(fontSize: 23, fontWeight: FontWeight.w800, letterSpacing: -0.5)),
      const SizedBox(height: 4),
      const Text('Catatan setiap penambahan dan pengurangan persediaan.', style: TextStyle(color: Colors.black54, fontSize: 12)),
      const SizedBox(height: 14),
      if (stockMovements.isEmpty)
        const Padding(padding: EdgeInsets.all(28), child: Center(child: Text('Belum ada riwayat perubahan inventori.')))
      else ...stockMovements.map((movement) {
        final incoming = movement['movement_type'] == 'IN';
        final date = DateTime.tryParse(movement['created_at'] as String);
        final qty = movement['qty'] as int;
        return Card(child: ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
          leading: Container(width: 42, height: 42,
            decoration: BoxDecoration(color: incoming ? const Color(0xFFEAF4E9) : const Color(0xFFFFEEEE), borderRadius: BorderRadius.circular(12)),
            child: Icon(incoming ? Icons.south_west : Icons.north_east, color: incoming ? green : Colors.redAccent)),
          title: Text(movement['product_name'] as String, style: const TextStyle(fontWeight: FontWeight.w700)),
          subtitle: Text('${date == null ? '-' : DateFormat('dd/MM/yyyy HH:mm').format(date)}\n${movement['note'] ?? '-'}', style: const TextStyle(fontSize: 11)),
          isThreeLine: true,
          trailing: Text('${incoming ? '+' : '-'}$qty', style: TextStyle(fontWeight: FontWeight.w800, color: incoming ? green : Colors.redAccent)),
        ));
      }),
    ]),
  );

  Future<void> showProductForm({Map<String, Object?>? product}) async {
    final isEdit = product != null;

    final nameController = TextEditingController(
      text: isEdit ? product['name'] as String : '',
    );
    final categoryController = TextEditingController(
      text: isEdit ? product['category'] as String : '',
    );
    final unitController = TextEditingController(
      text: isEdit ? product['unit'] as String : 'pcs',
    );
    final priceController = TextEditingController(
      text: isEdit ? product['price'].toString() : '',
    );
    final stockController = TextEditingController(
      text: isEdit ? product['stock'].toString() : '0',
    );

    final formKey = GlobalKey<FormState>();

    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(isEdit ? 'Edit Produk' : 'Tambah Produk'),
        content: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: nameController,
                  decoration: const InputDecoration(labelText: 'Nama Produk'),
                  validator: (v) => v == null || v.trim().isEmpty
                      ? 'Nama produk wajib diisi'
                      : null,
                ),
                TextFormField(
                  controller: categoryController,
                  decoration: const InputDecoration(labelText: 'Kategori'),
                  validator: (v) => v == null || v.trim().isEmpty
                      ? 'Kategori wajib diisi'
                      : null,
                ),
                TextFormField(
                  controller: unitController,
                  decoration: const InputDecoration(labelText: 'Satuan'),
                  validator: (v) => v == null || v.trim().isEmpty
                      ? 'Satuan wajib diisi'
                      : null,
                ),
                TextFormField(
                  controller: priceController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Harga'),
                  validator: (v) =>
                      int.tryParse(v ?? '') == null || int.parse(v!) < 0
                          ? 'Masukkan harga yang valid'
                          : null,
                ),
                if (!isEdit)
                  TextFormField(
                    controller: stockController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Stok Awal'),
                    validator: (v) =>
                        int.tryParse(v ?? '') == null || int.parse(v!) < 0
                            ? 'Masukkan stok yang valid'
                            : null,
                  ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () async {
              if (!formKey.currentState!.validate()) return;

              if (isEdit) {
                await widget.db.updateProduct(
                  id: product['id'] as int,
                  name: nameController.text.trim(),
                  category: categoryController.text.trim(),
                  unit: unitController.text.trim(),
                  price: int.parse(priceController.text),
                );
              } else {
                await widget.db.addProduct(
                  name: nameController.text.trim(),
                  category: categoryController.text.trim(),
                  unit: unitController.text.trim(),
                  price: int.parse(priceController.text),
                  stock: int.parse(stockController.text),
                );
              }

              if (dialogContext.mounted) {
                Navigator.pop(dialogContext, true);
              }
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );

    if (result == true && mounted) {
      await refresh();
    }

    if (result == true && mounted) {
      await refresh();
    }
  }


  Future<void> showCashMovement(String type) async {
    final isIncoming = type == 'IN';
    final categories = isIncoming
        ? ['Penambahan Modal', 'Setoran', 'Pengembalian', 'Lainnya']
        : ['Pembelian Barang', 'Operasional', 'Pribadi', 'Lainnya'];
    String selectedCategory = categories.first;
    String amountText = '';
    String noteText = '';

    final result = await showDialog<Map<String, Object?>>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: Text(isIncoming ? 'Catat Cash In' : 'Catat Cash Out'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Nominal',
                    prefixText: 'Rp ',
                  ),
                  onChanged: (value) {
                    amountText = value;
                  },
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: selectedCategory,
                  decoration: const InputDecoration(labelText: 'Kategori'),
                  items: categories
                      .map((item) => DropdownMenuItem(
                            value: item,
                            child: Text(item),
                          ))
                      .toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setDialogState(() => selectedCategory = value);
                    }
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Keterangan (opsional)',
                    hintText: 'Contoh: pembelian barang',
                  ),
                  onChanged: (value) {
                    noteText = value;
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Batal'),
            ),
            FilledButton(
              style: isIncoming
                  ? null
                  : FilledButton.styleFrom(backgroundColor: Colors.red),
              onPressed: () {
                final amount = int.tryParse(amountText);
                if (amount == null || amount <= 0) {
                  ScaffoldMessenger.of(dialogContext).showSnackBar(
                    const SnackBar(content: Text('Masukkan nominal yang valid')),
                  );
                  return;
                }
                Navigator.pop(dialogContext, {
                  'amount': amount,
                  'category': selectedCategory,
                  'note': noteText,
                });
              },
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );

    if (result == null || !mounted) return;

    try {
      await widget.db.addCashMovement(
        type: type,
        amount: result['amount'] as int,
        category: result['category'] as String,
        note: result['note'] as String,
      );
      await refresh();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(isIncoming
              ? 'Cash In berhasil dicatat'
              : 'Cash Out berhasil dicatat'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
        ),
      );
    }
  }


  Future<void> showReopenCashConfirmation() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Buka Kembali Kas?'),
        content: const Text('Sesi kas hari ini akan diaktifkan kembali. Modal awal dan seluruh transaksi tetap tersimpan. Riwayat penutupan sebelumnya tidak akan dihapus.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Buka Kembali')),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await widget.db.reopenCashSession();
      await refresh();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Kas berhasil dibuka kembali.')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
        );
      }
    }
  }

  Future<void> showOpenCashDialog() async {
    var openingCashText = '0';
    final amount = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Buka Kas Hari Ini'),
        content: TextField(
          keyboardType: TextInputType.number,
          onChanged: (value) => openingCashText = value,
          decoration: const InputDecoration(labelText: 'Modal awal di laci', prefixText: 'Rp '),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          FilledButton(onPressed: () {
            final value = int.tryParse(openingCashText.trim());
            if (value == null || value < 0) {
              ScaffoldMessenger.of(ctx).showSnackBar(const SnackBar(content: Text('Masukkan nominal valid')));
              return;
            }
            Navigator.pop(ctx, value);
          }, child: const Text('Buka Kas')),
        ],
      ),
    );
    if (amount == null || !mounted) return;
    try {
      await widget.db.openCashSession(amount);
      await refresh();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
        );
      }
    }
  }

  Future<void> showCloseCashDialog() async {
    var countedCashText = '';
    var closingNote = '';
    final amount = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Tutup Kas Hari Ini'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          Text('Perkiraan uang fisik: ${money.format((cashSession?['opening_cash'] as int? ?? 0) + dailyCash['cash']! + dailyCash['cash_in']! - dailyCash['cash_out']!)}'),
          const SizedBox(height: 12),
          TextField(
            keyboardType: TextInputType.number,
            onChanged: (value) => countedCashText = value,
            decoration: const InputDecoration(labelText: 'Uang fisik hasil hitung', prefixText: 'Rp ')),
          TextField(
            onChanged: (value) => closingNote = value,
            decoration: const InputDecoration(labelText: 'Catatan (opsional)')),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          FilledButton(onPressed: () {
            final value = int.tryParse(countedCashText.trim());
            if (value == null || value < 0) {
              ScaffoldMessenger.of(ctx).showSnackBar(const SnackBar(content: Text('Masukkan jumlah uang yang valid')));
              return;
            }
            Navigator.pop(ctx, value);
          }, child: const Text('Konfirmasi Tutup')),
        ],
      ),
    );
    final note = closingNote;
    if (amount == null || !mounted) return;
    try {
      await widget.db.closeCashSession(amount, note);
      await refresh();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
        );
      }
    }
  }

  Future<void> backupDatabase() async {
    try {
      final data = await widget.db.exportBackup();
      final stamp = DateFormat('yyyyMMdd_HHmm').format(DateTime.now());
      final bytes = Uint8List.fromList(utf8.encode(jsonEncode(data)));
      final path = await FilePicker.platform.saveFile(
        dialogTitle: 'Simpan Backup Data Usaha',
        fileName: 'pos_backup_$stamp.json',
        type: FileType.custom,
        allowedExtensions: ['json'],
        bytes: bytes,
      );
      if (path != null && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Backup berhasil disimpan')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Backup gagal: $e')),
        );
      }
    }
  }

  Future<void> restoreDatabase() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Pulihkan Backup?'),
        content: const Text('Data saat ini akan diganti seluruhnya dengan data dari file backup. Pastikan file yang dipilih benar. Proses ini tidak bisa dibatalkan.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          FilledButton(style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true), child: const Text('Lanjutkan')),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom, allowedExtensions: ['json'],
        withData: true, allowMultiple: false,
      );
      if (result == null || result.files.single.bytes == null) return;
      final decoded = jsonDecode(utf8.decode(result.files.single.bytes!));
      if (decoded is! Map<String, dynamic>) throw Exception('Format backup tidak dikenali');
      await widget.db.restoreBackup(decoded);
      cart.clear();
      await refresh();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Data berhasil dipulihkan')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Restore gagal: $e')),
        );
      }
    }
  }


  Widget cashManagement() => RefreshIndicator(
    onRefresh: refresh,
    child: ListView(padding: const EdgeInsets.all(12), children: [
      const Text('Manajemen Kas Harian', style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold)),
      const SizedBox(height: 4),
      Text(DateFormat('dd/MM/yyyy').format(DateTime.now()),
        style: const TextStyle(color: Colors.black54)),
      const SizedBox(height: 12),
      if (cashSession == null)
        Card(child: Padding(padding: const EdgeInsets.all(18), child: Column(
          crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(Icons.lock_open, color: green, size: 36),
            const SizedBox(height: 8),
            const Text('Kas Belum Dibuka', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            const Text('Masukkan modal awal uang tunai di laci sebelum mulai menerima transaksi.'),
            const SizedBox(height: 12),
            SizedBox(width: double.infinity, child: FilledButton.icon(
              onPressed: showOpenCashDialog, icon: const Icon(Icons.point_of_sale),
              label: const Text('Buka Kas Hari Ini'))),
          ])))
      else ...[
        Card(color: cashSession!['closed_at'] == null ? green : Colors.blueGrey,
          child: Padding(padding: const EdgeInsets.all(16), child: Column(
            crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(cashSession!['closed_at'] == null ? 'KAS SEDANG BERJALAN' : 'KAS SUDAH DITUTUP',
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Text(money.format(cashSession!['opening_cash'] as int),
                style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.bold)),
              const Text('Modal awal', style: TextStyle(color: Colors.white70)),
            ]))),
        const SizedBox(height: 8),
        Card(elevation: 0, child: Column(children: [
          _cashSummaryTile('Penjualan Cash', dailyCash['cash']!),
          _cashSummaryTile('Penjualan QRIS', dailyCash['qris']!),
          _cashSummaryTile('Cash In', dailyCash['cash_in']!),
          _cashSummaryTile('Cash Out', dailyCash['cash_out']!),
          const Divider(height: 1),
          _cashSummaryTile('Perkiraan Uang Fisik',
            (cashSession!['opening_cash'] as int) + dailyCash['cash']! + dailyCash['cash_in']! - dailyCash['cash_out']!,
            bold: true),
        ])),
        if (cashSession!['closed_at'] == null) ...[
          const SizedBox(height: 10),
          Row(children: [
            Expanded(child: FilledButton.icon(onPressed: () => showCashMovement('IN'),
              icon: const Icon(Icons.add), label: const Text('Cash In'))),
            const SizedBox(width: 8),
            Expanded(child: FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: Colors.red.shade600),
              onPressed: () => showCashMovement('OUT'),
              icon: const Icon(Icons.remove), label: const Text('Cash Out'))),
          ]),
          const SizedBox(height: 8),
          SizedBox(width: double.infinity, child: OutlinedButton.icon(
            onPressed: showCloseCashDialog, icon: const Icon(Icons.lock),
            label: const Text('Tutup Kas Hari Ini'))),
        ] else ...[
          SizedBox(width: double.infinity, child: OutlinedButton.icon(
            onPressed: showReopenCashConfirmation,
            icon: const Icon(Icons.lock_open),
            label: const Text('Buka Kembali Kas Hari Ini'),
          )),
          const SizedBox(height: 8),
          Card(elevation: 0, child: Padding(padding: const EdgeInsets.all(14), child: Column(
            children: [
              _cashSummaryTile('Uang Fisik Dihitung', cashSession!['closing_cash'] as int? ?? 0),
              _cashSummaryTile('Selisih', cashSession!['variance'] as int? ?? 0, bold: true,
                valueColor: ((cashSession!['variance'] as int? ?? 0) == 0) ? Colors.green : Colors.red),
              if ((cashSession!['note'] as String? ?? '').isNotEmpty)
                Text('Catatan: ${cashSession!['note']}'),
            ]))),
        ],
      ],
      const SizedBox(height: 20),
      const SizedBox(height: 12),
      const Text('Riwayat Perubahan Sesi Kas', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
      const SizedBox(height: 8),
      if (cashSessionHistoryRows.isEmpty)
        const Card(elevation: 0, child: Padding(padding: EdgeInsets.all(14), child: Text('Belum ada riwayat perubahan sesi kas.')))
      else
        ...cashSessionHistoryRows.map((entry) {
          final when = DateTime.tryParse(entry['created_at'] as String);
          final action = entry['action'] as String;
          final label = action == 'OPEN' ? 'Buka Kas' : action == 'REOPEN' ? 'Buka Kembali Kas' : 'Tutup Kas';
          return Card(elevation: 0, child: ListTile(
            leading: CircleAvatar(child: Icon(action == 'CLOSE' ? Icons.lock : Icons.lock_open)),
            title: Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Text('${when == null ? '-' : DateFormat('dd/MM/yyyy HH:mm:ss').format(when)}\n${entry['details']}'),
            isThreeLine: true,
          ));
        }),
      const SizedBox(height: 18),
      const Text('Riwayat Pergerakan Uang', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
      const SizedBox(height: 8),
      if (cashMovementRows.isEmpty)
        const Card(elevation: 0, child: Padding(padding: EdgeInsets.all(16),
          child: Text('Belum ada riwayat Cash In atau Cash Out.')))
      else
        ...cashMovementRows.map((item) {
          final incoming = item['movement_type'] == 'IN';
          final date = DateTime.tryParse(item['created_at'] as String);
          final note = item['note'] as String? ?? '';
          return Card(elevation: 0, child: ListTile(
            leading: CircleAvatar(
              backgroundColor: incoming ? green.withValues(alpha: 0.14) : Colors.red.shade100,
              child: Icon(incoming ? Icons.south_west : Icons.north_east,
                color: incoming ? Colors.green : Colors.red)),
            title: Text('${incoming ? 'Cash In' : 'Cash Out'} â€¢ ${item['category']}'),
            subtitle: Text('${date == null ? '-' : DateFormat('dd/MM/yyyy HH:mm').format(date)}${note.isEmpty ? '' : '\n$note'}'),
            isThreeLine: note.isNotEmpty,
            trailing: Text('${incoming ? '+' : '-'}${money.format(item['amount'] as int)}',
              style: TextStyle(fontWeight: FontWeight.bold,
                color: incoming ? Colors.green : Colors.red)),
          ));
        }),
    ]),
  );

  Widget _cashSummaryTile(String label, int amount,
      {bool bold = false, Color? valueColor}) => ListTile(
    dense: true,
    title: Text(label, style: TextStyle(fontWeight: bold ? FontWeight.bold : FontWeight.normal)),
    trailing: Text(money.format(amount),
      style: TextStyle(fontWeight: bold ? FontWeight.bold : FontWeight.w600, color: valueColor)),
  );

  Widget menuManagement() => RefreshIndicator(
        onRefresh: refresh,
        child: ListView(
          padding: const EdgeInsets.all(12),
          children: [
            const Text(
              'Katalog item',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Atur katalog barang atau layanan, kategori, harga, dan ketersediaan.',
              style: TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: () => showProductForm(),
              icon: const Icon(Icons.add),
              label: const Text('Tambah Item'),
            ),
            const SizedBox(height: 12),
            ...products.map(
              (item) => Card(
                child: ListTile(
                  title: Text(item['name'] as String),
                  subtitle: Text(
                    '${item['category']} â€¢ '
                    '${money.format(item['price'] as int)}',
                  ),
                  trailing: PopupMenuButton<String>(
  onSelected: (value) async {
    if (value == 'edit') {
      await showProductForm(product: item);
    } else if (value == 'delete') {
      final confirm = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Nonaktifkan item?'),
          content: Text(
            'Produk "${item['name']}" tidak akan muncul lagi di Kasir. '
            'Riwayat transaksi tetap aman.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Nonaktifkan'),
            ),
          ],
        ),
      );

      if (confirm == true && mounted) {
        await widget.db.deleteProduct(item['id'] as int);

        if (mounted) {
          await refresh();
        }
      }
    }
  },
  itemBuilder: (context) => const [
    PopupMenuItem(
      value: 'edit',
      child: Text('Edit Produk'),
    ),
    PopupMenuItem(
      value: 'delete',
      child: Text('Nonaktifkan Produk'),
    ),
  ],
),
                ),
              ),
            ),
          ],
        ),
      );
}
