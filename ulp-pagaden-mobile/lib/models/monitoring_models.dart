import 'dart:math' as math;

const Map<String, String> kMonthId = {
  'January': 'Januari',
  'February': 'Februari',
  'March': 'Maret',
  'April': 'April',
  'May': 'Mei',
  'June': 'Juni',
  'July': 'Juli',
  'August': 'Agustus',
  'September': 'September',
  'October': 'Oktober',
  'November': 'November',
  'December': 'Desember',
};

const Map<String, String> kMonthShort = {
  'January': 'Jan',
  'February': 'Feb',
  'March': 'Mar',
  'April': 'Apr',
  'May': 'Mei',
  'June': 'Jun',
  'July': 'Jul',
  'August': 'Agu',
  'September': 'Sep',
  'October': 'Okt',
  'November': 'Nov',
  'December': 'Des',
};

const Map<String, String> kTariffNames = {
  'S': 'Sosial',
  'R': 'Rumah Tangga',
  'P': 'Publik / Pemda',
  'B': 'Bisnis',
  'I': 'Industri',
  'T': 'Traksi',
  'C': 'Curah',
  'L': 'Layanan Khusus',
};

double? parseCellNumber(dynamic val) {
  if (val == null) return null;
  if (val is num) return val.isFinite ? val.toDouble() : null;
  final cleaned = val.toString().trim();
  if (cleaned.isEmpty) return null;
  String normalized = cleaned;
  if (cleaned.contains(',') && cleaned.contains('.')) {
    normalized = cleaned.replaceAll('.', '').replaceAll(',', '.');
  } else if (cleaned.contains(',')) {
    normalized = cleaned.replaceAll(',', '.');
  } else if (RegExp(r'^-?\d{1,3}(\.\d{3})+$').hasMatch(cleaned)) {
    normalized = cleaned.replaceAll('.', '');
  }
  return double.tryParse(normalized);
}

String fmtInt(num? n) {
  if (n == null || !n.isFinite) return '—';
  final rounded = n.round();
  final neg = rounded < 0;
  final s = rounded.abs().toString();
  final buf = StringBuffer();
  for (int i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) buf.write('.');
    buf.write(s[i]);
  }
  return neg ? '-${buf.toString()}' : buf.toString();
}

String fmtDec(num? n, [int digits = 2]) {
  if (n == null || !n.isFinite) return '—';
  final fixed = n.toStringAsFixed(digits);
  final parts = fixed.split('.');
  final intPart = fmtInt(int.tryParse(parts[0]) ?? 0);
  if (digits == 0 || parts.length < 2) return intPart;
  return '$intPart,${parts[1]}';
}

String fmtKwhSmart(double? val) {
  if (val == null) return '—';
  final abs = val.abs();
  if (abs >= 1e9) return '${fmtDec(val / 1e9, 2)} TWh';
  if (abs >= 1e6) return '${fmtDec(val / 1e6, 2)} GWh';
  if (abs >= 1e3) return '${fmtDec(val / 1e3, 1)} MWh';
  return '${fmtDec(val, 0)} kWh';
}

String fmtVaSmart(double? val) {
  if (val == null || val == 0) return '0 VA';
  final abs = val.abs();
  if (abs >= 1e6) return '${fmtDec(val / 1e6, 2)} MVA';
  if (abs >= 1e3) return '${fmtDec(val / 1e3, 1)} kVA';
  return '${fmtInt(val)} VA';
}

String fmtVaUnit(double? val, String unit) {
  if (val == null) return '—';
  if (unit == 'MVA') return '${fmtDec(val / 1e6, 2)} MVA';
  if (unit == 'kVA') return '${fmtDec(val / 1e3, 1)} kVA';
  return '${fmtInt(val)} VA';
}

class TariffBreakdown {
  double tr = 0;
  double tm = 0;
  double tt = 0;
  double get total => tr + tm + tt;
}

class MonthEntry {
  final int idx;
  final String monthEn;
  final String monthId;
  final String monthShort;
  final bool hasData;
  final Map<String, TariffBreakdown> byTariff;
  final double trTotal;
  final double tmTotal;
  final double ttTotal;
  final double total;
  final double? realisasiGrowth;
  final double? targetGrowth;

