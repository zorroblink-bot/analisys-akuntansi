import 'dart:convert';
import 'dart:math';

import 'package:file_picker/file_picker.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import 'analysis_engine.dart';

void main() {
  runApp(const BumdesDashboardApp());
}

// ==========================================
// PALET EKSEKUTIF: FOREST EMERALD & GOLD
// ==========================================
const kBg = Color(0xFFF6F7F4);
const kSurface = Colors.white;
const kInk = Color(0xFF102A22);
const kMuted = Color(0xFF5F6F69);
const kLine = Color(0xFFE4E8E5);

const kEmerald = Color(0xFF0A4D3C);
const kEmeraldDeep = Color(0xFF073429);
const kEmeraldSoft = Color(0xFFEAF4F0);

const kGold = Color(0xFFB88F24);
const kGoldLight = Color(0xFFF4E6BE);
const kGoldSoft = Color(0xFFFBF7EB);

const kGood = Color(0xFF0F766E);
const kGoodBg = Color(0xFFE6F4F1);
const kWarn = Color(0xFFB45309);
const kWarnBg = Color(0xFFFEF3C7);
const kDanger = Color(0xFFB91C1C);
const kDangerBg = Color(0xFFFEE2E2);
const kInfo = Color(0xFF1E40AF);
const kInfoBg = Color(0xFFDBEAFE);

class BumdesDashboardApp extends StatelessWidget {
  const BumdesDashboardApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'BUMDes Pundung Wangi — Executive Analytics',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: kBg,
        colorScheme: ColorScheme.fromSeed(
          seedColor: kEmerald,
          primary: kEmerald,
          secondary: kGold,
          surface: kSurface,
        ),
        fontFamily: 'Segoe UI',
        cardTheme: CardThemeData(
          color: kSurface,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: const BorderSide(color: kLine),
          ),
        ),
      ),
      home: const DashboardHomePage(),
    );
  }
}

// ==========================================
// MODEL DATA AKUNTANSI
// ==========================================
class CoaAccount {
  final String kode;
  final String nama;
  final String kategori;

  CoaAccount({
    required this.kode,
    required this.nama,
    required this.kategori,
  });
}

class AccountBalance {
  final CoaAccount account;
  double debit = 0;
  double kredit = 0;
  double saldo = 0;

  AccountBalance(this.account);
}

class JournalEntry {
  final String tanggal;
  final String bukti;
  final String unit;
  final String kode;
  final String akun;
  final String keterangan;
  final double debit;
  final double kredit;

  JournalEntry({
    required this.tanggal,
    required this.bukti,
    required this.unit,
    required this.kode,
    required this.akun,
    required this.keterangan,
    required this.debit,
    required this.kredit,
  });

  String get monthKey => tanggal.length >= 7 ? tanggal.substring(0, 7) : 'Tidak Diketahui';
}

class ComputedSummary {
  final double totalDebit;
  final double totalKredit;
  final bool journalBalanced;
  final double totalAset;
  final double totalKewajiban;
  final double totalEkuitas;
  final double totalPendapatan;
  final double totalBeban;
  final double totalKas;
  final double totalPiutang;
  final double shu;
  final double margin;
  final double totalPasiva;
  final double neracaSelisih;
  final bool neracaBalanced;
  final List<String> months;
  final String periodeLabel;
  final List<AccountBalance> listAset;
  final List<AccountBalance> listKewajiban;
  final List<AccountBalance> listEkuitas;
  final List<AccountBalance> listPendapatan;
  final List<AccountBalance> listBeban;
  final AnalysisReport report;

  ComputedSummary({
    required this.totalDebit,
    required this.totalKredit,
    required this.journalBalanced,
    required this.totalAset,
    required this.totalKewajiban,
    required this.totalEkuitas,
    required this.totalPendapatan,
    required this.totalBeban,
    required this.totalKas,
    required this.totalPiutang,
    required this.shu,
    required this.margin,
    required this.totalPasiva,
    required this.neracaSelisih,
    required this.neracaBalanced,
    required this.months,
    required this.periodeLabel,
    required this.listAset,
    required this.listKewajiban,
    required this.listEkuitas,
    required this.listPendapatan,
    required this.listBeban,
    required this.report,
  });
}

// ==========================================
// HELPER FORMAT & KATEGORI
// ==========================================
final _rpFormatter = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);
String fmtRp(double value) => _rpFormatter.format(value.round());
String fmtCompact(double value) {
  if (value.abs() >= 1e9) return 'Rp ${(value / 1e9).toStringAsFixed(1)} M';
  if (value.abs() >= 1e6) return 'Rp ${(value / 1e6).toStringAsFixed(1)} jt';
  if (value.abs() >= 1e3) return 'Rp ${(value / 1e3).toStringAsFixed(0)} rb';
  return fmtRp(value);
}

String fmtPct(double value) => '${(value * 100).toStringAsFixed(1)}%';

String mapCategory(String? typeStr, [String code = '', String name = '']) {
  final t = (typeStr ?? '').toUpperCase().trim();
  if (t == 'ASET' || t == 'ASSET' || t == 'AKTIVA') return 'ASET';
  if (t == 'LIABILITAS' || t == 'KEWAJIBAN' || t == 'UTANG' || t == 'LIABILITY') return 'KEWAJIBAN';
  if (t == 'EKUITAS' || t == 'MODAL' || t == 'EQUITY') return 'EKUITAS';
  if (t == 'PENDAPATAN' || t == 'REVENUE' || t == 'INCOME') return 'PENDAPATAN';
  if (t == 'BEBAN' || t == 'BIAYA' || t == 'EXPENSE') return 'BEBAN';

  final k = code.trim();
  final n = name.toLowerCase();
  if (k.startsWith('1') || n.contains('kas') || n.contains('bank') || n.contains('piutang') || n.contains('aset') || n.contains('inventaris')) {
    return 'ASET';
  }
  if (k.startsWith('2') || n.contains('utang') || n.contains('hutang') || n.contains('kewajiban') || n.contains('titipan')) {
    return 'KEWAJIBAN';
  }
  if (k.startsWith('3') || n.contains('modal') || n.contains('ekuitas') || n.contains('shu tahun lalu')) {
    return 'EKUITAS';
  }
  if (k.startsWith('4') || n.contains('pendapatan') || n.contains('penjualan') || n.contains('iuran')) {
    return 'PENDAPATAN';
  }
  if (k.startsWith('5') || k.startsWith('6') || n.contains('beban') || n.contains('biaya') || n.contains('operasional') || n.contains('fee') || n.contains('skptl')) {
    return 'BEBAN';
  }
  return 'LAINNYA';
}

