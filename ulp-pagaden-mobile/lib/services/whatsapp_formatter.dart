import '../models/monitoring_models.dart';

class WhatsAppFormatter {
  static String buildOverview({
    required DashboardData data,
    required int monthIdx,
    required Map<String, Map<String, KinerjaNote>> notes,
    bool compact = false,
    bool includeNotes = true,
  }) {
    final mKwh = data.kwh.months[monthIdx];
    final mVa = data.va.months[monthIdx];
    final mPel = data.pelanggan.months[monthIdx];

    final ytdKwh = data.kwh.months
        .take(monthIdx + 1)
        .fold<double>(0, (s, m) => s + (m.hasData ? m.total : 0));
    final kwhTrPct = mKwh.total > 0 ? (mKwh.trTotal / mKwh.total) * 100 : 0.0;
    final kwhTmPct = mKwh.total > 0 ? (mKwh.tmTotal / mKwh.total) * 100 : 0.0;

    final gKwh = data.kwh.latestGrowthWithTargetIdx >= 0
        ? data.kwh.months[data.kwh.latestGrowthWithTargetIdx]
        : null;
    final gVa = data.va.latestGrowthWithTargetIdx >= 0
        ? data.va.months[data.va.latestGrowthWithTargetIdx]
        : null;
    final gPel = data.pelanggan.latestGrowthWithTargetIdx >= 0
        ? data.pelanggan.months[data.pelanggan.latestGrowthWithTargetIdx]
        : null;

    final buf = StringBuffer();
    if (compact) {
      buf.writeln('*⚡ UPDATE MONITORING ULP PAGADEN — ${mKwh.monthId.toUpperCase()} 2026*');
      buf.writeln('_III 09 ULP Pagaden • UP3 Purwakarta_');
      buf.writeln();
      buf.writeln('*1. Ringkasan Kinerja (${mKwh.monthId})*');
      buf.writeln('• *Penjualan kWh:* ${fmtKwhSmart(mKwh.total)} | YTD: ${fmtKwhSmart(ytdKwh)}');
      buf.writeln('• *Daya Tersambung:* ${fmtVaUnit(mVa.total, 'MVA')}');
      buf.writeln('• *Total Pelanggan:* ${fmtInt(mPel.total)} Plg (TM: ${fmtInt(mPel.tmTotal)})');
      buf.writeln('• *Daftar Tunggu:* ${fmtInt(data.totalWaitingCount)} pemohon (${fmtVaSmart(data.totalWaitingDaya)})');
    } else {
      buf.writeln('*⚡ LAPORAN OVERVIEW MONITORING TR / TM / TT*');
      buf.writeln('*PLN III 09 ULP PAGADEN — UP3 PURWAKARTA*');
      buf.writeln('Periode Acuan: *${mKwh.monthId} 2026*');
      buf.writeln('━━━━━━━━━━━━━━━━━━━━');
      buf.writeln();
      buf.writeln('*📊 1. RINGKASAN UTAMA (${mKwh.monthId.toUpperCase()} 2026)*');
      buf.writeln('• *Total Penjualan kWh:* ${fmtKwhSmart(mKwh.total)} (${fmtDec(mKwh.total, 0)} kWh)');
      buf.writeln('  ├ Kumulatif YTD: ${fmtKwhSmart(ytdKwh)}');
      buf.writeln('  └ TR ${fmtDec(kwhTrPct, 1)}% (${fmtKwhSmart(mKwh.trTotal)}) | TM ${fmtDec(kwhTmPct, 1)}% (${fmtKwhSmart(mKwh.tmTotal)})');
      buf.writeln('• *Total Daya Tersambung:* ${fmtVaUnit(mVa.total, 'MVA')} (${fmtInt(mVa.total)} VA)');
      buf.writeln('• *Total Pelanggan Aktif:* ${fmtInt(mPel.total)} Plg (TR ${fmtInt(mPel.trTotal)} | TM ${fmtInt(mPel.tmTotal)})');
      buf.writeln();
      buf.writeln('*🎯 2. PENCAPAIAN GROWTH VS TARGET 2026*');
      if (gKwh != null) {
        buf.writeln('• *Growth kWh (${gKwh.monthId}):* ${fmtKwhSmart(gKwh.realisasiGrowth)} / ${fmtKwhSmart(gKwh.targetGrowth)} (*${fmtDec((gKwh.realisasiGrowth! / gKwh.targetGrowth!) * 100, 1)}%*)');
      }
      if (gVa != null) {
        buf.writeln('• *Growth Daya (${gVa.monthId}):* ${fmtVaUnit(gVa.realisasiGrowth, 'MVA')} / ${fmtVaUnit(gVa.targetGrowth, 'MVA')} (*${fmtDec((gVa.realisasiGrowth! / gVa.targetGrowth!) * 100, 1)}%*)');
      }
      if (gPel != null) {
        buf.writeln('• *Growth Pelanggan (${gPel.monthId}):* ${fmtInt(gPel.realisasiGrowth)} / ${fmtInt(gPel.targetGrowth)} (*${fmtDec((gPel.realisasiGrowth! / gPel.targetGrowth!) * 100, 1)}%*)');
      }
      if (data.totalWaitingCount > 0) {
        buf.writeln();
        buf.writeln('*⏳ 3. RINGKASAN DAFTAR TUNGGU*');
        buf.writeln('• *Total Antrean:* ${fmtInt(data.totalWaitingCount)} Permohonan (Potensi *${fmtVaSmart(data.totalWaitingDaya)}*)');
        buf.writeln('  ├ 1 Phasa: ${data.dt1Phasa.count} (${fmtVaSmart(data.dt1Phasa.totalDayaBaru)})');
        buf.writeln('  ├ 6.600–197.000 VA: ${data.dt6600.count} (${fmtVaSmart(data.dt6600.totalDayaBaru)})');
        buf.writeln('  └ >197.000 VA: ${data.dtGt197.count} (${fmtVaSmart(data.dtGt197.totalDayaBaru)})');
      }
      if (data.anevAmr.count > 0) {
        final amr = data.anevAmr;
        final top1 = amr.top20('kwh2026').firstOrNull;
        final topJn = amr.top20('jn2026').firstOrNull;
        buf.writeln();
        buf.writeln('*✨ 4. AI GEMINI INSIGHT — ANEV PLG AMR (${amr.count} Plg)*');
        buf.writeln('• *Total kWh AMR 2026:* ${fmtKwhSmart(amr.totalKwh2026)} | Rata² JN: *${fmtDec(amr.avgJn2026, 1)} Jam/bln*');
        if (top1 != null) buf.writeln('• *Top #1 kWh:* ${top1.nama} (${fmtKwhSmart(top1.kwh26Total)})');
        if (topJn != null) buf.writeln('• *Top #1 JN:* ${topJn.nama} (${fmtDec(topJn.avgJn26, 1)} JN)');
        buf.writeln('• *Anomali:* Flat Ketat ${amr.anomalyList('flat', flatStrict: true).length} | ≤40 JN ${amr.anomalyList('lt40').length} | 40–100 JN ${amr.anomalyList('r40100').length}');
      }
    }

    if (includeNotes) {
      buf.writeln();
      buf.writeln('*📌 EVALUASI & TINDAK LANJUT PER KINERJA*');
      for (final item in [
        (key: 'kwh', title: 'A. Kinerja Total kWh'),
        (key: 'va', title: 'B. Kinerja Total VA (Daya)'),
        (key: 'pelanggan', title: 'C. Kinerja Penambahan Jumlah Pelanggan'),
      ]) {
        final n = notes[item.key]?[mKwh.monthEn] ?? const KinerjaNote();
        buf.writeln();
        buf.writeln('*${item.title}*');
        buf.writeln('• _Support UP3 Purwakarta:_ ${n.supportUp3.isEmpty ? 'Belum diisi' : n.supportUp3}');
        buf.writeln('• _Lesson Learn:_ ${n.lessonLearn.isEmpty ? 'Belum diisi' : n.lessonLearn}');
        buf.writeln('• _Strategi Tindak Lanjut:_ ${n.strategiTindakLanjut.isEmpty ? 'Belum diisi' : n.strategiTindakLanjut}');
      }
    }

    buf.writeln();
    buf.write('_Sumber: Aplikasi Mobile Monitoring PLN III 09 ULP Pagaden 2026_');
    return buf.toString();
  }
}