  const MonthEntry({
    required this.idx,
    required this.monthEn,
    required this.monthId,
    required this.monthShort,
    required this.hasData,
    required this.byTariff,
    required this.trTotal,
    required this.tmTotal,
    required this.ttTotal,
    required this.total,
    required this.realisasiGrowth,
    required this.targetGrowth,
  });
}

class ParsedMetricSheet {
  final String title;
  final List<String> tariffs;
  final List<MonthEntry> months;
  final int latestActiveIdx;
  final int latestGrowthIdx;
  final int latestTargetIdx;
  final int latestGrowthWithTargetIdx;

  const ParsedMetricSheet({
    required this.title,
    required this.tariffs,
    required this.months,
    required this.latestActiveIdx,
    required this.latestGrowthIdx,
    required this.latestTargetIdx,
    required this.latestGrowthWithTargetIdx,
  });

  static ParsedMetricSheet fromJson(Map<String, dynamic>? sheetObj) {
    final rows = (sheetObj?['rows'] as List?) ?? [];
    final title = (sheetObj?['title'] ?? '').toString();
    if (rows.length < 3) {
      return ParsedMetricSheet(
        title: title,
        tariffs: const [],
        months: const [],
        latestActiveIdx: -1,
        latestGrowthIdx: -1,
        latestTargetIdx: -1,
        latestGrowthWithTargetIdx: -1,
      );
    }

    final h1 = (rows[0] as List);
    final h2 = (rows[1] as List);
    final maxCols = math.max(h1.length, h2.length);
    final descriptors = <({int col, String tariff, String level})>[];
    final tariffOrder = <String>[];
    String currentTariff = '';
    int growthRealCol = -1;
    int growthTargetCol = -1;

    for (int c = 1; c < maxCols; c++) {
      final t1 = c < h1.length ? (h1[c] ?? '').toString().trim() : '';
      final t2 = c < h2.length ? (h2[c] ?? '').toString().trim().toUpperCase() : '';
      final low = t1.toLowerCase();
      if (low.contains('realisasi')) {
        growthRealCol = c;
        continue;
      }
      if (low.contains('target')) {
        growthTargetCol = c;
        continue;
      }
      if (t1.isNotEmpty) currentTariff = t1.toUpperCase();
      if (currentTariff.isNotEmpty && (t2 == 'TR' || t2 == 'TM' || t2 == 'TT')) {
        descriptors.add((col: c, tariff: currentTariff, level: t2));
        if (!tariffOrder.contains(currentTariff)) tariffOrder.add(currentTariff);
      }
    }

    final months = <MonthEntry>[];
    for (int r = 2; r < rows.length; r++) {
      final row = rows[r] as List? ?? [];
      if (row.isEmpty) continue;
      final mEn = (row[0] ?? '').toString().trim();
      if (mEn.isEmpty) continue;

      final byTariff = {for (final t in tariffOrder) t: TariffBreakdown()};
      double trTotal = 0, tmTotal = 0, ttTotal = 0;
      bool hasAny = false;

      for (final d in descriptors) {
        final v = d.col < row.length ? parseCellNumber(row[d.col]) : null;
        if (v != null) {
          hasAny = true;
          if (d.level == 'TR') {
            byTariff[d.tariff]!.tr = v;
            trTotal += v;
          } else if (d.level == 'TM') {
            byTariff[d.tariff]!.tm = v;
            tmTotal += v;
          } else if (d.level == 'TT') {
            byTariff[d.tariff]!.tt = v;
            ttTotal += v;
          }
        }
      }

      final grand = trTotal + tmTotal + ttTotal;
      final realG = growthRealCol >= 0 && growthRealCol < row.length
          ? parseCellNumber(row[growthRealCol])
          : null;
      final targG = growthTargetCol >= 0 && growthTargetCol < row.length
          ? parseCellNumber(row[growthTargetCol])
          : null;

      months.add(MonthEntry(
        idx: months.length,
        monthEn: mEn,
        monthId: kMonthId[mEn] ?? mEn,
        monthShort: kMonthShort[mEn] ?? mEn.substring(0, math.min(3, mEn.length)),
        hasData: hasAny && grand > 0,
        byTariff: byTariff,
        trTotal: trTotal,
        tmTotal: tmTotal,
        ttTotal: ttTotal,
        total: grand,
        realisasiGrowth: realG,
        targetGrowth: targG,
      ));
    }

    int latestActive = -1, latestGrowth = -1, latestTarget = -1, latestBoth = -1;
    for (int i = 0; i < months.length; i++) {
      final m = months[i];
      if (m.hasData) latestActive = i;
      if ((m.realisasiGrowth ?? 0) > 0) latestGrowth = i;
      if ((m.targetGrowth ?? 0) > 0) latestTarget = i;
      if ((m.realisasiGrowth ?? 0) > 0 && (m.targetGrowth ?? 0) > 0) latestBoth = i;
    }

    return ParsedMetricSheet(
      title: title,
      tariffs: tariffOrder,
      months: months,
      latestActiveIdx: latestActive,
      latestGrowthIdx: latestGrowth,
      latestTargetIdx: latestTarget,
      latestGrowthWithTargetIdx: latestBoth,
    );
  }
}