// ==========================================
// DATA CONTOH
// ==========================================
const String kSampleJson = '''
{
  "coa": [
    {"kode": "1-1101", "nama": "Kas Tunai", "kategori": "ASET"},
    {"kode": "1-1102", "nama": "Kas Bank / Unit", "kategori": "ASET"},
    {"kode": "1-1201", "nama": "Piutang Usaha", "kategori": "ASET"},
    {"kode": "2-1201", "nama": "Utang Usaha / Akrual", "kategori": "KEWAJIBAN"},
    {"kode": "3-1101", "nama": "Modal / Penyertaan", "kategori": "EKUITAS"},
    {"kode": "4-1101", "nama": "Pendapatan Retribusi Sampah", "kategori": "PENDAPATAN"},
    {"kode": "4-1102", "nama": "Pendapatan Ketahanan Pangan", "kategori": "PENDAPATAN"},
    {"kode": "5-1101", "nama": "Beban Operasional", "kategori": "BEBAN"},
    {"kode": "5-1102", "nama": "Fee Penagih", "kategori": "BEBAN"},
    {"kode": "5-1104", "nama": "Tagihan SKPTL", "kategori": "BEBAN"}
  ],
  "jurnal": [
    {"tanggal": "2026-01-05", "bukti": "BM-001/01/26", "unit": "BUMDes Pusat", "kode": "1-1102", "akun": "Kas Bank / Unit", "keterangan": "Saldo awal penyertaan modal desa", "debit": 50000000, "kredit": 0},
    {"tanggal": "2026-01-05", "bukti": "BM-001/01/26", "unit": "BUMDes Pusat", "kode": "3-1101", "akun": "Modal / Penyertaan", "keterangan": "Saldo awal penyertaan modal desa", "debit": 0, "kredit": 50000000},
    {"tanggal": "2026-01-25", "bukti": "001/BKM-SP/I/2026", "unit": "Unit Layanan Sampah", "kode": "1-1101", "akun": "Kas Tunai", "keterangan": "Setoran Retribusi Sampah Januari", "debit": 6400000, "kredit": 0},
    {"tanggal": "2026-01-25", "bukti": "001/BKM-SP/I/2026", "unit": "Unit Layanan Sampah", "kode": "4-1101", "akun": "Pendapatan Retribusi Sampah", "keterangan": "Setoran Retribusi Sampah Januari", "debit": 0, "kredit": 6400000},
    {"tanggal": "2026-01-28", "bukti": "001/BKK-SP/I/2026", "unit": "Unit Layanan Sampah", "kode": "5-1102", "akun": "Fee Penagih", "keterangan": "Fee penagih Januari", "debit": 760000, "kredit": 0},
    {"tanggal": "2026-01-28", "bukti": "001/BKK-SP/I/2026", "unit": "Unit Layanan Sampah", "kode": "1-1101", "akun": "Kas Tunai", "keterangan": "Fee penagih Januari", "debit": 0, "kredit": 760000},
    {"tanggal": "2026-02-20", "bukti": "002/BKM-SP/II/2026", "unit": "Unit Layanan Sampah", "kode": "1-1101", "akun": "Kas Tunai", "keterangan": "Setoran Retribusi Sampah Februari", "debit": 6825000, "kredit": 0},
    {"tanggal": "2026-02-20", "bukti": "002/BKM-SP/II/2026", "unit": "Unit Layanan Sampah", "kode": "4-1101", "akun": "Pendapatan Retribusi Sampah", "keterangan": "Setoran Retribusi Sampah Februari", "debit": 0, "kredit": 6825000},
    {"tanggal": "2026-02-20", "bukti": "002/BKK-SP/II/2026", "unit": "Unit Layanan Sampah", "kode": "5-1104", "akun": "Tagihan SKPTL", "keterangan": "Pembayaran SKPTL", "debit": 4100000, "kredit": 0},
    {"tanggal": "2026-02-20", "bukti": "002/BKK-SP/II/2026", "unit": "Unit Layanan Sampah", "kode": "1-1101", "akun": "Kas Tunai", "keterangan": "Pembayaran SKPTL", "debit": 0, "kredit": 4100000},
    {"tanggal": "2026-03-18", "bukti": "003/BKM-KP/III/2026", "unit": "Unit Ketahanan Pangan", "kode": "1-1102", "akun": "Kas Bank / Unit", "keterangan": "Penjualan panen jagung hibrida", "debit": 14500000, "kredit": 0},
    {"tanggal": "2026-03-18", "bukti": "003/BKM-KP/III/2026", "unit": "Unit Ketahanan Pangan", "kode": "4-1102", "akun": "Pendapatan Ketahanan Pangan", "keterangan": "Penjualan panen jagung hibrida", "debit": 0, "kredit": 14500000},
    {"tanggal": "2026-03-20", "bukti": "003/BKK-KP/III/2026", "unit": "Unit Ketahanan Pangan", "kode": "5-1101", "akun": "Beban Operasional", "keterangan": "Biaya sarana produksi", "debit": 3250000, "kredit": 0},
    {"tanggal": "2026-03-20", "bukti": "003/BKK-KP/III/2026", "unit": "Unit Ketahanan Pangan", "kode": "1-1102", "akun": "Kas Bank / Unit", "keterangan": "Biaya sarana produksi", "debit": 0, "kredit": 3250000}
  ]
}
''';

// ==========================================
// HALAMAN UTAMA
// ==========================================
class DashboardHomePage extends StatefulWidget {
  const DashboardHomePage({super.key});

  @override
  State<DashboardHomePage> createState() => _DashboardHomePageState();
}

class _DashboardHomePageState extends State<DashboardHomePage> {
  String _sourceName = '-';
  Map<String, CoaAccount> _coa = {};
  List<JournalEntry> _allJurnal = [];
  List<JournalEntry> _filtered = [];
  ComputedSummary? _summary;

  String _selectedUnit = 'ALL';
  String _selectedMonth = 'ALL';
  String _searchQuery = '';
  bool _showFilters = false;

  int _navIndex = 0; // 0: Ringkasan, 1: Laporan, 2: Audit
  int _reportSegment = 0; // 0: Laba Rugi, 1: Neraca, 2: Rasio

