import 'dart:math';

class ExecutiveInsight {
  final String title;
  final String detail;
  final String level; // 'good', 'warn', 'danger', 'info'

  ExecutiveInsight({
    required this.title,
    required this.detail,
    required this.level,
  });
}

class AnalysisReport {
  final int healthScore; // 0 - 100
  final String headline;
  final double runwayMonths;
  final double bopo;
  final double roa;
  final double der;
  final String topExpenseName;
  final double topExpenseShare;
  final int missingVoucherCount;
  final List<ExecutiveInsight> insights;
  final List<String> musdesTalkingPoints;

  AnalysisReport({
    required this.healthScore,
    required this.headline,
    required this.runwayMonths,
    required this.bopo,
    required this.roa,
    required this.der,
    required this.topExpenseName,
    required this.topExpenseShare,
    required this.missingVoucherCount,
    required this.insights,
    required this.musdesTalkingPoints,
  });
}

class ExecutiveAnalysisEngine {
  static AnalysisReport evaluate({
    required double totalAset,
    required double totalKewajiban,
    required double totalEkuitas,
    required double totalPendapatan,
    required double totalBeban,
    required double totalKas,
    required double totalPiutang,
    required double shu,
    required double margin,
    required bool neracaBalanced,
    required bool journalBalanced,
    required int monthCount,
    required List<MapEntry<String, double>> expenseBreakdown,
    required int missingVoucherCount,
  }) {
    final safeMonths = max(1, monthCount);
    final avgMonthlyExpense = totalBeban / safeMonths;
    final runwayMonths = avgMonthlyExpense > 0 ? totalKas / avgMonthlyExpense : (totalKas > 0 ? 99.0 : 0.0);
    final bopo = totalPendapatan > 0 ? totalBeban / totalPendapatan : 0.0;
    final roa = totalAset > 0 ? shu / totalAset : 0.0;
    final der = totalEkuitas > 0 ? totalKewajiban / totalEkuitas : 0.0;

    String topExpenseName = '-';
    double topExpenseShare = 0.0;
    if (expenseBreakdown.isNotEmpty && totalBeban > 0) {
      final sorted = [...expenseBreakdown]..sort((a, b) => b.value.compareTo(a.value));
      topExpenseName = sorted.first.key;
      topExpenseShare = sorted.first.value / totalBeban;
    }

    int score = 100;
    final insights = <ExecutiveInsight>[];

    if (!journalBalanced) {
      score -= 30;
      insights.add(ExecutiveInsight(
        title: 'Jurnal Tidak Seimbang',
        detail: 'Total debit dan kredit memiliki selisih. Periksa ulang transaksi sebelum rapat Musdes.',
        level: 'danger',
      ));
    }
    if (!neracaBalanced) {
      score -= 25;
      insights.add(ExecutiveInsight(
        title: 'Neraca Belum Seimbang',
        detail: 'Aktiva dan Pasiva belum sama. Pastikan seluruh akun sudah terpetakan ke kategori COA yang benar.',
        level: 'danger',
      ));
    }
    if (totalPiutang < 0) {
      score -= 15;
      insights.add(ExecutiveInsight(
        title: 'Piutang Bersaldo Negatif',
        detail: 'Terindikasi kelebihan catat penerimaan atau salah pilih akun saat pelunasan piutang.',
        level: 'danger',
      ));
    } else if (totalPiutang > 0) {
      score -= 5;
      insights.add(ExecutiveInsight(
        title: 'Ada Piutang Aktif',
        detail: 'Lakukan verifikasi daftar tagihan belum terbayar agar arus kas tetap sehat.',
        level: 'warn',
      ));
    }

    if (totalKewajiban > 0) {
      if (der > 0.8) {
        score -= 15;
        insights.add(ExecutiveInsight(
          title: 'Beban Kewajiban Tinggi',
          detail: 'Rasio utang terhadap ekuitas di atas 80%. Prioritaskan pelunasan bertahap.',
          level: 'warn',
        ));
      } else {
        insights.add(ExecutiveInsight(
          title: 'Kewajiban Terkendali',
          detail: 'Masih ada saldo kewajiban aktif, namun proporsinya masih dalam batas aman terhadap ekuitas.',
          level: 'info',
        ));
      }
    } else {
      insights.add(ExecutiveInsight(
        title: 'Bebas Kewajiban',
        detail: 'Tidak ada saldo utang aktif pada periode yang dipilih.',
        level: 'good',
      ));
    }

    if (totalPendapatan > 0 && bopo > 0.9) {
      score -= 15;
      insights.add(ExecutiveInsight(
        title: 'Efisiensi Biaya Ketat (BOPO Tinggi)',
        detail: 'Beban operasional menyerap ${(bopo * 100).toStringAsFixed(1)}% dari pendapatan. Evaluasi pos $topExpenseName.',
        level: 'warn',
      ));
    } else if (totalPendapatan > 0 && shu > 0) {
      insights.add(ExecutiveInsight(
        title: 'Kinerja Laba Positif',
        detail: 'Margin SHU mencapai ${(margin * 100).toStringAsFixed(1)}% dengan rasio beban (BOPO) ${(bopo * 100).toStringAsFixed(1)}%.',
        level: 'good',
      ));
    }

    if (missingVoucherCount > 0) {
      score -= 10;
      insights.add(ExecutiveInsight(
        title: 'Bukti Transaksi Kurang Lengkap',
        detail: 'Ditemukan $missingVoucherCount baris jurnal tanpa nomor bukti (BKM/BKK/BM) yang jelas.',
        level: 'warn',
      ));
    }

    if (runwayMonths < 2 && avgMonthlyExpense > 0) {
      score -= 10;
      insights.add(ExecutiveInsight(
        title: 'Cadangan Kas Menipis',
        detail: 'Saldo kas hanya cukup untuk sekitar ${runwayMonths.toStringAsFixed(1)} bulan beban rata-rata.',
        level: 'warn',
      ));
    } else if (runwayMonths >= 6 && avgMonthlyExpense > 0) {
      insights.add(ExecutiveInsight(
        title: 'Likuiditas Kas Sangat Kuat',
        detail: 'Cadangan kas mampu menopang operasional lebih dari 6 bulan ke depan.',
        level: 'good',
      ));
    }

    score = score.clamp(0, 100);

    String headline;
    if (!journalBalanced || !neracaBalanced) {
      headline = 'Prioritas utama: selesaikan selisih keseimbangan jurnal/neraca sebelum laporan dibacakan di Musdes.';
    } else if (shu >= 0 && bopo <= 0.85) {
      headline = 'Kondisi keuangan sehat dan seimbang; beban terbesar berada pada $topExpenseName (${(topExpenseShare * 100).toStringAsFixed(0)}% dari total beban).';
    } else if (shu >= 0) {
      headline = 'Usaha tetap menghasilkan SHU positif, namun efisiensi pada pos $topExpenseName perlu dicermati.';
    } else {
      headline = 'Periode ini mencatat defisit SHU; tinjau ulang struktur beban ($topExpenseName) dan percepat penagihan pendapatan.';
    }

    final talkingPoints = <String>[
      'Skor kesehatan administrasi & keuangan tercatat $score/100 (Neraca: ${neracaBalanced ? "Seimbang" : "Selisih"}).',
      'Margin SHU periode aktif sebesar ${(margin * 100).toStringAsFixed(1)}% dengan rasio efisiensi biaya (BOPO) ${(bopo * 100).toStringAsFixed(1)}%.',
      if (topExpenseName != '-')
        'Pos beban terbesar adalah $topExpenseName (${(topExpenseShare * 100).toStringAsFixed(1)}% dari seluruh beban operasional).',
      if (missingVoucherCount > 0)
        'Tindak lanjut audit: lengkapi $missingVoucherCount baris jurnal yang belum memiliki nomor bukti resmi.'
      else
        'Seluruh transaksi memiliki referensi nomor bukti (BKM/BKK/BM) yang dapat ditelusuri.',
    ];

    return AnalysisReport(
      healthScore: score,
      headline: headline,
      runwayMonths: runwayMonths,
      bopo: bopo,
      roa: roa,
      der: der,
      topExpenseName: topExpenseName,
      topExpenseShare: topExpenseShare,
      missingVoucherCount: missingVoucherCount,
      insights: insights,
      musdesTalkingPoints: talkingPoints,
    );
  }
}