class WaitingItem {
  final String segKey;
  final String segLabel;
  final String no;
  final String nama;
  final String idpel;
  final String tarif;
  final String layanan;
  final double dayaLama;
  final double dayaBaru;
  final String bayar;
  final int? durasi;
  final String kategori;
  final String status;

  const WaitingItem({
    required this.segKey,
    required this.segLabel,
    required this.no,
    required this.nama,
    required this.idpel,
    required this.tarif,
    required this.layanan,
    required this.dayaLama,
    required this.dayaBaru,
    required this.bayar,
    required this.durasi,
    required this.kategori,
    required this.status,
  });
}

class WaitingSegmentSummary {
  final String key;
  final String label;
  final List<WaitingItem> items;
  final double totalDayaBaru;
  final double netDaya;
  final int pbCount;
  final int pdCount;
  final int paidCount;
  final int maxDurasi;

  const WaitingSegmentSummary({
    required this.key,
    required this.label,
    required this.items,
    required this.totalDayaBaru,
    required this.netDaya,
    required this.pbCount,
    required this.pdCount,
    required this.paidCount,
    required this.maxDurasi,
  });

  int get count => items.length;

  static WaitingSegmentSummary parse(Map<String, dynamic>? sheetObj, String key, String label) {
    final rows = (sheetObj?['rows'] as List?) ?? [];
    if (rows.length < 2) {
      return WaitingSegmentSummary(
        key: key, label: label, items: const [], totalDayaBaru: 0, netDaya: 0,
        pbCount: 0, pdCount: 0, paidCount: 0, maxDurasi: 0,
      );
    }

    final items = <WaitingItem>[];
    double totBaru = 0, totLama = 0;
    int pb = 0, pd = 0, paid = 0, maxDur = 0;

    for (int r = 1; r < rows.length; r++) {
      final row = rows[r] as List? ?? [];
      String cell(int i) => i < row.length ? (row[i] ?? '').toString().trim() : '';
      final nama = cell(1);
      if (nama.isEmpty) continue;
      final layanan = cell(4).toUpperCase();
      final dLama = parseCellNumber(row.length > 5 ? row[5] : null) ?? 0;
      final dBaru = parseCellNumber(row.length > 6 ? row[6] : null) ?? 0;
      final bayar = cell(8);
      final rawDur = parseCellNumber(row.length > 11 ? row[11] : null);
      final durasi = (bayar.isNotEmpty && rawDur != null && rawDur >= 0 && rawDur < 5000)
          ? rawDur.round()
          : null;

      totBaru += dBaru;
      totLama += dLama;
      if (layanan == 'PB') pb++;
      if (layanan == 'PD') pd++;
      if (bayar.isNotEmpty) paid++;
      if (durasi != null && durasi > maxDur) maxDur = durasi;

      items.add(WaitingItem(
        segKey: key,
        segLabel: label,
        no: cell(0).isEmpty ? '${items.length + 1}' : cell(0),
        nama: nama,
        idpel: cell(2),
        tarif: cell(3),
        layanan: layanan,
        dayaLama: dLama,
        dayaBaru: dBaru,
        bayar: bayar,
        durasi: durasi,
        kategori: cell(12),
        status: cell(14),
      ));
    }

    return WaitingSegmentSummary(
      key: key,
      label: label,
      items: items,
      totalDayaBaru: totBaru,
      netDaya: math.max(0, totBaru - totLama),
      pbCount: pb,
      pdCount: pd,
      paidCount: paid,
      maxDurasi: maxDur,
    );
  }
}