  Future<void> _pickJsonFile() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['json'],
        withData: true,
      );
      if (result == null || result.files.isEmpty) return;
      final file = result.files.first;
      if (file.bytes == null) return;
      final content = utf8.decode(file.bytes!);
      _parseAndLoad(content, file.name);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal membaca file JSON: $e'), backgroundColor: kDanger),
      );
    }
  }

  void _loadSampleData() {
    _parseAndLoad(kSampleJson, 'Data Contoh BUMDes');
  }

  void _parseAndLoad(String jsonStr, String sourceName) {
    final dynamic decoded = jsonDecode(jsonStr);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Format JSON harus berupa objek.');
    }

    final coaMap = <String, CoaAccount>{};
    final entries = <JournalEntry>[];

    if (decoded['booksData'] is Map<String, dynamic>) {
      final unitNames = <String, String>{};
      if (decoded['booksCatalog'] is List) {
        for (final b in decoded['booksCatalog']) {
          if (b is Map && b['id'] != null) {
            unitNames[b['id'].toString()] = (b['name'] ?? b['id']).toString();
          }
        }
      }

      final booksData = decoded['booksData'] as Map<String, dynamic>;
      booksData.forEach((bookId, bookVal) {
        if (bookVal is! Map<String, dynamic>) return;
        final unitLabel = unitNames[bookId] ?? bookId;

        if (bookVal['accounts'] is List) {
          for (final c in bookVal['accounts']) {
            if (c is! Map) continue;
            final code = (c['code'] ?? c['kode'] ?? '').toString().trim();
            final name = (c['name'] ?? c['nama'] ?? code).toString();
            if (code.isEmpty) continue;
            coaMap.putIfAbsent(
              code,
              () => CoaAccount(
                kode: code,
                nama: name,
                kategori: mapCategory((c['type'] ?? c['kategori'])?.toString(), code, name),
              ),
            );
          }
        }

        if (bookVal['transactions'] is List) {
          for (final tx in bookVal['transactions']) {
            if (tx is! Map) continue;
            final amount = (tx['amount'] as num?)?.toDouble() ?? 0;
            if (amount == 0) continue;
            final tanggal = (tx['date'] ?? tx['tanggal'] ?? '').toString();
            final bukti = (tx['voucherNo'] ?? tx['receiptNo'] ?? tx['bukti'] ?? tx['id'] ?? '-').toString();
            final desc = (tx['desc'] ?? tx['keterangan'] ?? '').toString();
            final party = tx['party'] != null && tx['party'].toString().isNotEmpty ? ' (${tx['party']})' : '';
            final ket = '$desc$party'.trim();

            final dCode = (tx['debitAccount'] ?? '').toString().trim();
            final cCode = (tx['creditAccount'] ?? '').toString().trim();

            if (dCode.isNotEmpty) {
              coaMap.putIfAbsent(dCode, () => CoaAccount(kode: dCode, nama: dCode, kategori: mapCategory(null, dCode)));
              entries.add(JournalEntry(
                tanggal: tanggal,
                bukti: bukti,
                unit: unitLabel,
                kode: dCode,
                akun: coaMap[dCode]!.nama,
                keterangan: ket,
                debit: amount,
                kredit: 0,
              ));
            }
            if (cCode.isNotEmpty) {
              coaMap.putIfAbsent(cCode, () => CoaAccount(kode: cCode, nama: cCode, kategori: mapCategory(null, cCode)));
              entries.add(JournalEntry(
                tanggal: tanggal,
                bukti: bukti,
                unit: unitLabel,
                kode: cCode,
                akun: coaMap[cCode]!.nama,
                keterangan: ket,
                debit: 0,
                kredit: amount,
              ));
            }
          }
        }
      });
    } else {
      final rawCoa = decoded['coa'] ?? decoded['accounts'] ?? decoded['daftarAkun'];
      if (rawCoa is List) {
        for (final c in rawCoa) {
          if (c is! Map) continue;
          final kode = (c['kode'] ?? c['code'] ?? c['id'] ?? '').toString().trim();
          final nama = (c['nama'] ?? c['name'] ?? c['akun'] ?? kode).toString();
          if (kode.isEmpty) continue;
          coaMap[kode] = CoaAccount(
            kode: kode,
            nama: nama,
            kategori: mapCategory((c['kategori'] ?? c['type'])?.toString(), kode, nama),
          );
        }
      }

      final rawJurnal = decoded['jurnal'] ?? decoded['transactions'] ?? decoded['entries'] ?? decoded['transaksi'];
      if (rawJurnal is List) {
        for (final r in rawJurnal) {
          if (r is! Map) continue;
          final kode = (r['kode'] ?? r['kodeAkun'] ?? r['account_code'] ?? r['akunKode'] ?? '').toString().trim();
          final nama = (r['akun'] ?? r['namaAkun'] ?? coaMap[kode]?.nama ?? kode).toString();
          if (kode.isNotEmpty) {
            coaMap.putIfAbsent(kode, () => CoaAccount(kode: kode, nama: nama, kategori: mapCategory(null, kode, nama)));
          }
          entries.add(JournalEntry(
            tanggal: (r['tanggal'] ?? r['date'] ?? '').toString(),
            bukti: (r['bukti'] ?? r['noBukti'] ?? r['voucherNo'] ?? r['voucher'] ?? r['ref'] ?? '-').toString(),
            unit: (r['unit'] ?? r['unitUsaha'] ?? 'Umum').toString(),
            kode: kode,
            akun: nama,
            keterangan: (r['keterangan'] ?? r['uraian'] ?? r['desc'] ?? '').toString(),
            debit: (r['debit'] ?? r['debet'] ?? 0) is num ? ((r['debit'] ?? r['debet'] ?? 0) as num).toDouble() : double.tryParse((r['debit'] ?? r['debet'] ?? '0').toString()) ?? 0,
            kredit: (r['kredit'] ?? r['credit'] ?? 0) is num ? ((r['kredit'] ?? r['credit'] ?? 0) as num).toDouble() : double.tryParse((r['kredit'] ?? r['credit'] ?? '0').toString()) ?? 0,
          ));
        }
      }
    }

    entries.sort((a, b) {
      final c = a.tanggal.compareTo(b.tanggal);
      return c != 0 ? c : a.bukti.compareTo(b.bukti);
    });

    setState(() {
      _sourceName = sourceName;
      _coa = coaMap;
      _allJurnal = entries;
      _selectedUnit = 'ALL';
      _selectedMonth = 'ALL';
      _navIndex = 0;
      _recompute();
    });
  }

  void _recompute() {
    _filtered = _allJurnal.where((j) {
      final okU = _selectedUnit == 'ALL' || j.unit == _selectedUnit;
      final okM = _selectedMonth == 'ALL' || j.monthKey == _selectedMonth;
      return okU && okM;
    }).toList();

    final saldoMap = <String, AccountBalance>{};
    double totalDebit = 0, totalKredit = 0;
    int missingVoucherCount = 0;

    for (final r in _filtered) {
      totalDebit += r.debit;
      totalKredit += r.kredit;
      if (r.bukti.trim().isEmpty || r.bukti.trim() == '-') missingVoucherCount++;
      final acc = _coa[r.kode] ?? CoaAccount(kode: r.kode, nama: r.akun, kategori: mapCategory(null, r.kode, r.akun));
      final ab = saldoMap.putIfAbsent(r.kode, () => AccountBalance(acc));
      ab.debit += r.debit;
      ab.kredit += r.kredit;
    }

    double totalAset = 0, totalKewajiban = 0, totalEkuitas = 0, totalPendapatan = 0, totalBeban = 0, totalKas = 0, totalPiutang = 0;
    final listAset = <AccountBalance>[];
    final listKewajiban = <AccountBalance>[];
    final listEkuitas = <AccountBalance>[];
    final listPendapatan = <AccountBalance>[];
    final listBeban = <AccountBalance>[];

    for (final ab in saldoMap.values) {
      final cat = ab.account.kategori;
      final lower = ab.account.nama.toLowerCase();
      if (cat == 'ASET') {
        ab.saldo = ab.debit - ab.kredit;
        totalAset += ab.saldo;
        if (lower.contains('kas') || lower.contains('bank')) totalKas += ab.saldo;
        if (lower.contains('piutang')) totalPiutang += ab.saldo;
        listAset.add(ab);
      } else if (cat == 'KEWAJIBAN') {
        ab.saldo = ab.kredit - ab.debit;
        totalKewajiban += ab.saldo;
        listKewajiban.add(ab);
      } else if (cat == 'EKUITAS') {
        ab.saldo = ab.kredit - ab.debit;
        totalEkuitas += ab.saldo;
        listEkuitas.add(ab);
      } else if (cat == 'PENDAPATAN') {
        ab.saldo = ab.kredit - ab.debit;
        totalPendapatan += ab.saldo;
        listPendapatan.add(ab);
      } else if (cat == 'BEBAN') {
        ab.saldo = ab.debit - ab.kredit;
        totalBeban += ab.saldo;
        listBeban.add(ab);
      }
    }

    final shu = totalPendapatan - totalBeban;
    final margin = totalPendapatan > 0 ? shu / totalPendapatan : 0.0;
    final totalPasiva = totalKewajiban + totalEkuitas + shu;
    final neracaSelisih = totalAset - totalPasiva;
    final months = _filtered.map((e) => e.monthKey).where((m) => m != 'Tidak Diketahui').toSet().toList()..sort();
    final periodeLabel = months.isEmpty ? 'Kosong' : months.length == 12 ? '12 bln lengkap' : '${months.length} bln aktif';
    final journalBalanced = (totalDebit - totalKredit).abs() < 1;
    final neracaBalanced = neracaSelisih.abs() < 1;

    final report = ExecutiveAnalysisEngine.evaluate(
      totalAset: totalAset,
      totalKewajiban: totalKewajiban,
      totalEkuitas: totalEkuitas,
      totalPendapatan: totalPendapatan,
      totalBeban: totalBeban,
      totalKas: totalKas,
      totalPiutang: totalPiutang,
      shu: shu,
      margin: margin,
      neracaBalanced: neracaBalanced,
      journalBalanced: journalBalanced,
      monthCount: months.length,
      expenseBreakdown: listBeban.map((e) => MapEntry(e.account.nama, e.saldo)).toList(),
      missingVoucherCount: missingVoucherCount,
    );

    _summary = ComputedSummary(
      totalDebit: totalDebit,
      totalKredit: totalKredit,
      journalBalanced: journalBalanced,
      totalAset: totalAset,
      totalKewajiban: totalKewajiban,
      totalEkuitas: totalEkuitas,
      totalPendapatan: totalPendapatan,
      totalBeban: totalBeban,
      totalKas: totalKas,
      totalPiutang: totalPiutang,
      shu: shu,
      margin: margin,
      totalPasiva: totalPasiva,
      neracaSelisih: neracaSelisih,
      neracaBalanced: neracaBalanced,
      months: months,
      periodeLabel: periodeLabel,
      listAset: listAset,
      listKewajiban: listKewajiban,
      listEkuitas: listEkuitas,
      listPendapatan: listPendapatan,
      listBeban: listBeban,
      report: report,
    );
  }

  void _showAuditSheet(String title, String subtitle, List<JournalEntry> rows) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: kSurface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(color: kInk, fontWeight: FontWeight.w700, fontSize: 16)),
            const SizedBox(height: 2),
            Text('$subtitle • ${rows.length} baris jurnal', style: const TextStyle(fontSize: 12, color: kMuted)),
          ],
        ),
        content: SizedBox(
          width: 820,
          height: 430,
          child: rows.isEmpty
              ? const Center(child: Text('Tidak ada transaksi terkait.', style: TextStyle(color: kMuted)))
              : SingleChildScrollView(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: DataTable(
                      headingRowColor: WidgetStateProperty.all(kEmeraldSoft),
                      columns: const [
                        DataColumn(label: Text('Tanggal')),
                        DataColumn(label: Text('No. Bukti')),
                        DataColumn(label: Text('Unit')),
                        DataColumn(label: Text('Akun')),
                        DataColumn(label: Text('Keterangan')),
                        DataColumn(label: Text('Debit'), numeric: true),
                        DataColumn(label: Text('Kredit'), numeric: true),
                      ],
                      rows: rows.map((r) => DataRow(cells: [
                        DataCell(Text(r.tanggal)),
                        DataCell(Text(r.bukti, style: const TextStyle(fontWeight: FontWeight.w600, color: kEmerald))),
                        DataCell(Text(r.unit)),
                        DataCell(Text('${r.kode} • ${r.akun}')),
                        DataCell(Text(r.keterangan)),
                        DataCell(Text(r.debit > 0 ? fmtRp(r.debit) : '-')),
                        DataCell(Text(r.kredit > 0 ? fmtRp(r.kredit) : '-')),
                      ])).toList(),
                    ),
                  ),
                ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Tutup')),
        ],
      ),
    );
  }

  Future<void> _printPdfReport() async {
    final s = _summary;
    if (s == null) return;

    final doc = pw.Document();
    final tglCetak = DateFormat('dd MMMM yyyy').format(DateTime.now());
    final unitLabel = _selectedUnit == 'ALL' ? 'Semua Unit (Konsolidasi)' : _selectedUnit;
    final periodeLabel = _selectedMonth == 'ALL' ? 'Semua Bulan' : _selectedMonth;

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        build: (context) => [
          pw.Container(
            padding: const pw.EdgeInsets.only(bottom: 10),
            decoration: const pw.BoxDecoration(
              border: pw.Border(bottom: pw.BorderSide(color: PdfColors.teal900, width: 2)),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text('LAPORAN EKSEKUTIF KEUANGAN BUMDes PUNDUNG WANGI',
                    style: pw.TextStyle(fontSize: 15, fontWeight: pw.FontWeight.bold, color: PdfColors.teal900)),
                pw.SizedBox(height: 2),
                pw.Text('Desa Kepundungan, Kecamatan Srono, Kabupaten Banyuwangi',
                    style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700)),
                pw.SizedBox(height: 4),
                pw.Text('Unit: $unitLabel   |   Periode: $periodeLabel   |   Skor Kesehatan: ${s.report.healthScore}/100   |   Dicetak: $tglCetak',
                    style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey800)),
              ],
            ),
          ),
          pw.SizedBox(height: 12),
          pw.Container(
            padding: const pw.EdgeInsets.all(10),
            decoration: pw.BoxDecoration(
              color: PdfColors.grey100,
              borderRadius: pw.BorderRadius.circular(4),
            ),
            child: pw.Text('Ringkasan Eksekutif: ${s.report.headline}',
                style: pw.TextStyle(fontSize: 9.5, fontStyle: pw.FontStyle.italic, color: PdfColors.grey900)),
          ),
          pw.SizedBox(height: 14),
          pw.Text('1. INDIKATOR UTAMA', style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold, color: PdfColors.teal900)),
          pw.SizedBox(height: 6),
          pw.Table.fromTextArray(
            headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9, color: PdfColors.white),
            headerDecoration: const pw.BoxDecoration(color: PdfColors.teal900),
            cellStyle: const pw.TextStyle(fontSize: 9),
            headers: ['Indikator', 'Nilai / Status', 'Keterangan'],
            data: [
              ['Total Pendapatan', fmtRp(s.totalPendapatan), 'Akun kategori 4xx'],
              ['Total Beban', fmtRp(s.totalBeban), 'BOPO: ${fmtPct(s.report.bopo)}'],
              ['SHU Bersih', fmtRp(s.shu), 'Margin: ${fmtPct(s.margin)}'],
              ['Kas & Bank', fmtRp(s.totalKas), 'Runway: ${s.report.runwayMonths >= 99 ? ">12 bln" : "${s.report.runwayMonths.toStringAsFixed(1)} bln"}'],
              ['Total Aset', fmtRp(s.totalAset), 'Aktiva'],
              ['Kewajiban', fmtRp(s.totalKewajiban), 'DER: ${fmtPct(s.report.der)}'],
              ['Status Neraca', s.neracaBalanced ? 'Seimbang' : 'Selisih', s.neracaBalanced ? 'Aktiva = Pasiva' : fmtRp(s.neracaSelisih)],
              ['Pemeriksaan Piutang', s.totalPiutang != 0 ? 'Verifikasi' : 'Nihil', fmtRp(s.totalPiutang)],
            ],
          ),
          pw.SizedBox(height: 14),
          pw.Text('2. LABA RUGI (BERBASIS COA)', style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold, color: PdfColors.teal900)),
          pw.SizedBox(height: 6),
          pw.Table.fromTextArray(
            headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9, color: PdfColors.white),
            headerDecoration: const pw.BoxDecoration(color: PdfColors.teal800),
            cellStyle: const pw.TextStyle(fontSize: 9),
            headers: ['Kode', 'Nama Akun', 'Kelompok', 'Jumlah'],
            data: [
              ...s.listPendapatan.map((a) => [a.account.kode, a.account.nama, 'Pendapatan', fmtRp(a.saldo)]),
              ['-', 'TOTAL PENDAPATAN', '', fmtRp(s.totalPendapatan)],
              ...s.listBeban.map((a) => [a.account.kode, a.account.nama, 'Beban', fmtRp(a.saldo)]),
              ['-', 'TOTAL BEBAN', '', fmtRp(s.totalBeban)],
              ['-', 'SISA HASIL USAHA (SHU)', '', fmtRp(s.shu)],
            ],
          ),
          pw.SizedBox(height: 14),
          pw.Text('3. NERACA RINGKAS', style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold, color: PdfColors.teal900)),
          pw.SizedBox(height: 6),
          pw.Table.fromTextArray(
            headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9, color: PdfColors.white),
            headerDecoration: const pw.BoxDecoration(color: PdfColors.teal800),
            cellStyle: const pw.TextStyle(fontSize: 9),
            headers: ['Kode', 'Nama Akun', 'Kelompok', 'Saldo'],
            data: [
              ...s.listAset.map((a) => [a.account.kode, a.account.nama, 'Aset', fmtRp(a.saldo)]),
              ['-', 'TOTAL ASET', '', fmtRp(s.totalAset)],
              ...s.listKewajiban.map((a) => [a.account.kode, a.account.nama, 'Kewajiban', fmtRp(a.saldo)]),
              ...s.listEkuitas.map((a) => [a.account.kode, a.account.nama, 'Ekuitas', fmtRp(a.saldo)]),
              ['-', 'SHU Berjalan', 'Ekuitas', fmtRp(s.shu)],
              ['-', 'TOTAL KEWAJIBAN & EKUITAS', '', fmtRp(s.totalPasiva)],
            ],
          ),
          pw.SizedBox(height: 14),
          pw.Text('4. POIN PEMBAHASAN MUSDES', style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold, color: PdfColors.teal900)),
          pw.SizedBox(height: 4),
          ...s.report.musdesTalkingPoints.map((p) => pw.Bullet(text: p, style: const pw.TextStyle(fontSize: 9))),
        ],
      ),
    );

    await Printing.layoutPdf(
      name: 'Laporan_Eksekutif_BUMDes_PundungWangi.pdf',
      onLayout: (PdfPageFormat format) async => doc.save(),
    );
  }

  void _openPresentationMode() {
    if (_summary == null) return;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PresentationScreen(
          summary: _summary!,
          journalCount: _filtered.length,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hasData = _summary != null;
    final units = ['ALL', ...(_allJurnal.map((e) => e.unit).toSet().toList()..sort())];
    final months = ['ALL', ...(_allJurnal.map((e) => e.monthKey).toSet().toList()..sort())];

    return Scaffold(
      body: Column(
        children: [
          _buildMinimalTopBar(hasData),
          if (hasData && _showFilters) _buildFilterStrip(units, months),
          Expanded(
            child: hasData ? _buildMainContent() : _buildWelcomeState(),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // TOP BAR MINIMALIS (HANYA KONTROL INTI)
  // ==========================================
  Widget _buildMinimalTopBar(bool hasData) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      decoration: const BoxDecoration(
        color: kSurface,
        border: Border(bottom: BorderSide(color: kLine)),
      ),
      child: Row(
        children: [
          // Brand Emblem
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [kEmerald, kEmeraldDeep],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: kGold, width: 1.5),
            ),
            child: const Icon(Icons.account_balance_rounded, color: kGoldLight, size: 20),
          ),
          const SizedBox(width: 12),
          const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('BUMDes Pundung Wangi', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: kInk, letterSpacing: -0.2)),
              Text('Executive Financial Analytics • Offline Read-Only', style: TextStyle(fontSize: 11, color: kMuted)),
            ],
          ),
          const Spacer(),
          if (hasData) ...[
            _navPill(0, 'Ringkasan'),
            const SizedBox(width: 6),
            _navPill(1, 'Laporan'),
            const SizedBox(width: 6),
            _navPill(2, 'Audit'),
            const SizedBox(width: 16),
            IconButton(
              tooltip: 'Filter Unit & Periode',
              onPressed: () => setState(() => _showFilters = !_showFilters),
              icon: Icon(Icons.tune_rounded, color: _showFilters ? kEmerald : kMuted, size: 20),
            ),
            IconButton(
              tooltip: 'Cetak / Simpan PDF',
              onPressed: _printPdfReport,
              icon: const Icon(Icons.picture_as_pdf_outlined, color: kInk, size: 20),
            ),
            IconButton(
              tooltip: 'Mode Presentasi Musdes',
              onPressed: _openPresentationMode,
              icon: const Icon(Icons.slideshow_rounded, color: kGold, size: 22),
            ),
            const SizedBox(width: 6),
          ],
          ElevatedButton.icon(
            onPressed: _pickJsonFile,
            style: ElevatedButton.styleFrom(
              backgroundColor: kEmerald,
              foregroundColor: Colors.white,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            icon: const Icon(Icons.upload_file_rounded, size: 17),
            label: const Text('Impor JSON', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }

  Widget _navPill(int index, String label) {
    final active = _navIndex == index;
    return InkWell(
      onTap: () => setState(() => _navIndex = index),
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: active ? kEmeraldSoft : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: active ? FontWeight.w700 : FontWeight.w500,
            color: active ? kEmerald : kMuted,
          ),
        ),
      ),
    );
  }

  Widget _buildFilterStrip(List<String> units, List<String> months) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      decoration: const BoxDecoration(
        color: Color(0xFFFDFDFB),
        border: Border(bottom: BorderSide(color: kLine)),
      ),
      child: Wrap(
        spacing: 20,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Unit: ', style: TextStyle(fontSize: 12, color: kMuted, fontWeight: FontWeight.w600)),
              DropdownButton<String>(
                value: _selectedUnit,
                underline: const SizedBox.shrink(),
                style: const TextStyle(fontSize: 13, color: kInk, fontWeight: FontWeight.w600),
                items: units.map((u) => DropdownMenuItem(value: u, child: Text(u == 'ALL' ? 'Semua Unit (Konsolidasi)' : u))).toList(),
                onChanged: (v) {
                  if (v == null) return;
                  setState(() {
                    _selectedUnit = v;
                    _recompute();
                  });
                },
              ),
            ],
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Periode: ', style: TextStyle(fontSize: 12, color: kMuted, fontWeight: FontWeight.w600)),
              DropdownButton<String>(
                value: _selectedMonth,
                underline: const SizedBox.shrink(),
                style: const TextStyle(fontSize: 13, color: kInk, fontWeight: FontWeight.w600),
                items: months.map((m) => DropdownMenuItem(value: m, child: Text(m == 'ALL' ? 'Semua Bulan' : m))).toList(),
                onChanged: (v) {
                  if (v == null) return;
                  setState(() {
                    _selectedMonth = v;
                    _recompute();
                  });
                },
              ),
            ],
          ),
          Text('Sumber: $_sourceName • ${_filtered.length} baris jurnal', style: const TextStyle(fontSize: 12, color: kMuted)),
        ],
      ),
    );
  }

  // ==========================================
  // LAYAR AWAL (CLEAN & PRO)
  // ==========================================
  Widget _buildWelcomeState() {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: Card(
          margin: const EdgeInsets.all(24),
          child: Padding(
            padding: const EdgeInsets.all(36),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: kEmeraldSoft,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: kGold.withOpacity(0.5)),
                  ),
                  child: const Icon(Icons.insights_rounded, size: 32, color: kEmerald),
                ),
                const SizedBox(height: 18),
                const Text(
                  'Executive Financial Briefing',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: kInk, letterSpacing: -0.3),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Impor file backup JSON dari pembukuan BUMDes Pundung Wangi untuk membaca skor kesehatan, deteksi anomali, rasio efisiensi, dan laporan siap Musdes.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13.5, color: kMuted, height: 1.5),
                ),
                const SizedBox(height: 26),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    ElevatedButton.icon(
                      onPressed: _pickJsonFile,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: kEmerald,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      icon: const Icon(Icons.folder_open_rounded, size: 18),
                      label: const Text('Pilih File JSON'),
                    ),
                    const SizedBox(width: 12),
                    OutlinedButton.icon(
                      onPressed: _loadSampleData,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: kEmerald,
                        side: const BorderSide(color: kLine),
                        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      icon: const Icon(Icons.play_arrow_rounded, size: 18),
                      label: const Text('Lihat Contoh'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMainContent() {
    switch (_navIndex) {
      case 0:
        return _buildRingkasanView(_summary!);
      case 1:
        return _buildLaporanView(_summary!);
      default:
        return _buildAuditView();
    }
  }

  // ==========================================
  // VIEW 1: RINGKASAN EKSEKUTIF
  // ==========================================
  Widget _buildRingkasanView(ComputedSummary s) {
    final r = s.report;
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        // HERO EXECUTIVE CARD
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [kEmeraldDeep, kEmerald],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                flex: 3,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.12),
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Text(
                            s.neracaBalanced ? 'NERACA SEIMBANG' : 'PERLU REKONSILIASI',
                            style: const TextStyle(color: kGoldLight, fontSize: 10.5, fontWeight: FontWeight.w700, letterSpacing: 0.6),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(s.periodeLabel, style: TextStyle(color: Colors.white.withOpacity(0.75), fontSize: 12)),
                      ],
                    ),
                    const SizedBox(height: 12),
                    const Text('Sisa Hasil Usaha (SHU)', style: TextStyle(color: Colors.white70, fontSize: 13)),
                    const SizedBox(height: 4),
                    Text(
                      fmtRp(s.shu),
                      style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.w700, letterSpacing: -0.5),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      r.headline,
                      style: TextStyle(color: Colors.white.withOpacity(0.88), fontSize: 13, height: 1.45),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 24),
              // HEALTH SCORE BADGE
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 16),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: kGold.withOpacity(0.5)),
                ),
                child: Column(
                  children: [
                    const Text('Skor Kesehatan', style: TextStyle(color: Colors.white70, fontSize: 11)),
                    const SizedBox(height: 4),
                    Text(
                      '${r.healthScore}',
                      style: const TextStyle(color: kGoldLight, fontSize: 34, fontWeight: FontWeight.w800),
                    ),
                    const Text('dari 100', style: TextStyle(color: Colors.white54, fontSize: 11)),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // 4 KPI BERSIH
        LayoutBuilder(
          builder: (context, constraints) {
            final width = (constraints.maxWidth - 36) / 4;
            final cardW = max(180.0, width);
            return Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                _metricCard(cardW, 'Pendapatan', fmtRp(s.totalPendapatan), 'Margin ${fmtPct(s.margin)}', Icons.trending_up_rounded,
                    () => _showAuditSheet('Telusur Pendapatan', 'Kategori 4xx', _filtered.where((x) => _coa[x.kode]?.kategori == 'PENDAPATAN').toList())),
                _metricCard(cardW, 'Beban Operasional', fmtRp(s.totalBeban), 'BOPO ${fmtPct(r.bopo)}', Icons.pie_chart_outline_rounded,
                    () => _showAuditSheet('Telusur Beban', 'Kategori 5xx', _filtered.where((x) => _coa[x.kode]?.kategori == 'BEBAN').toList())),
                _metricCard(cardW, 'Kas & Bank', fmtRp(s.totalKas), r.runwayMonths >= 99 ? 'Runway >12 bln' : 'Runway ${r.runwayMonths.toStringAsFixed(1)} bln', Icons.account_balance_wallet_outlined,
                    () => _showAuditSheet('Telusur Kas & Bank', 'Akun kas/bank', _filtered.where((x) => x.akun.toLowerCase().contains('kas') || x.akun.toLowerCase().contains('bank')).toList())),
                _metricCard(cardW, 'Total Aset', fmtRp(s.totalAset), 'Kewajiban ${fmtCompact(s.totalKewajiban)}', Icons.shield_outlined,
                    () => _showAuditSheet('Telusur Aset', 'Kategori 1xx', _filtered.where((x) => _coa[x.kode]?.kategori == 'ASET').toList())),
              ],
            );
          },
        ),
        const SizedBox(height: 16),

        // 4 INDIKATOR KONDISI KEUANGAN
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Indikator Kondisi Keuangan', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: kInk)),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    _statusTile('Neraca', s.neracaBalanced ? 'Seimbang' : 'Selisih', s.neracaBalanced ? kGood : kDanger, s.neracaBalanced ? kGoodBg : kDangerBg,
                        () => setState(() { _navIndex = 1; _reportSegment = 1; })),
                    _statusTile('Kewajiban', s.totalKewajiban > 0 ? 'Perlu perhatian' : 'Lunas / Nihil', s.totalKewajiban > 0 ? kWarn : kGood, s.totalKewajiban > 0 ? kWarnBg : kGoodBg,
                        () => _showAuditSheet('Kewajiban Belum Lunas', 'Kategori 2xx', _filtered.where((x) => _coa[x.kode]?.kategori == 'KEWAJIBAN').toList())),
                    _statusTile('Piutang', s.totalPiutang != 0 ? 'Verifikasi' : 'Nihil', s.totalPiutang != 0 ? kWarn : kGood, s.totalPiutang != 0 ? kWarnBg : kGoodBg,
                        () => _showAuditSheet('Pemeriksaan Piutang', 'Akun piutang', _filtered.where((x) => x.akun.toLowerCase().contains('piutang')).toList())),
                    _statusTile('Periode', s.periodeLabel, s.months.length == 12 ? kGood : kInfo, s.months.length == 12 ? kGoodBg : kInfoBg,
                        () => setState(() => _navIndex = 2)),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        // DUA KOLOM: GRAFIK & ANALISIS CERDAS
        LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth > 860;
            final chartCard = Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Arus Pendapatan vs Beban', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: kInk)),
                    const SizedBox(height: 4),
                    const Text('Hijau: Pendapatan  •  Emas: Beban Operasional', style: TextStyle(fontSize: 11.5, color: kMuted)),
                    const SizedBox(height: 18),
                    SizedBox(height: 230, child: _buildMonthlyChart()),
                  ],
                ),
              ),
            );

            final insightCard = Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.auto_awesome_outlined, size: 18, color: kGold),
                        SizedBox(width: 6),
                        Text('Temuan Analisis Otomatis', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: kInk)),
                      ],
                    ),
                    const SizedBox(height: 12),
                    ...r.insights.take(4).map(_insightRow),
                  ],
                ),
              ),
            );

            if (isWide) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 3, child: chartCard),
                  const SizedBox(width: 16),
                  Expanded(flex: 2, child: insightCard),
                ],
              );
            }
            return Column(children: [chartCard, const SizedBox(height: 16), insightCard]);
          },
        ),
      ],
    );
  }

  Widget _metricCard(double width, String label, String value, String sub, IconData icon, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        width: width,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: kSurface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: kLine),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(label, style: const TextStyle(fontSize: 12.5, color: kMuted, fontWeight: FontWeight.w500)),
                Icon(icon, size: 18, color: kEmerald),
              ],
            ),
            const SizedBox(height: 10),
            Text(value, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700, color: kInk, letterSpacing: -0.3)),
            const SizedBox(height: 4),
            Text(sub, style: const TextStyle(fontSize: 11.5, color: kGold, fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }

  Widget _statusTile(String title, String badge, Color fg, Color bg, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        width: 215,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: BoxDecoration(
          color: const Color(0xFFFAFBF9),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: kLine),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: kInk)),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(99)),
              child: Text(badge, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: fg)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _insightRow(ExecutiveInsight ins) {
    final Color c = ins.level == 'danger' ? kDanger : ins.level == 'warn' ? kWarn : ins.level == 'good' ? kGood : kInfo;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 8,
            height: 8,
            margin: const EdgeInsets.only(top: 5, right: 10),
            decoration: BoxDecoration(color: c, shape: BoxShape.circle),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(ins.title, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: kInk)),
                const SizedBox(height: 1),
                Text(ins.detail, style: const TextStyle(fontSize: 12, color: kMuted, height: 1.35)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMonthlyChart() {
    final byMonth = <String, List<double>>{};
    for (final r in _filtered) {
      final m = r.monthKey;
      final cat = _coa[r.kode]?.kategori ?? mapCategory(null, r.kode, r.akun);
      byMonth.putIfAbsent(m, () => [0, 0]);
      if (cat == 'PENDAPATAN') byMonth[m]![0] += (r.kredit - r.debit);
      if (cat == 'BEBAN') byMonth[m]![1] += (r.debit - r.kredit);
    }
    final labels = byMonth.keys.toList()..sort();
    if (labels.isEmpty) return const Center(child: Text('Belum ada data bulanan.', style: TextStyle(color: kMuted)));

    double maxY = 1000;
    for (final l in labels) {
      maxY = max(maxY, max(byMonth[l]![0], byMonth[l]![1]));
    }

    return BarChart(
      BarChartData(
        maxY: maxY * 1.25,
        gridData: FlGridData(
          drawVerticalLine: false,
          getDrawingHorizontalLine: (_) => const FlLine(color: kLine, strokeWidth: 1),
        ),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 56,
              getTitlesWidget: (v, _) => Text(fmtCompact(v), style: const TextStyle(fontSize: 10, color: kMuted)),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (v, _) {
                final i = v.toInt();
                if (i < 0 || i >= labels.length) return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(labels[i], style: const TextStyle(fontSize: 10.5, color: kMuted)),
                );
              },
            ),
          ),
        ),
        barGroups: List.generate(labels.length, (i) {
          final pair = byMonth[labels[i]]!;
          return BarChartGroupData(
            x: i,
            barsSpace: 4,
            barRods: [
              BarChartRodData(toY: max(0, pair[0]), color: kEmerald, width: 14, borderRadius: const BorderRadius.vertical(top: Radius.circular(4))),
              BarChartRodData(toY: max(0, pair[1]), color: kGold, width: 14, borderRadius: const BorderRadius.vertical(top: Radius.circular(4))),
            ],
          );
        }),
      ),
    );
  }

  // ==========================================
  // VIEW 2: LAPORAN (SEGMENTED)
  // ==========================================
  Widget _buildLaporanView(ComputedSummary s) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: SegmentedButton<int>(
            segments: const [
              ButtonSegment(value: 0, label: Text('Laba Rugi')),
              ButtonSegment(value: 1, label: Text('Neraca')),
              ButtonSegment(value: 2, label: Text('Rasio')),
            ],
            selected: {_reportSegment},
            onSelectionChanged: (sel) => setState(() => _reportSegment = sel.first),
          ),
        ),
        const SizedBox(height: 16),
        if (_reportSegment == 0)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Laporan Laba Rugi (Berbasis COA)', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: kInk)),
                  const SizedBox(height: 10),
                  _sectionLabel('PENDAPATAN'),
                  ...s.listPendapatan.map(_accountTile),
                  _sumRow('Total Pendapatan', s.totalPendapatan),
                  _sectionLabel('BEBAN OPERASIONAL'),
                  ...s.listBeban.map(_accountTile),
                  _sumRow('Total Beban', s.totalBeban),
                  _sumRow('SISA HASIL USAHA (SHU)', s.shu, highlight: true),
                ],
              ),
            ),
          )
        else if (_reportSegment == 1)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Neraca Ringkas (Posisi Keuangan)', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: kInk)),
                  const SizedBox(height: 10),
                  _sectionLabel('ASET (AKTIVA)'),
                  ...s.listAset.map(_accountTile),
                  _sumRow('Total Aset', s.totalAset, highlight: true),
                  _sectionLabel('KEWAJIBAN & EKUITAS (PASIVA)'),
                  ...s.listKewajiban.map(_accountTile),
                  ...s.listEkuitas.map(_accountTile),
                  ListTile(
                    dense: true,
                    title: const Text('SHU Periode Berjalan', style: TextStyle(fontSize: 13)),
                    trailing: Text(fmtRp(s.shu), style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                  ),
                  _sumRow('Total Kewajiban & Ekuitas', s.totalPasiva, highlight: true),
                ],
              ),
            ),
          )
        else
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Wrap(
                spacing: 16,
                runSpacing: 16,
                children: [
                  _ratioBox('Margin SHU', fmtPct(s.margin), 'Efisiensi laba bersih'),
                  _ratioBox('BOPO', fmtPct(s.report.bopo), 'Beban thd pendapatan'),
                  _ratioBox('ROA', fmtPct(s.report.roa), 'Imbal hasil aset'),
                  _ratioBox('DER', fmtPct(s.report.der), 'Utang thd ekuitas'),
                  _ratioBox('Runway Kas', s.report.runwayMonths >= 99 ? '>12 bln' : '${s.report.runwayMonths.toStringAsFixed(1)} bln', 'Ketahanan kas'),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _ratioBox(String label, String value, String desc) {
    return Container(
      width: 190,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: kEmeraldSoft, borderRadius: BorderRadius.circular(10)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 12, color: kEmerald, fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          Text(value, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: kInk)),
          const SizedBox(height: 2),
          Text(desc, style: const TextStyle(fontSize: 11, color: kMuted)),
        ],
      ),
    );
  }

  Widget _sectionLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(top: 12, bottom: 4),
      child: Text(text, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: kMuted, letterSpacing: 0.6)),
    );
  }

  Widget _accountTile(AccountBalance ab) {
    return ListTile(
      dense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 4),
      onTap: () => _showAuditSheet(
        '${ab.account.kode} — ${ab.account.nama}',
        'Rincian transaksi pembentuk saldo',
        _filtered.where((x) => x.kode == ab.account.kode).toList(),
      ),
      title: Text('${ab.account.kode}  ${ab.account.nama}', style: const TextStyle(fontSize: 13, color: kInk)),
      trailing: Text(fmtRp(ab.saldo), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: kInk)),
    );
  }

  Widget _sumRow(String label, double value, {bool highlight = false}) {
    return Container(
      margin: const EdgeInsets.only(top: 4),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
      decoration: BoxDecoration(
        color: highlight ? kEmeraldSoft : const Color(0xFFF6F7F4),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: highlight ? kEmeraldDeep : kInk)),
          Text(fmtRp(value), style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: highlight ? kEmeraldDeep : kInk)),
        ],
      ),
    );
  }

  // ==========================================
  // VIEW 3: AUDIT & JURNAL
  // ==========================================
  Widget _buildAuditView() {
    final q = _searchQuery.toLowerCase();
    final rows = _filtered.where((r) {
      if (q.isEmpty) return true;
      return '${r.tanggal} ${r.bukti} ${r.unit} ${r.kode} ${r.akun} ${r.keterangan}'.toLowerCase().contains(q);
    }).toList();

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Card(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(14),
              child: TextField(
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search_rounded, size: 20, color: kMuted),
                  hintText: 'Cari nomor bukti (BKM/BKK/BM), keterangan, atau akun...',
                  filled: true,
                  fillColor: kBg,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                  isDense: true,
                ),
                onChanged: (v) => setState(() => _searchQuery = v),
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: DataTable(
                    headingRowColor: WidgetStateProperty.all(kEmeraldSoft),
                    columns: const [
                      DataColumn(label: Text('Tanggal')),
                      DataColumn(label: Text('No. Bukti')),
                      DataColumn(label: Text('Unit')),
                      DataColumn(label: Text('Akun')),
                      DataColumn(label: Text('Uraian')),
                      DataColumn(label: Text('Debit'), numeric: true),
                      DataColumn(label: Text('Kredit'), numeric: true),
                    ],
                    rows: rows.map((r) => DataRow(cells: [
                      DataCell(Text(r.tanggal)),
                      DataCell(Text(r.bukti, style: const TextStyle(fontWeight: FontWeight.w600, color: kEmerald))),
                      DataCell(Text(r.unit)),
                      DataCell(Text('${r.kode} • ${r.akun}')),
                      DataCell(Text(r.keterangan)),
                      DataCell(Text(r.debit > 0 ? fmtRp(r.debit) : '-')),
                      DataCell(Text(r.kredit > 0 ? fmtRp(r.kredit) : '-')),
                    ])).toList(),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ==========================================
// MODE PRESENTASI MUSDES
// ==========================================
class PresentationScreen extends StatefulWidget {
  final ComputedSummary summary;
  final int journalCount;

  const PresentationScreen({
    super.key,
    required this.summary,
    required this.journalCount,
  });

  @override
  State<PresentationScreen> createState() => _PresentationScreenState();
}

class _PresentationScreenState extends State<PresentationScreen> {
  final _pageController = PageController();
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final s = widget.summary;
    final slides = <Widget>[
      _slide(
        'Laporan Keuangan BUMDes Pundung Wangi',
        s.report.headline,
        [
          _box('SHU Bersih', fmtRp(s.shu)),
          _box('Margin SHU', fmtPct(s.margin)),
          _box('Skor Kesehatan', '${s.report.healthScore} / 100'),
        ],
      ),
      _slide(
        'Posisi Kekayaan & Likuiditas',
        'Status Neraca: ${s.neracaBalanced ? "Seimbang" : "Selisih ${fmtRp(s.neracaSelisih)}"}',
        [
          _box('Kas & Bank', fmtRp(s.totalKas)),
          _box('Total Aset', fmtRp(s.totalAset)),
          _box('Kewajiban', fmtRp(s.totalKewajiban)),
        ],
      ),
      _slideBullets('Poin Pembahasan Musdes', s.report.musdesTalkingPoints),
    ];

    return Scaffold(
      backgroundColor: kEmeraldDeep,
      appBar: AppBar(
        backgroundColor: Colors.black26,
        foregroundColor: Colors.white,
        title: const Text('Presentasi Musdes', style: TextStyle(color: kGoldLight, fontSize: 15)),
        actions: [
          Center(child: Text('${_index + 1} / ${slides.length}  ', style: const TextStyle(color: Colors.white70))),
          IconButton(
            onPressed: _index > 0 ? () => _pageController.previousPage(duration: const Duration(milliseconds: 220), curve: Curves.easeOut) : null,
            icon: const Icon(Icons.arrow_back_rounded, color: kGoldLight),
          ),
          IconButton(
            onPressed: _index < slides.length - 1 ? () => _pageController.nextPage(duration: const Duration(milliseconds: 220), curve: Curves.easeOut) : null,
            icon: const Icon(Icons.arrow_forward_rounded, color: kGoldLight),
          ),
        ],
      ),
      body: PageView(
        controller: _pageController,
        onPageChanged: (i) => setState(() => _index = i),
        children: slides,
      ),
    );
  }

  Widget _slide(String title, String subtitle, List<Widget> boxes) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 920),
        child: Padding(
          padding: const EdgeInsets.all(36),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w700, color: kGoldLight)),
              const SizedBox(height: 12),
              Text(subtitle, style: const TextStyle(fontSize: 16, color: Colors.white70, height: 1.5)),
              const SizedBox(height: 28),
              Wrap(spacing: 16, runSpacing: 16, children: boxes),
            ],
          ),
        ),
      ),
    );
  }

  Widget _slideBullets(String title, List<String> points) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 860),
        child: Padding(
          padding: const EdgeInsets.all(36),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w700, color: kGoldLight)),
              const SizedBox(height: 20),
              ...points.map((p) => Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('•  ', style: TextStyle(color: kGoldLight, fontSize: 18, fontWeight: FontWeight.bold)),
                        Expanded(child: Text(p, style: const TextStyle(color: Colors.white, fontSize: 17, height: 1.45))),
                      ],
                    ),
                  )),
            ],
          ),
        ),
      ),
    );
  }

  Widget _box(String label, String value) {
    return Container(
      width: 260,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.07),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: kGold.withOpacity(0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: Colors.white70, fontSize: 13)),
          const SizedBox(height: 8),
          Text(value, style: const TextStyle(color: kGoldLight, fontSize: 22, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}
