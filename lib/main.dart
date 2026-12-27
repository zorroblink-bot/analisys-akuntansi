import 'dart:convert';
import 'dart:math';

import 'package:file_picker/file_picker.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

void main() {
  runApp(const BumdesDashboardApp());
}

// ==========================================
// TEMA BUMDes PUNDUNG WANGI (HIJAU & EMAS)
// ==========================================
const kGreenDark = Color(0xFF064E3B);
const kGreenDeep = Color(0xFF0F3D2E);
const kGreenMid = Color(0xFF047857);
const kGreenSoft = Color(0xFFECFDF5);
const kGold = Color(0xFFC59B27);
const kGoldSoft = Color(0xFFFEF9E7);
const kWarn = Color(0xFFD97706);
const kWarnBg = Color(0xFFFEF3C7);
const kDanger = Color(0xFFB91C1C);
const kDangerBg = Color(0xFFFEE2E2);
const kInfo = Color(0xFF1D4ED8);
const kInfoBg = Color(0xFFDBEAFE);

class BumdesDashboardApp extends StatelessWidget {
  const BumdesDashboardApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Dashboard BUMDes Pundung Wangi',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: kGreenDark,
          primary: kGreenDark,
          secondary: kGold,
        ),
        scaffoldBackgroundColor: const Color(0xFFF4F7F5),
        appBarTheme: const AppBarTheme(
          backgroundColor: kGreenDeep,
          foregroundColor: Colors.white,
          elevation: 2,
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
  final String kategori; // ASET, KEWAJIBAN, EKUITAS, PENDAPATAN, BEBAN, LAINNYA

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
  });
}

// ==========================================
// HELPER FORMAT & KATEGORI
// ==========================================
final _rpFormatter = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);

String fmtRp(double value) => _rpFormatter.format(value.round());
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
// DATA CONTOH BUMDes PUNDUNG WANGI
// ==========================================
const String kSampleJson = '''
{
  "coa": [
    {"kode": "1-1101", "nama": "Kas Tunai", "kategori": "ASET"},
    {"kode": "1-1102", "nama": "Kas Bank / Unit", "kategori": "ASET"},
    {"kode": "1-1201", "nama": "Piutang Usaha", "kategori": "ASET"},
    {"kode": "2-1201", "nama": "Utang Usaha / Akrual", "kategori": "KEWAJIBAN"},
    {"kode": "3-1101", "nama": "Modal / Penyertaan", "kategori": "EKUITAS"},
    {"kode": "4-1101", "nama": "Pendapatan Usaha", "kategori": "PENDAPATAN"},
    {"kode": "5-1101", "nama": "Beban Operasional", "kategori": "BEBAN"},
    {"kode": "5-1102", "nama": "Fee Penagih", "kategori": "BEBAN"},
    {"kode": "5-1104", "nama": "Tagihan SKPTL", "kategori": "BEBAN"}
  ],
  "jurnal": [
    {"tanggal": "2026-01-05", "bukti": "BM-001/01/26", "unit": "BUMDes Pusat", "kode": "1-1102", "akun": "Kas Bank / Unit", "keterangan": "Saldo awal penyertaan modal desa", "debit": 50000000, "kredit": 0},
    {"tanggal": "2026-01-05", "bukti": "BM-001/01/26", "unit": "BUMDes Pusat", "kode": "3-1101", "akun": "Modal / Penyertaan", "keterangan": "Saldo awal penyertaan modal desa", "debit": 0, "kredit": 50000000},
    {"tanggal": "2026-02-20", "bukti": "001/BKM-SP/SP/II/2026", "unit": "Unit Layanan Sampah", "kode": "1-1101", "akun": "Kas Tunai", "keterangan": "Setoran Retribusi Sampah Bulan Berjalan", "debit": 6825000, "kredit": 0},
    {"tanggal": "2026-02-20", "bukti": "001/BKM-SP/SP/II/2026", "unit": "Unit Layanan Sampah", "kode": "4-1101", "akun": "Pendapatan Usaha", "keterangan": "Setoran Retribusi Sampah Bulan Berjalan", "debit": 0, "kredit": 6825000},
    {"tanggal": "2026-02-20", "bukti": "001/BKK-SP/SP/II/2026", "unit": "Unit Layanan Sampah", "kode": "5-1102", "akun": "Fee Penagih", "keterangan": "Honor Penagih Iuran", "debit": 817500, "kredit": 0},
    {"tanggal": "2026-02-20", "bukti": "001/BKK-SP/SP/II/2026", "unit": "Unit Layanan Sampah", "kode": "1-1101", "akun": "Kas Tunai", "keterangan": "Honor Penagih Iuran", "debit": 0, "kredit": 817500},
    {"tanggal": "2026-02-20", "bukti": "002/BKK-SP/SP/II/2026", "unit": "Unit Layanan Sampah", "kode": "5-1104", "akun": "Tagihan SKPTL", "keterangan": "Pembayaran SKPTL Januari", "debit": 5904000, "kredit": 0},
    {"tanggal": "2026-02-20", "bukti": "002/BKK-SP/SP/II/2026", "unit": "Unit Layanan Sampah", "kode": "1-1101", "akun": "Kas Tunai", "keterangan": "Pembayaran SKPTL Januari", "debit": 0, "kredit": 5904000}
  ]
}
''';