class AmrCustomer {
  final String idpel;
  final String nama;
  final String tarif;
  final double daya;
  final double kwh26Total;
  final double kwh25Matched;
  final double kwh26Avg;
  final double avgJn26;
  final double avgJn25;
  final double minJn26;
  final double maxJn26;
  final double? cvJn26;
  final List<double?> recentJn6;
  final double kwhCurr;
  final double kwhPrev;
  final double jnCurr;
  final double jnPrev;
  final double kwhYoyDelta;
  final double? kwhYoyPct;
  final double jnYoyDelta;
  final double? jnYoyPct;
  final double kwhMomDelta;
  final double? kwhMomPct;
  final double jnMomDelta;
  final double? jnMomPct;
  final bool isStrictLt40;
  final bool isRmOrLt40;
  final bool isRange40100;
  final bool isFlatStrict;
  final bool isFlatModerate;

  const AmrCustomer({
    required this.idpel,
    required this.nama,
    required this.tarif,
    required this.daya,
    required this.kwh26Total,
    required this.kwh25Matched,
    required this.kwh26Avg,
    required this.avgJn26,
    required this.avgJn25,
    required this.minJn26,
    required this.maxJn26,
    required this.cvJn26,
    required this.recentJn6,
    required this.kwhCurr,
    required this.kwhPrev,
    required this.jnCurr,
    required this.jnPrev,
    required this.kwhYoyDelta,
    required this.kwhYoyPct,
    required this.jnYoyDelta,
    required this.jnYoyPct,
    required this.kwhMomDelta,
    required this.kwhMomPct,
    required this.jnMomDelta,
    required this.jnMomPct,
    required this.isStrictLt40,
    required this.isRmOrLt40,
    required this.isRange40100,
    required this.isFlatStrict,
    required this.isFlatModerate,
  });
}

class AnevAmrData {
  final List<AmrCustomer> customers;
  final int latestMonthIdx;
  final int prevMonthIdx;
  final String latestMonthName;
  final String prevMonthName;
  final String latestMonthShort;
  final String prevMonthShort;
  final double totalDaya;
  final double totalKwh2026;
  final double totalKwh2025Matched;
  final double avgJn2026;
  final double avgJn2025Matched;

  const AnevAmrData({
    required this.customers,
    required this.latestMonthIdx,
    required this.prevMonthIdx,
    required this.latestMonthName,
    required this.prevMonthName,
    required this.latestMonthShort,
    required this.prevMonthShort,
    required this.totalDaya,
    required this.totalKwh2026,
    required this.totalKwh2025Matched,
    required this.avgJn2026,
    required this.avgJn2025Matched,
  });

  int get count => customers.length;

  List<AmrCustomer> top20(String mode) {
    final list = List<AmrCustomer>.from(customers);
    switch (mode) {
      case 'kwh2026':
        list.sort((a, b) => b.kwh26Total.compareTo(a.kwh26Total));
        break;
      case 'jn2026':
        list.removeWhere((c) => c.avgJn26 <= 0);
        list.sort((a, b) => b.avgJn26.compareTo(a.avgJn26));
        break;
      case 'kwhYoy':
        list.sort((a, b) => b.kwhYoyDelta.compareTo(a.kwhYoyDelta));
        break;
      case 'jnYoy':
        list.removeWhere((c) => c.avgJn26 <= 0);
        list.sort((a, b) => b.jnYoyDelta.compareTo(a.jnYoyDelta));
        break;
      case 'kwhMom':
        list.sort((a, b) => b.kwhMomDelta.compareTo(a.kwhMomDelta));
        break;
      case 'jnMom':
        list.sort((a, b) => b.jnMomDelta.compareTo(a.jnMomDelta));
        break;
    }
    return list.take(20).toList();
  }

  List<AmrCustomer> anomalyList(String mode, {bool flatStrict = false, bool includeRm = true}) {
    if (mode == 'flat') {
      final res = customers.where((c) => flatStrict ? c.isFlatStrict : c.isFlatModerate).toList();
      res.sort((a, b) => (a.cvJn26 ?? 99).compareTo(b.cvJn26 ?? 99));
      return res;
    }
    if (mode == 'lt40') {
      final res = customers.where((c) => includeRm ? c.isRmOrLt40 : c.isStrictLt40).toList();
      res.sort((a, b) => b.daya.compareTo(a.daya));
      return res;
    }
    final res = customers.where((c) => c.isRange40100).toList();
    res.sort((a, b) => b.daya.compareTo(a.daya));
    return res;
  }

  static AnevAmrData parse(Map<String, dynamic>? sheetObj) {
    final rows = (sheetObj?['rows'] as List?) ?? [];
    const monthsFull = ['Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni', 'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember'];
    const monthsShort = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];
    if (rows.length < 4) {
      return const AnevAmrData(
        customers: [], latestMonthIdx: 0, prevMonthIdx: 0,
        latestMonthName: '—', prevMonthName: '—', latestMonthShort: '—', prevMonthShort: '—',
        totalDaya: 0, totalKwh2026: 0, totalKwh2025Matched: 0, avgJn2026: 0, avgJn2025Matched: 0,
      );
    }

    int latestM = 0;
    final raw = <({String idpel, String nama, String tarif, double daya, List<double?> jn25, List<double?> jn26, List<double?> kwh25, List<double?> kwh26})>[];

    for (int r = 3; r < rows.length; r++) {
      final row = rows[r] as List? ?? [];
      if (row.length < 4) continue;
      final idpel = (row[0] ?? '').toString().trim();
      final nama = (row[1] ?? '').toString().trim();
      if (idpel.isEmpty && nama.isEmpty) continue;
      final tarif = (row[2] ?? '').toString().trim();
      final daya = parseCellNumber(row[3]) ?? 0;
      final kva = daya > 0 ? daya / 1000.0 : 0.0;

      List<double?> readSlice(int start) => List.generate(12, (m) {
        final ci = start + m;
        return ci < row.length ? parseCellNumber(row[ci]) : null;
      });

      final rawJn25 = readSlice(16);
      final rawJn26 = readSlice(28);
      final kwh25 = readSlice(53);
      final kwh26 = readSlice(65);

      List<double?> calcJn(List<double?> kArr, List<double?> rjArr) => List.generate(12, (m) {
        if (kva > 0 && kArr[m] != null) return kArr[m]! / kva;
        final rj = rjArr[m];
        return (rj != null && rj <= 750) ? rj : null;
      });

      final jn25 = calcJn(kwh25, rawJn25);
      final jn26 = calcJn(kwh26, rawJn26);

      for (int m = 0; m < 12; m++) {
        if ((kwh26[m] ?? 0) > 0 || (jn26[m] ?? 0) > 0) {
          if (m > latestM) latestM = m;
        }
      }
      raw.add((idpel: idpel, nama: nama, tarif: tarif, daya: daya, jn25: jn25, jn26: jn26, kwh25: kwh25, kwh26: kwh26));
    }

    final prevM = math.max(0, latestM - 1);
    double totalDaya = 0, totalKwh26 = 0, totalKwh25 = 0, jn26Sum = 0, jn25Sum = 0;
    int jn26Cnt = 0, jn25Cnt = 0;