// ==========================================
// HALAMAN UTAMA DASHBOARD
// ==========================================
class DashboardHomePage extends StatefulWidget {
  const DashboardHomePage({super.key});

  @override
  State<DashboardHomePage> createState() => _DashboardHomePageState();
}

class _DashboardHomePageState extends State<DashboardHomePage> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  String _sourceName = '-';
  Map<String, CoaAccount> _coa = {};
  List<JournalEntry> _allJurnal = [];
  List<JournalEntry> _filtered = [];
  ComputedSummary? _summary;

  String _selectedUnit = 'ALL';
  String _selectedMonth = 'ALL';
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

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
    _parseAndLoad(kSampleJson, 'Data Contoh BUMDes Pundung Wangi');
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

    for (final r in _filtered) {
      totalDebit += r.debit;
      totalKredit += r.kredit;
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
    final periodeLabel = months.isEmpty ? 'Kosong' : months.length == 12 ? 'Lengkap (12 bln)' : '${months.length} bln aktif';

    _summary = ComputedSummary(
      totalDebit: totalDebit,
      totalKredit: totalKredit,
      journalBalanced: (totalDebit - totalKredit).abs() < 1,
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
      neracaBalanced: neracaSelisih.abs() < 1,
      months: months,
      periodeLabel: periodeLabel,
      listAset: listAset,
      listKewajiban: listKewajiban,
      listEkuitas: listEkuitas,
      listPendapatan: listPendapatan,
      listBeban: listBeban,
    );
  }

  void _showAuditDialog(String title, String subtitle, List<JournalEntry> rows) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(color: kGreenDeep, fontWeight: FontWeight.bold, fontSize: 16)),
            Text('$subtitle • ${rows.length} baris jurnal', style: const TextStyle(fontSize: 12, color: Colors.black54)),
          ],
        ),
        content: SizedBox(
          width: 780,
          height: 420,
          child: rows.isEmpty
              ? const Center(child: Text('Tidak ada data transaksi.'))
              : SingleChildScrollView(
                  scrollDirection: Axis.vertical,
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: DataTable(
                      headingRowColor: WidgetStateProperty.all(kGreenSoft),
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
                        DataCell(Text(r.bukti, style: const TextStyle(fontWeight: FontWeight.bold))),
                        DataCell(Text(r.unit)),
                        DataCell(Text('${r.kode} - ${r.akun}')),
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
    final tglCetak = DateFormat('dd MMMM yyyy', 'id_ID').format(DateTime.now());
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
                pw.Text('LAPORAN ANALISIS KEUANGAN BUMDes PUNDUNG WANGI',
                    style: pw.TextStyle(fontSize: 15, fontWeight: pw.FontWeight.bold, color: PdfColors.teal900)),
                pw.SizedBox(height: 3),
                pw.Text('Desa Kepundungan, Kecamatan Srono, Kabupaten Banyuwangi',
                    style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700)),
                pw.SizedBox(height: 4),
                pw.Text('Unit: $unitLabel   |   Periode: $periodeLabel   |   Dicetak: $tglCetak',
                    style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey800)),
              ],
            ),
          ),
          pw.SizedBox(height: 14),
          pw.Text('1. RINGKASAN KINERJA & INDIKATOR KONDISI KEUANGAN',
              style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold, color: PdfColors.teal900)),
          pw.SizedBox(height: 6),
          pw.Table.fromTextArray(
            headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9, color: PdfColors.white),
            headerDecoration: const pw.BoxDecoration(color: PdfColors.teal900),
            cellStyle: const pw.TextStyle(fontSize: 9),
            cellAlignment: pw.Alignment.centerLeft,
            headers: ['Indikator / Pos Keuangan', 'Nilai / Status', 'Keterangan'],
            data: [
              ['Total Pendapatan', fmtRp(s.totalPendapatan), 'Seluruh akun pendapatan'],
              ['Total Beban Operasional', fmtRp(s.totalBeban), 'Seluruh akun beban'],
              ['Sisa Hasil Usaha (SHU)', fmtRp(s.shu), 'Margin: ${fmtPct(s.margin)}'],
              ['Saldo Kas & Bank', fmtRp(s.totalKas), 'Likuiditas aktif'],
              ['Total Aset', fmtRp(s.totalAset), 'Aktiva'],
              ['Total Kewajiban', fmtRp(s.totalKewajiban), s.totalKewajiban > 0 ? 'Perlu perhatian' : 'Nihil / Lunas'],
              ['Neraca', s.neracaBalanced ? 'Seimbang' : 'Selisih', s.neracaBalanced ? 'Aktiva = Pasiva' : 'Selisih: ${fmtRp(s.neracaSelisih)}'],
              ['Pemeriksaan Piutang', s.totalPiutang != 0 ? 'Perlu verifikasi' : 'Nihil', fmtRp(s.totalPiutang)],
              ['Kelengkapan Periode', s.periodeLabel, s.months.isNotEmpty ? '${s.months.first} s.d. ${s.months.last}' : 'Kosong'],
            ],
          ),
          pw.SizedBox(height: 16),
          pw.Text('2. LAPORAN LABA RUGI (BERBASIS COA)',
              style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold, color: PdfColors.teal900)),
          pw.SizedBox(height: 6),
          pw.Table.fromTextArray(
            headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9, color: PdfColors.white),
            headerDecoration: const pw.BoxDecoration(color: PdfColors.teal800),
            cellStyle: const pw.TextStyle(fontSize: 9),
            headers: ['Kode', 'Nama Akun', 'Kategori', 'Jumlah (Rp)'],
            data: [
              ...s.listPendapatan.map((a) => [a.account.kode, a.account.nama, 'Pendapatan', fmtRp(a.saldo)]),
              ['-', 'TOTAL PENDAPATAN', '', fmtRp(s.totalPendapatan)],
              ...s.listBeban.map((a) => [a.account.kode, a.account.nama, 'Beban', fmtRp(a.saldo)]),
              ['-', 'TOTAL BEBAN', '', fmtRp(s.totalBeban)],
              ['-', 'SISA HASIL USAHA (SHU)', '', fmtRp(s.shu)],
            ],
          ),
          pw.SizedBox(height: 16),
          pw.Text('3. NERACA RINGKAS (POSISI KEUANGAN)',
              style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold, color: PdfColors.teal900)),
          pw.SizedBox(height: 6),
          pw.Table.fromTextArray(
            headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9, color: PdfColors.white),
            headerDecoration: const pw.BoxDecoration(color: PdfColors.teal800),
            cellStyle: const pw.TextStyle(fontSize: 9),
            headers: ['Kode', 'Nama Akun', 'Kelompok', 'Saldo (Rp)'],
            data: [
              ...s.listAset.map((a) => [a.account.kode, a.account.nama, 'Aset', fmtRp(a.saldo)]),
              ['-', 'TOTAL ASET', '', fmtRp(s.totalAset)],
              ...s.listKewajiban.map((a) => [a.account.kode, a.account.nama, 'Kewajiban', fmtRp(a.saldo)]),
              ...s.listEkuitas.map((a) => [a.account.kode, a.account.nama, 'Ekuitas', fmtRp(a.saldo)]),
              ['-', 'SHU Periode Berjalan', 'Ekuitas', fmtRp(s.shu)],
              ['-', 'TOTAL KEWAJIBAN & EKUITAS', '', fmtRp(s.totalPasiva)],
            ],
          ),
          pw.SizedBox(height: 18),
          pw.Text(
            'Sumber data: $_sourceName (${_filtered.length} baris jurnal). Dokumen dicetak otomatis dalam mode baca-saja.',
            style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey700),
          ),
        ],
      ),
    );

    await Printing.layoutPdf(
      name: 'Laporan_Keuangan_BUMDes_PundungWangi.pdf',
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
      appBar: AppBar(
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Dashboard Analisis BUMDes', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
            Text('BUMDes Pundung Wangi • Kec. Srono, Banyuwangi', style: TextStyle(fontSize: 11, color: Color(0xFFD1FAE5))),
          ],
        ),
        actions: [
          TextButton.icon(
            onPressed: _loadSampleData,
            icon: const Icon(Icons.auto_awesome, color: kGold, size: 18),
            label: const Text('Contoh', style: TextStyle(color: Colors.white)),
          ),
          ElevatedButton.icon(
            onPressed: _pickJsonFile,
            style: ElevatedButton.styleFrom(backgroundColor: kGold, foregroundColor: kGreenDeep),
            icon: const Icon(Icons.folder_open, size: 18),
            label: const Text('Impor JSON'),
          ),
          if (hasData) ...[
            IconButton(
              tooltip: 'Cetak / Simpan PDF',
              onPressed: _printPdfReport,
              icon: const Icon(Icons.picture_as_pdf, color: kGold),
            ),
            IconButton(
              tooltip: 'Mode Presentasi Musdes',
              onPressed: _openPresentationMode,
              icon: const Icon(Icons.slideshow, color: kGold),
            ),
          ],
          const SizedBox(width: 8),
        ],
        bottom: hasData
            ? TabBar(
                controller: _tabController,
                indicatorColor: kGold,
                labelColor: Colors.white,
                unselectedLabelColor: Colors.white70,
                isScrollable: true,
                tabs: const [
                  Tab(text: 'Ringkasan Eksekutif'),
                  Tab(text: 'Laba Rugi & Rasio'),
                  Tab(text: 'Neraca'),
                  Tab(text: 'Audit & Jurnal'),
                ],
              )
            : null,
      ),
      body: hasData ? _buildDashboardBody(units, months) : _buildEmptyState(),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: Card(
          margin: const EdgeInsets.all(24),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: kGold, width: 2),
          ),
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.analytics_outlined, size: 64, color: kGreenDark),
                const SizedBox(height: 12),
                const Text(
                  'Impor Backup JSON Akuntansi BUMDes',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: kGreenDeep),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Mode baca-saja (offline). Mendukung struktur multi-unit booksData / v5.22-patched serta telusur audit hingga nomor bukti asli.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.black54),
                ),
                const SizedBox(height: 24),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  alignment: WrapAlignment.center,
                  children: [
                    ElevatedButton.icon(
                      onPressed: _pickJsonFile,
                      style: ElevatedButton.styleFrom(backgroundColor: kGold, foregroundColor: kGreenDeep, padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12)),
                      icon: const Icon(Icons.upload_file),
                      label: const Text('Pilih File JSON'),
                    ),
                    OutlinedButton.icon(
                      onPressed: _loadSampleData,
                      icon: const Icon(Icons.play_arrow),
                      label: const Text('Gunakan Data Contoh'),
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

  Widget _buildDashboardBody(List<String> units, List<String> months) {
    final s = _summary!;
    return Column(
      children: [
        // FILTER BAR
        Container(
          color: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Wrap(
            spacing: 16,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Unit: ', style: TextStyle(fontWeight: FontWeight.w600)),
                  DropdownButton<String>(
                    value: _selectedUnit,
                    items: units.map((u) => DropdownMenuItem(value: u, child: Text(u == 'ALL' ? 'Semua Unit' : u))).toList(),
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
                  const Text('Bulan: ', style: TextStyle(fontWeight: FontWeight.w600)),
                  DropdownButton<String>(
                    value: _selectedMonth,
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
              Chip(
                backgroundColor: s.journalBalanced ? kGreenSoft : kDangerBg,
                label: Text(
                  s.journalBalanced ? 'Jurnal Seimbang' : 'Selisih: ${fmtRp(s.totalDebit - s.totalKredit)}',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: s.journalBalanced ? kGreenDark : kDanger,
                  ),
                ),
              ),
              Text('Sumber: $_sourceName (${_allJurnal.length} baris)', style: const TextStyle(fontSize: 12, color: Colors.black54)),
            ],
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: [
              _buildTabRingkasan(s),
              _buildTabLabaRugi(s),
              _buildTabNeraca(s),
              _buildTabAudit(),
            ],
          ),
        ),
      ],
    );
  }

  // --- TAB 1: RINGKASAN ---
  Widget _buildTabRingkasan(ComputedSummary s) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // KPI GRID
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            _kpiCard('Total Pendapatan', fmtRp(s.totalPendapatan), 'Telusur bukti →', false,
                () => _showAuditDialog('Telusur Pendapatan', 'Kategori 4xx', _filtered.where((r) => _coa[r.kode]?.kategori == 'PENDAPATAN').toList())),
            _kpiCard('Total Beban', fmtRp(s.totalBeban), 'Telusur bukti →', false,
                () => _showAuditDialog('Telusur Beban', 'Kategori 5xx', _filtered.where((r) => _coa[r.kode]?.kategori == 'BEBAN').toList())),
            _kpiCard('Sisa Hasil Usaha (SHU)', fmtRp(s.shu), 'Margin: ${fmtPct(s.margin)}', true,
                () => _showAuditDialog('Telusur SHU', 'Pendapatan & Beban', _filtered.where((r) => ['PENDAPATAN', 'BEBAN'].contains(_coa[r.kode]?.kategori)).toList())),
            _kpiCard('Saldo Kas & Bank', fmtRp(s.totalKas), 'Telusur bukti →', false,
                () => _showAuditDialog('Telusur Kas & Bank', 'Akun kas/bank', _filtered.where((r) => r.akun.toLowerCase().contains('kas') || r.akun.toLowerCase().contains('bank')).toList())),
            _kpiCard('Total Aset', fmtRp(s.totalAset), 'Telusur bukti →', false,
                () => _showAuditDialog('Telusur Aset', 'Kategori 1xx', _filtered.where((r) => _coa[r.kode]?.kategori == 'ASET').toList())),
            _kpiCard('Total Kewajiban', fmtRp(s.totalKewajiban), 'Telusur bukti →', false,
                () => _showAuditDialog('Telusur Kewajiban', 'Kategori 2xx', _filtered.where((r) => _coa[r.kode]?.kategori == 'KEWAJIBAN').toList())),
          ],
        ),
        const SizedBox(height: 16),

        // 4 INDIKATOR KONDISI KEUANGAN
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Indikator Kondisi Keuangan', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: kGreenDeep)),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    _indicatorCard(
                      title: 'Neraca',
                      pill: s.neracaBalanced ? 'Seimbang' : 'Selisih',
                      accent: s.neracaBalanced ? kGreenMid : kDanger,
                      pillBg: s.neracaBalanced ? kGreenSoft : kDangerBg,
                      desc: s.neracaBalanced
                          ? 'Aktiva (${fmtRp(s.totalAset)}) = Pasiva (${fmtRp(s.totalPasiva)})'
                          : 'Terdapat selisih ${fmtRp(s.neracaSelisih)}.',
                      onTap: () => _tabController.animateTo(2),
                    ),
                    _indicatorCard(
                      title: 'Kewajiban belum lunas',
                      pill: s.totalKewajiban > 0 ? 'Perlu perhatian' : 'Nihil / Lunas',
                      accent: s.totalKewajiban > 0 ? kWarn : kGreenMid,
                      pillBg: s.totalKewajiban > 0 ? kWarnBg : kGreenSoft,
                      desc: s.totalKewajiban > 0
                          ? 'Saldo kewajiban aktif sebesar ${fmtRp(s.totalKewajiban)}.'
                          : 'Tidak ada saldo kewajiban belum lunas.',
                      onTap: () => _showAuditDialog(
                        'Telusur Kewajiban Belum Lunas',
                        'Akun kategori Kewajiban',
                        _filtered.where((r) => _coa[r.kode]?.kategori == 'KEWAJIBAN').toList(),
                      ),
                    ),
                    _indicatorCard(
                      title: 'Pemeriksaan piutang',
                      pill: s.totalPiutang != 0 ? 'Perlu verifikasi' : 'Nihil',
                      accent: s.totalPiutang != 0 ? kWarn : kGreenMid,
                      pillBg: s.totalPiutang != 0 ? kWarnBg : kGreenSoft,
                      desc: s.totalPiutang > 0
                          ? 'Saldo piutang ${fmtRp(s.totalPiutang)}. Pastikan bukti valid.'
                          : s.totalPiutang < 0
                              ? 'Peringatan: piutang negatif (${fmtRp(s.totalPiutang)}).'
                              : 'Tidak ada saldo piutang aktif.',
                      onTap: () => _showAuditDialog(
                        'Telusur Pemeriksaan Piutang',
                        'Akun mengandung kata piutang',
                        _filtered.where((r) => r.akun.toLowerCase().contains('piutang')).toList(),
                      ),
                    ),
                    _indicatorCard(
                      title: 'Kelengkapan periode',
                      pill: s.periodeLabel,
                      accent: s.months.length == 12 ? kGreenMid : s.months.isEmpty ? kDanger : kInfo,
                      pillBg: s.months.length == 12 ? kGreenSoft : s.months.isEmpty ? kDangerBg : kInfoBg,
                      desc: s.months.isNotEmpty
                          ? 'Rentang data: ${s.months.first} s.d. ${s.months.last}.'
                          : 'Belum ada transaksi dengan tanggal valid.',
                      onTap: () => _showAuditDialog('Ringkasan Periode Jurnal', '${s.months.length} bulan aktif', _filtered),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        // GRAFIK TREN BULANAN
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Tren Pendapatan vs Beban per Bulan', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: kGreenDeep)),
                const SizedBox(height: 16),
                SizedBox(height: 240, child: _buildMonthlyBarChart()),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _kpiCard(String label, String value, String hint, bool highlight, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: 210,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: highlight ? kGreenDeep : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border(top: BorderSide(color: highlight ? kGold : kGreenDark, width: 4)),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 8, offset: const Offset(0, 3))],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: TextStyle(fontSize: 12, color: highlight ? const Color(0xFFD1FAE5) : Colors.black54, fontWeight: FontWeight.w600)),
            const SizedBox(height: 6),
            Text(value, style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: highlight ? const Color(0xFFFEF08A) : kGreenDeep)),
            const SizedBox(height: 4),
            Text(hint, style: const TextStyle(fontSize: 11, color: kGold, fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }

  Widget _indicatorCard({
    required String title,
    required String pill,
    required Color accent,
    required Color pillBg,
    required String desc,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        width: 260,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFFF9FAFB),
          borderRadius: BorderRadius.circular(10),
          border: Border(
            left: BorderSide(color: accent, width: 5),
            top: const BorderSide(color: Color(0xFFE2E8F0)),
            right: const BorderSide(color: Color(0xFFE2E8F0)),
            bottom: const BorderSide(color: Color(0xFFE2E8F0)),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(child: Text(title, style: const TextStyle(fontWeight: FontWeight.bold, color: kGreenDeep, fontSize: 13))),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(color: pillBg, borderRadius: BorderRadius.circular(99)),
                  child: Text(pill, style: TextStyle(color: accent, fontSize: 11, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(desc, style: const TextStyle(fontSize: 12, color: Colors.black54)),
          ],
        ),
      ),
    );
  }

  Widget _buildMonthlyBarChart() {
    final byMonth = <String, List<double>>{};
    for (final r in _filtered) {
      final m = r.monthKey;
      final cat = _coa[r.kode]?.kategori ?? mapCategory(null, r.kode, r.akun);
      byMonth.putIfAbsent(m, () => [0, 0]);
      if (cat == 'PENDAPATAN') byMonth[m]![0] += (r.kredit - r.debit);
      if (cat == 'BEBAN') byMonth[m]![1] += (r.debit - r.kredit);
    }
    final labels = byMonth.keys.toList()..sort();
    if (labels.isEmpty) return const Center(child: Text('Belum ada data bulanan.'));

    double maxY = 1000;
    for (final l in labels) {
      maxY = max(maxY, max(byMonth[l]![0], byMonth[l]![1]));
    }

    return BarChart(
      BarChartData(
        maxY: maxY * 1.2,
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (val, meta) {
                final idx = val.toInt();
                if (idx < 0 || idx >= labels.length) return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(labels[idx], style: const TextStyle(fontSize: 10)),
                );
              },
            ),
          ),
        ),
        barGroups: List.generate(labels.length, (i) {
          final pair = byMonth[labels[i]]!;
          return BarChartGroupData(
            x: i,
            barRods: [
              BarChartRodData(toY: max(0, pair[0]), color: kGreenDark, width: 12),
              BarChartRodData(toY: max(0, pair[1]), color: kGold, width: 12),
            ],
          );
        }),
      ),
    );
  }

  // --- TAB 2: LABA RUGI ---
  Widget _buildTabLabaRugi(ComputedSummary s) {
    final der = s.totalEkuitas > 0 ? s.totalKewajiban / s.totalEkuitas : 0.0;
    final bopo = s.totalPendapatan > 0 ? s.totalBeban / s.totalPendapatan : 0.0;
    final roa = s.totalAset > 0 ? s.shu / s.totalAset : 0.0;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Rasio Keuangan Utama', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: kGreenDeep)),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    _ratioTile('Net Profit Margin (SHU)', fmtPct(s.margin)),
                    _ratioTile('BOPO (Beban / Pendapatan)', fmtPct(bopo)),
                    _ratioTile('Return on Assets (ROA)', fmtPct(roa)),
                    _ratioTile('Utang thd Ekuitas (DER)', fmtPct(der)),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Laporan Laba Rugi (Berbasis COA Asli)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: kGreenDeep)),
                const SizedBox(height: 8),
                _sectionHeader('PENDAPATAN'),
                ...s.listPendapatan.map(_accountRow),
                _totalRow('Total Pendapatan', s.totalPendapatan),
                _sectionHeader('BEBAN OPERASIONAL'),
                ...s.listBeban.map(_accountRow),
                _totalRow('Total Beban', s.totalBeban),
                _totalRow('SISA HASIL USAHA (SHU)', s.shu, highlight: true),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // --- TAB 3: NERACA ---
  Widget _buildTabNeraca(ComputedSummary s) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Aset (Aktiva)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: kGreenDeep)),
                ...s.listAset.map(_accountRow),
                _totalRow('TOTAL ASET', s.totalAset, highlight: true),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Kewajiban & Ekuitas (Pasiva)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: kGreenDeep)),
                _sectionHeader('KEWAJIBAN'),
                ...s.listKewajiban.map(_accountRow),
                _sectionHeader('EKUITAS'),
                ...s.listEkuitas.map(_accountRow),
                ListTile(
                  dense: true,
                  title: const Text('SHU Periode Berjalan'),
                  trailing: Text(fmtRp(s.shu), style: const TextStyle(fontWeight: FontWeight.w600)),
                ),
                _totalRow('TOTAL KEWAJIBAN & EKUITAS', s.totalPasiva, highlight: true),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // --- TAB 4: AUDIT & JURNAL ---
  Widget _buildTabAudit() {
    final q = _searchQuery.toLowerCase();
    final rows = _filtered.where((r) {
      if (q.isEmpty) return true;
      return '${r.tanggal} ${r.bukti} ${r.unit} ${r.kode} ${r.akun} ${r.keterangan}'.toLowerCase().contains(q);
    }).toList();

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Card(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(12),
              child: TextField(
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.search),
                  hintText: 'Cari no. bukti (BKM/BKK/BM), keterangan, atau akun...',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
                onChanged: (v) => setState(() => _searchQuery = v),
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                scrollDirection: Axis.vertical,
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: DataTable(
                    headingRowColor: WidgetStateProperty.all(kGreenSoft),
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
                      DataCell(Text(r.bukti, style: const TextStyle(fontWeight: FontWeight.bold))),
                      DataCell(Text(r.unit)),
                      DataCell(Text('${r.kode} - ${r.akun}')),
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

  Widget _ratioTile(String label, String value) {
    return Container(
      width: 170,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: kGreenSoft, borderRadius: BorderRadius.circular(8)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 11, color: Colors.black54)),
          const SizedBox(height: 4),
          Text(value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: kGreenDeep)),
        ],
      ),
    );
  }

  Widget _sectionHeader(String title) {
    return Container(
      width: double.infinity,
      color: const Color(0xFFF3F4F6),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      margin: const EdgeInsets.only(top: 8),
      child: Text(title, style: const TextStyle(fontWeight: FontWeight.bold, color: kGreenDeep, fontSize: 12)),
    );
  }

  Widget _accountRow(AccountBalance ab) {
    return ListTile(
      dense: true,
      onTap: () => _showAuditDialog(
        'Akun ${ab.account.kode} — ${ab.account.nama}',
        'Rincian transaksi pembentuk saldo',
        _filtered.where((r) => r.kode == ab.account.kode).toList(),
      ),
      title: Text('${ab.account.kode}  ${ab.account.nama}', style: const TextStyle(fontSize: 13)),
      trailing: Text(fmtRp(ab.saldo), style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
    );
  }

  Widget _totalRow(String label, double value, {bool highlight = false}) {
    return Container(
      color: highlight ? kGreenSoft : const Color(0xFFFAFAFA),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontWeight: FontWeight.bold, color: kGreenDeep)),
          Text(fmtRp(value), style: const TextStyle(fontWeight: FontWeight.bold, color: kGreenDeep)),
        ],
      ),
    );
  }
}

// ==========================================
// MODE PRESENTASI MUSDES (FULLSCREEN SLIDES)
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
      _slideLayout(
        'Laporan Pertanggungjawaban Keuangan',
        'BUMDes Pundung Wangi • Desa Kepundungan, Kec. Srono, Banyuwangi',
        [
          _presBox('Total Pendapatan', fmtRp(s.totalPendapatan)),
          _presBox('Total Beban', fmtRp(s.totalBeban)),
          _presBox('SHU Bersih', fmtRp(s.shu)),
        ],
      ),
      _slideLayout(
        'Posisi Kekayaan (Neraca Ringkas)',
        'Status Neraca: ${s.neracaBalanced ? 'Seimbang' : 'Selisih ${fmtRp(s.neracaSelisih)}'}',
        [
          _presBox('Kas & Bank', fmtRp(s.totalKas)),
          _presBox('Total Aset', fmtRp(s.totalAset)),
          _presBox('Total Kewajiban', fmtRp(s.totalKewajiban)),
        ],
      ),
      _slideLayout(
        'Indikator Kondisi Keuangan',
        'Ringkasan kelayakan administrasi & audit untuk Musdes',
        [
          _presBox('Kewajiban', s.totalKewajiban > 0 ? 'Perlu Perhatian' : 'Nihil'),
          _presBox('Piutang', s.totalPiutang != 0 ? 'Perlu Verifikasi' : 'Nihil'),
          _presBox('Kelengkapan Periode', s.periodeLabel),
        ],
      ),
      _slideLayout(
        'Kesimpulan & Auditabilitas',
        'Seluruh angka dihitung otomatis dari backup JSON (${widget.journalCount} baris jurnal) dalam mode baca-saja dan dapat ditelusuri hingga nomor bukti asalnya (BKM/BKK/BM).',
        const [],
      ),
    ];

    return Scaffold(
      backgroundColor: kGreenDeep,
      appBar: AppBar(
        backgroundColor: Colors.black26,
        title: const Text('Presentasi Musdes — BUMDes Pundung Wangi', style: TextStyle(color: Color(0xFFFEF08A), fontSize: 15)),
        actions: [
          Center(child: Text('Slide ${_index + 1} / ${slides.length}  ', style: const TextStyle(color: Colors.white70))),
          IconButton(
            onPressed: _index > 0
                ? () => _pageController.previousPage(duration: const Duration(milliseconds: 250), curve: Curves.easeOut)
                : null,
            icon: const Icon(Icons.arrow_back, color: kGold),
          ),
          IconButton(
            onPressed: _index < slides.length - 1
                ? () => _pageController.nextPage(duration: const Duration(milliseconds: 250), curve: Curves.easeOut)
                : null,
            icon: const Icon(Icons.arrow_forward, color: kGold),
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

  Widget _slideLayout(String title, String subtitle, List<Widget> boxes) {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 960),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontSize: 30, fontWeight: FontWeight.bold, color: Color(0xFFFEF08A))),
              const SizedBox(height: 10),
              Text(subtitle, style: const TextStyle(fontSize: 16, color: Color(0xFFD1FAE5))),
              if (boxes.isNotEmpty) ...[
                const SizedBox(height: 28),
                Wrap(spacing: 16, runSpacing: 16, children: boxes),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _presBox(String label, String value) {
    return Container(
      width: 260,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: kGold.withOpacity(0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: Color(0xFFD1FAE5), fontSize: 14)),
          const SizedBox(height: 8),
          Text(value, style: const TextStyle(color: Color(0xFFFEF08A), fontSize: 22, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}