    final customers = raw.map((c) {
      double k26Tot = 0, k25Tot = 0;
      int k26Act = 0;
      final actJn26 = <double>[], actJn25 = <double>[], allJn26 = <double>[];

      for (int m = 0; m <= latestM; m++) {
        final kv26 = c.kwh26[m];
        final kv25 = c.kwh25[m];
        final jv26 = c.jn26[m];
        final jv25 = c.jn25[m];
        if (kv26 != null) {
          k26Tot += kv26;
          if (kv26 > 0) k26Act++;
        }
        if (kv25 != null) k25Tot += kv25;
        if (jv26 != null) {
          allJn26.add(jv26);
          if (jv26 > 0) actJn26.add(jv26);
        }
        if (jv25 != null && jv25 > 0) actJn25.add(jv25);
      }

      final avgJn26 = actJn26.isEmpty ? 0.0 : actJn26.reduce((a, b) => a + b) / actJn26.length;
      final avgJn25 = actJn25.isEmpty ? 0.0 : actJn25.reduce((a, b) => a + b) / actJn25.length;
      final minJn26 = allJn26.isEmpty ? 0.0 : allJn26.reduce(math.min);
      final maxJn26 = allJn26.isEmpty ? 0.0 : allJn26.reduce(math.max);
      final actMin = actJn26.isEmpty ? 0.0 : actJn26.reduce(math.min);
      final actMax = actJn26.isEmpty ? 0.0 : actJn26.reduce(math.max);

      double? cv;
      if (actJn26.length >= 3 && avgJn26 > 0) {
        final variance = actJn26.fold<double>(0, (s, x) => s + math.pow(x - avgJn26, 2)) / actJn26.length;
        cv = (math.sqrt(variance) / avgJn26) * 100;
      }

      final recent6 = <double?>[];
      for (int m = math.max(0, latestM - 5); m <= latestM; m++) {
        recent6.add(c.jn26[m]);
      }

      final kCurr = c.kwh26[latestM] ?? 0;
      final kPrev = c.kwh26[prevM] ?? 0;
      final jCurr = c.jn26[latestM] ?? 0;
      final jPrev = c.jn26[prevM] ?? 0;

      final kYoyD = k26Tot - k25Tot;
      final jYoyD = avgJn26 - avgJn25;
      final kMomD = kCurr - kPrev;
      final jMomD = jCurr - jPrev;

      final enough = allJn26.length >= 3;
      totalDaya += c.daya;
      totalKwh26 += k26Tot;
      totalKwh25 += k25Tot;
      if (avgJn26 > 0) { jn26Sum += avgJn26; jn26Cnt++; }
      if (avgJn25 > 0) { jn25Sum += avgJn25; jn25Cnt++; }

      return AmrCustomer(
        idpel: c.idpel,
        nama: c.nama,
        tarif: c.tarif,
        daya: c.daya,
        kwh26Total: k26Tot,
        kwh25Matched: k25Tot,
        kwh26Avg: k26Act > 0 ? k26Tot / k26Act : 0,
        avgJn26: avgJn26,
        avgJn25: avgJn25,
        minJn26: minJn26,
        maxJn26: maxJn26,
        cvJn26: cv,
        recentJn6: recent6,
        kwhCurr: kCurr,
        kwhPrev: kPrev,
        jnCurr: jCurr,
        jnPrev: jPrev,
        kwhYoyDelta: kYoyD,
        kwhYoyPct: k25Tot > 0 ? (kYoyD / k25Tot) * 100 : null,
        jnYoyDelta: jYoyD,
        jnYoyPct: avgJn25 > 0 ? (jYoyD / avgJn25) * 100 : null,
        kwhMomDelta: kMomD,
        kwhMomPct: kPrev > 0 ? (kMomD / kPrev) * 100 : null,
        jnMomDelta: jMomD,
        jnMomPct: jPrev > 0 ? (jMomD / jPrev) * 100 : null,
        isStrictLt40: enough && maxJn26 < 40,
        isRmOrLt40: enough && maxJn26 <= 40.5,
        isRange40100: actJn26.length >= 3 && actMin >= 40 && actMax <= 100 && allJn26.every((v) => v >= 40 && v <= 100),
        isFlatStrict: actJn26.length >= 3 && cv != null && (cv <= 2.0 || (actMax - actMin) <= 2.5),
        isFlatModerate: actJn26.length >= 3 && cv != null && (cv <= 5.0 || (actMax - actMin) <= 5.0),
      );
    }).toList();

    return AnevAmrData(
      customers: customers,
      latestMonthIdx: latestM,
      prevMonthIdx: prevM,
      latestMonthName: monthsFull[latestM],
      prevMonthName: monthsFull[prevM],
      latestMonthShort: monthsShort[latestM],
      prevMonthShort: monthsShort[prevM],
      totalDaya: totalDaya,
      totalKwh2026: totalKwh26,
      totalKwh2025Matched: totalKwh25,
      avgJn2026: jn26Cnt > 0 ? jn26Sum / jn26Cnt : 0,
      avgJn2025Matched: jn25Cnt > 0 ? jn25Sum / jn25Cnt : 0,
    );
  }
}

class KinerjaNote {
  final String supportUp3;
  final String lessonLearn;
  final String strategiTindakLanjut;
  final String updatedAt;

  const KinerjaNote({
    this.supportUp3 = '',
    this.lessonLearn = '',
    this.strategiTindakLanjut = '',
    this.updatedAt = '',
  });

  factory KinerjaNote.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const KinerjaNote();
    return KinerjaNote(
      supportUp3: (json['supportUp3'] ?? '').toString(),
      lessonLearn: (json['lessonLearn'] ?? '').toString(),
      strategiTindakLanjut: (json['strategiTindakLanjut'] ?? '').toString(),
      updatedAt: (json['updatedAt'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'supportUp3': supportUp3,
        'lessonLearn': lessonLearn,
        'strategiTindakLanjut': strategiTindakLanjut,
        'updatedAt': updatedAt,
      };
}

class DashboardData {
  final String source;
  final String fetchedAt;
  final ParsedMetricSheet kwh;
  final ParsedMetricSheet va;
  final ParsedMetricSheet pelanggan;
  final WaitingSegmentSummary dt1Phasa;
  final WaitingSegmentSummary dt6600;
  final WaitingSegmentSummary dtGt197;
  final AnevAmrData anevAmr;

  const DashboardData({
    required this.source,
    required this.fetchedAt,
    required this.kwh,
    required this.va,
    required this.pelanggan,
    required this.dt1Phasa,
    required this.dt6600,
    required this.dtGt197,
    required this.anevAmr,
  });

  int get latestActiveMonthIdx => [
        kwh.latestActiveIdx,
        va.latestActiveIdx,
        pelanggan.latestActiveIdx,
        0,
      ].reduce(math.max);

  List<WaitingItem> get allWaitingItems => [...dt1Phasa.items, ...dt6600.items, ...dtGt197.items];
  int get totalWaitingCount => dt1Phasa.count + dt6600.count + dtGt197.count;
  double get totalWaitingDaya => dt1Phasa.totalDayaBaru + dt6600.totalDayaBaru + dtGt197.totalDayaBaru;

  factory DashboardData.fromJson(Map<String, dynamic> json) {
    final sheets = (json['sheets'] as Map<String, dynamic>?) ?? {};
    return DashboardData(
      source: (json['source'] ?? 'snapshot').toString(),
      fetchedAt: (json['fetchedAt'] ?? DateTime.now().toIso8601String()).toString(),
      kwh: ParsedMetricSheet.fromJson(sheets['kwh'] as Map<String, dynamic>?),
      va: ParsedMetricSheet.fromJson(sheets['va'] as Map<String, dynamic>?),
      pelanggan: ParsedMetricSheet.fromJson(sheets['pelanggan'] as Map<String, dynamic>?),
      dt1Phasa: WaitingSegmentSummary.parse(sheets['dt1Phasa'] as Map<String, dynamic>?, 'dt1Phasa', '1 Phasa'),
      dt6600: WaitingSegmentSummary.parse(sheets['dt6600'] as Map<String, dynamic>?, 'dt6600', '6.600 – 197.000 VA'),
      dtGt197: WaitingSegmentSummary.parse(sheets['dtGt197'] as Map<String, dynamic>?, 'dtGt197', '>197.000 VA'),
      anevAmr: AnevAmrData.parse(sheets['anevAmr'] as Map<String, dynamic>?),
    );
  }
}
