import 'package:flutter/material.dart';
import '../models/monitoring_models.dart';
import '../theme/aurora_theme.dart';

class RingkasanScreen extends StatefulWidget {
  final DashboardData data;
  final int monthIdx;
  final Future<void> Function(String text) onCopyInsight;

  const RingkasanScreen({
    super.key,
    required this.data,
    required this.monthIdx,
    required this.onCopyInsight,
  });

  @override
  State<RingkasanScreen> createState() => _RingkasanScreenState();
}

class _RingkasanScreenState extends State<RingkasanScreen> {
  String _spotMode = 'kinerja';
  String _dtFilter = 'all';
  String _dtQuery = '';
  String _amrTopMode = 'kwh2026';
  String _amrAnomMode = 'flat';
  bool _flatStrict = false;
  bool _includeRm = true;

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    final idx = widget.monthIdx.clamp(0, data.kwh.months.length - 1);
    final mKwh = data.kwh.months[idx];
    final mVa = data.va.months[idx];
    final mPel = data.pelanggan.months[idx];
    final ytdKwh = data.kwh.months.take(idx + 1).fold<double>(0, (s, m) => s + (m.hasData ? m.total : 0));
    final indTmShare = mKwh.total > 0 ? ((mKwh.byTariff['I']?.tm ?? 0) / mKwh.total) * 100 : 0.0;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
      children: [
        _buildSpotlightCard(data, mKwh, mVa, mPel, ytdKwh, indTmShare),
        const SizedBox(height: 16),
        _buildHeroKpis(mKwh, mVa, mPel, ytdKwh, indTmShare),
        const SizedBox(height: 20),
        const _SectionTitle(
          title: 'Pencapaian Growth vs Target 2026',
          subtitle: 'Realisasi kumulatif terhadap target masing-masing sheet',
        ),
        const SizedBox(height: 10),
        _buildGrowthCard('GROWTH KWH', data.kwh, AuroraColors.cyan, fmtKwhSmart),
        const SizedBox(height: 10),
        _buildGrowthCard('GROWTH DAYA (MVA)', data.va, AuroraColors.yellow, (v) => fmtVaUnit(v, 'MVA')),
        const SizedBox(height: 10),
        _buildGrowthCard('GROWTH PELANGGAN', data.pelanggan, AuroraColors.emerald, (v) => '${fmtInt(v)} Plg'),
        const SizedBox(height: 22),
        _buildDaftarTungguSection(data),
        const SizedBox(height: 22),
        _buildAnevAmrSection(data.anevAmr),
      ],
    );
  }

  Widget _buildSpotlightCard(
    DashboardData data,
    MonthEntry mKwh,
    MonthEntry mVa,
    MonthEntry mPel,
    double ytdKwh,
    double indTmShare,
  ) {
    final gKwh = data.kwh.latestGrowthWithTargetIdx >= 0 ? data.kwh.months[data.kwh.latestGrowthWithTargetIdx] : null;
    final gVa = data.va.latestGrowthWithTargetIdx >= 0 ? data.va.months[data.va.latestGrowthWithTargetIdx] : null;
    final gPel = data.pelanggan.latestGrowthWithTargetIdx >= 0 ? data.pelanggan.months[data.pelanggan.latestGrowthWithTargetIdx] : null;

    String title;
    String desc;
    List<({String label, String val, String sub, Color color})> tiles;

    if (_spotMode == 'growth') {
      final vaPct = gVa != null ? (gVa.realisasiGrowth! / gVa.targetGrowth!) * 100 : null;
      final kwhPct = gKwh != null ? (gKwh.realisasiGrowth! / gKwh.targetGrowth!) * 100 : null;
      final pelPct = gPel != null ? (gPel.realisasiGrowth! / gPel.targetGrowth!) * 100 : null;
      title = 'Growth Daya ${vaPct != null ? '${fmtDec(vaPct, 1)}%' : '—'} • Growth kWh ${kwhPct != null ? '${fmtDec(kwhPct, 1)}%' : '—'}';
      desc = 'Capaian penambahan daya melampaui target bulanan, sementara growth pelanggan di ${pelPct != null ? '${fmtDec(pelPct, 1)}%' : '—'}.';
      tiles = [
        (label: 'Growth kWh', val: kwhPct != null ? '${fmtDec(kwhPct, 1)}%' : '—', sub: gKwh != null ? fmtKwhSmart(gKwh.realisasiGrowth) : '—', color: AuroraColors.cyan),
        (label: 'Growth Daya', val: vaPct != null ? '${fmtDec(vaPct, 1)}%' : '—', sub: gVa != null ? fmtVaUnit(gVa.realisasiGrowth, 'MVA') : '—', color: AuroraColors.yellow),
        (label: 'Growth Plg', val: pelPct != null ? '${fmtDec(pelPct, 1)}%' : '—', sub: gPel != null ? '${fmtInt(gPel.realisasiGrowth)} plg' : '—', color: AuroraColors.emerald),
      ];
    } else if (_spotMode == 'antrean') {
      final topProj = data.dtGt197.items.firstOrNull;
      title = '${data.totalWaitingCount} Antrean Daftar Tunggu • Potensi ${fmtVaSmart(data.totalWaitingDaya)}';
      desc = topProj != null
          ? 'Proyek terbesar: ${topProj.nama} (${fmtVaSmart(topProj.dayaBaru)}). ${data.dt6600.paidCount} pemohon 6,6–197 kVA sudah bayar.'
          : 'Pantauan antrean penyambungan baru dan tambah daya seluruh segmen.';
      tiles = [
        (label: '1 Phasa', val: '${data.dt1Phasa.count} Plg', sub: fmtVaSmart(data.dt1Phasa.totalDayaBaru), color: AuroraColors.cyan),
        (label: '6,6–197 kVA', val: '${data.dt6600.count} Plg', sub: fmtVaSmart(data.dt6600.totalDayaBaru), color: AuroraColors.yellow),
        (label: '>197 kVA', val: '${data.dtGt197.count} Proyek', sub: fmtVaSmart(data.dtGt197.totalDayaBaru), color: AuroraColors.violet),
      ];
    } else {
      title = 'ULP Pagaden ${mKwh.monthId} 2026: ${fmtKwhSmart(mKwh.total)} • ${fmtVaUnit(mVa.total, 'MVA')}';
      desc = 'Akumulasi penjualan YTD mencapai ${fmtKwhSmart(ytdKwh)} dengan ${fmtInt(mPel.total)} pelanggan aktif (Industri TM ${fmtDec(indTmShare, 1)}% kWh).';
      tiles = [
        (label: 'Penjualan YTD', val: fmtKwhSmart(ytdKwh), sub: '${mKwh.monthShort}: ${fmtKwhSmart(mKwh.total)}', color: AuroraColors.cyan),
        (label: 'Daya Tersambung', val: fmtVaUnit(mVa.total, 'MVA'), sub: '${fmtInt(mPel.total)} plg aktif', color: AuroraColors.yellow),
        (label: 'Daftar Tunggu', val: fmtVaSmart(data.totalWaitingDaya), sub: '${data.totalWaitingCount} antrean', color: AuroraColors.violet),
      ];
    }

    return GlassCard(
      borderColor: AuroraColors.cyan.withValues(alpha: 0.45),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: [
                    AuroraColors.cyan.withValues(alpha: 0.25),
                    AuroraColors.violet.withValues(alpha: 0.25),
                  ]),
                  borderRadius: BorderRadius.circular(99),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.star_rounded, size: 14, color: AuroraColors.yellow),
                    SizedBox(width: 5),
                    Text('EXECUTIVE SPOTLIGHT', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, letterSpacing: 0.5)),
                  ],
                ),
              ),
              SegmentedButton<String>(
                showSelectedIcon: false,
                style: ButtonStyle(
                  visualDensity: VisualDensity.compact,
                  textStyle: WidgetStateProperty.all(const TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
                ),
                segments: const [
                  ButtonSegment(value: 'kinerja', label: Text('Kinerja')),
                  ButtonSegment(value: 'growth', label: Text('Growth')),
                  ButtonSegment(value: 'antrean', label: Text('Antrean')),
                ],
                selected: {_spotMode},
                onSelectionChanged: (s) => setState(() => _spotMode = s.first),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, height: 1.3)),
          const SizedBox(height: 6),
          Text(desc, style: TextStyle(fontSize: 12.5, height: 1.5, color: Theme.of(context).textTheme.bodySmall?.color?.withValues(alpha: 0.8))),
          const SizedBox(height: 14),
          Row(
            children: tiles.map((t) {
              return Expanded(
                child: Container(
                  margin: const EdgeInsets.only(right: 6),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: Theme.of(context).brightness == Brightness.dark ? 0.06 : 0.65),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(t.label, style: const TextStyle(fontSize: 10.5), maxLines: 1, overflow: TextOverflow.ellipsis),
                      const SizedBox(height: 3),
                      Text(t.val, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: t.color), maxLines: 1, overflow: TextOverflow.ellipsis),
                      Text(t.sub, style: const TextStyle(fontSize: 10), maxLines: 1, overflow: TextOverflow.ellipsis),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildHeroKpis(MonthEntry mKwh, MonthEntry mVa, MonthEntry mPel, double ytdKwh, double indTmShare) {
    final kwhTrPct = mKwh.total > 0 ? mKwh.trTotal / mKwh.total : 0.0;
    final vaTrPct = mVa.total > 0 ? mVa.trTotal / mVa.total : 0.0;
    final kwhPerPlg = mPel.total > 0 ? mKwh.total / mPel.total : 0.0;

    return GridView.count(
      crossAxisCount: MediaQuery.of(context).size.width >= 720 ? 4 : 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      childAspectRatio: MediaQuery.of(context).size.width >= 720 ? 1.45 : 1.15,
      children: [
        _KpiTile(
          eyebrow: 'TOTAL PENJUALAN ENERGI',
          value: fmtKwhSmart(mKwh.total),
          sub: 'YTD: ${fmtKwhSmart(ytdKwh)}',
          footer: 'TR ${fmtDec(kwhTrPct * 100, 1)}% • TM ${fmtDec((1 - kwhTrPct) * 100, 1)}%',
          progress: kwhTrPct,
          accent: AuroraColors.cyan,
        ),
        _KpiTile(
          eyebrow: 'TOTAL DAYA TERSAMBUNG',
          value: fmtVaUnit(mVa.total, 'MVA'),
          sub: '${fmtInt(mVa.total)} VA',
          footer: 'TR ${fmtDec(vaTrPct * 100, 1)}% • TM ${fmtDec((1 - vaTrPct) * 100, 1)}%',
          progress: vaTrPct,
          accent: AuroraColors.yellow,
        ),
        _KpiTile(
          eyebrow: 'TOTAL PELANGGAN AKTIF',
          value: fmtInt(mPel.total),
          sub: 'TR ${fmtInt(mPel.trTotal)} • TM ${fmtInt(mPel.tmTotal)}',
          footer: 'Bulan ${mPel.monthId} 2026',
          progress: mPel.total > 0 ? mPel.trTotal / mPel.total : 0,
          accent: AuroraColors.emerald,
        ),
        _KpiTile(
          eyebrow: 'INTENSITAS & INDUSTRI TM',
          value: '${fmtDec(kwhPerPlg, 1)} kWh',
          sub: 'Rata-rata / plg / bln',
          footer: 'Industri TM: ${fmtDec(indTmShare, 1)}% kWh',
          progress: (indTmShare / 100).clamp(0.0, 1.0),
          accent: AuroraColors.violet,
        ),
      ],
    );
  }

  Widget _buildGrowthCard(String label, ParsedMetricSheet sheet, Color accent, String Function(double?) fmt) {
    final gIdx = sheet.latestGrowthWithTargetIdx >= 0 ? sheet.latestGrowthWithTargetIdx : sheet.latestGrowthIdx;
    final m = gIdx >= 0 ? sheet.months[gIdx] : null;
    final pct = (m != null && (m.targetGrowth ?? 0) > 0) ? (m.realisasiGrowth! / m.targetGrowth!) * 100 : 0.0;

    return GlassCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: accent)),
                  Text('Data terisi: ${m?.monthId ?? '—'} 2026', style: const TextStyle(fontSize: 11.5)),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: (pct >= 100 ? AuroraColors.emerald : AuroraColors.amber).withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(
                  '${fmtDec(pct, 1)}%',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: pct >= 100 ? AuroraColors.emerald : AuroraColors.amber,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Realisasi: ${fmt(m?.realisasiGrowth)}', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
              Text('Target: ${fmt(m?.targetGrowth)}', style: const TextStyle(fontSize: 12.5)),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: (pct / 100).clamp(0.0, 1.0),
              minHeight: 7,
              color: accent,
              backgroundColor: Colors.grey.withValues(alpha: 0.2),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDaftarTungguSection(DashboardData data) {
    final baseItems = _dtFilter == 'all'
        ? data.allWaitingItems
        : _dtFilter == 'dt1Phasa'
            ? data.dt1Phasa.items
            : _dtFilter == 'dt6600'
                ? data.dt6600.items
                : data.dtGt197.items;
    final q = _dtQuery.trim().toLowerCase();
    final filtered = q.isEmpty
        ? baseItems
        : baseItems.where((it) => it.nama.toLowerCase().contains(q) || it.idpel.toLowerCase().contains(q) || it.status.toLowerCase().contains(q)).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionTitle(
          title: 'Monitoring Daftar Tunggu (${data.totalWaitingCount} Permohonan)',
          subtitle: 'Potensi total daya baru: ${fmtVaSmart(data.totalWaitingDaya)}',
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ChoiceChip(
              label: Text('Semua (${data.totalWaitingCount})'),
              selected: _dtFilter == 'all',
              onSelected: (_) => setState(() => _dtFilter = 'all'),
            ),
            ChoiceChip(
              label: Text('1 Phasa (${data.dt1Phasa.count})'),
              selected: _dtFilter == 'dt1Phasa',
              onSelected: (_) => setState(() => _dtFilter = 'dt1Phasa'),
            ),
            ChoiceChip(
              label: Text('6,6–197 kVA (${data.dt6600.count})'),
              selected: _dtFilter == 'dt6600',
              onSelected: (_) => setState(() => _dtFilter = 'dt6600'),
            ),
            ChoiceChip(
              label: Text('>197 kVA (${data.dtGt197.count})'),
              selected: _dtFilter == 'dtGt197',
              onSelected: (_) => setState(() => _dtFilter = 'dtGt197'),
            ),
          ],
        ),
        const SizedBox(height: 10),
        GlassCard(
          padding: const EdgeInsets.all(14),
          child: Column(
            children: [
              TextField(
                decoration: InputDecoration(
                  hintText: 'Cari nama pemohon / IDPEL / status...',
                  prefixIcon: const Icon(Icons.search, size: 18),
                  isDense: true,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                ),
                onChanged: (v) => setState(() => _dtQuery = v),
              ),
              const SizedBox(height: 10),
              ...filtered.take(25).map((it) => Container(
                    padding: const EdgeInsets.symmetric(vertical: 9),
                    decoration: BoxDecoration(
                      border: Border(bottom: BorderSide(color: Colors.white.withValues(alpha: 0.08))),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(it.nama, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                              const SizedBox(height: 2),
                              Text(
                                '${it.segLabel} • ${it.tarif.isEmpty ? '-' : it.tarif} • ${it.layanan}${it.status.isNotEmpty ? ' • ${it.status}' : ''}',
                                style: const TextStyle(fontSize: 11.5, color: Colors.grey),
                              ),
                            ],
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(fmtVaSmart(it.dayaBaru), style: const TextStyle(fontWeight: FontWeight.w700, color: AuroraColors.cyan, fontSize: 13)),
                            if (it.durasi != null)
                              Text('${it.durasi} hari', style: const TextStyle(fontSize: 11, color: AuroraColors.rose, fontWeight: FontWeight.w600)),
                          ],
                        ),
                      ],
                    ),
                  )),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildAnevAmrSection(AnevAmrData amr) {
    final topList = amr.top20(_amrTopMode);
    final anomList = amr.anomalyList(_amrAnomMode, flatStrict: _flatStrict, includeRm: _includeRm);
    final top20Kwh = amr.top20('kwh2026');
    final top20Sum = top20Kwh.fold<double>(0, (s, c) => s + c.kwh26Total);
    final paretoPct = amr.totalKwh2026 > 0 ? (top20Sum / amr.totalKwh2026) * 100 : 0.0;
    final yoyPct = amr.totalKwh2025Matched > 0 ? ((amr.totalKwh2026 - amr.totalKwh2025Matched) / amr.totalKwh2025Matched) * 100 : 0.0;
    final leadKwh = top20Kwh.firstOrNull;
    final leadJn = amr.top20('jn2026').firstOrNull;
    final leadYoy = amr.top20('kwhYoy').firstOrNull;
    final leadMom = amr.top20('kwhMom').firstOrNull;
    final flatStrictCnt = amr.anomalyList('flat', flatStrict: true).length;
    final lt40RmCnt = amr.anomalyList('lt40', includeRm: true).length;
    final r40100Cnt = amr.anomalyList('r40100').length;

    final geminiHeadline = 'Top 20 AMR Kuasai ${fmtDec(paretoPct, 1)}% kWh 2026 (${fmtKwhSmart(top20Sum)}) • YoY ${yoyPct >= 0 ? '+' : ''}${fmtDec(yoyPct, 2)}%';
    final geminiFullText = '$geminiHeadline\n'
        '• Top #1 kWh: ${leadKwh?.nama ?? '-'} (${fmtKwhSmart(leadKwh?.kwh26Total)})\n'
        '• Top #1 Jam Nyala: ${leadJn?.nama ?? '-'} (${fmtDec(leadJn?.avgJn26, 1)} JN/bln)\n'
        '• Lonjakan YoY #1: ${leadYoy?.nama ?? '-'} (+${fmtKwhSmart(leadYoy?.kwhYoyDelta)})\n'
        '• Lonjakan MoM #1: ${leadMom?.nama ?? '-'} (+${fmtKwhSmart(leadMom?.kwhMomDelta)})\n'
        '• Audit Anomali: $flatStrictCnt Flat Ketat, $lt40RmCnt Pelanggan ≤40 JN, $r40100Cnt Range 40–100 JN.';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionTitle(
          title: 'ANEV Pelanggan AMR (${amr.count} Pelanggan)',
          subtitle: 'YTD ${fmtKwhSmart(amr.totalKwh2026)} • Rata-rata ${fmtDec(amr.avgJn2026, 1)} Jam Nyala/bln',
        ),
        const SizedBox(height: 10),

        // AI Gemini Insight Card
        GlassCard(
          borderColor: AuroraColors.violet.withValues(alpha: 0.5),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.auto_awesome, size: 16, color: AuroraColors.cyan),
                      SizedBox(width: 6),
                      Text('AI GEMINI INSIGHT • ANEV AMR', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AuroraColors.cyan)),
                    ],
                  ),
                  TextButton.icon(
                    onPressed: () => widget.onCopyInsight(geminiFullText),
                    icon: const Icon(Icons.copy, size: 14),
                    label: const Text('Salin', style: TextStyle(fontSize: 12)),
                  ),
                ],
              ),
              Text(geminiHeadline, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              Text(
                '• Top #1 kWh: ${leadKwh?.nama ?? '—'} (${fmtKwhSmart(leadKwh?.kwh26Total)}) | Top #1 JN: ${leadJn?.nama ?? '—'} (${fmtDec(leadJn?.avgJn26, 1)} JN)\n'
                '• Lonjakan YoY #1: ${leadYoy?.nama ?? '—'} (+${fmtKwhSmart(leadYoy?.kwhYoyDelta)})\n'
                '• Lonjakan MoM #1 (${amr.latestMonthShort}): ${leadMom?.nama ?? '—'} (+${fmtKwhSmart(leadMom?.kwhMomDelta)})\n'
                '• Audit Anomali: $flatStrictCnt Flat Ketat • $lt40RmCnt Pelanggan ≤40 JN • $r40100Cnt Range 40–100 JN',
                style: const TextStyle(fontSize: 12.5, height: 1.55),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Top 20 Selector & List
        GlassCard(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Daftar Top 20 Pelanggan ANEV AMR', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
              const SizedBox(height: 10),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final tab in const [
                      (k: 'kwh2026', l: 'Top 20 kWh 26'),
                      (k: 'jn2026', l: 'Top 20 JN 26'),
                      (k: 'kwhYoy', l: 'kWh YoY'),
                      (k: 'jnYoy', l: 'Rata² JN YoY'),
                      (k: 'kwhMom', l: 'kWh MoM'),
                      (k: 'jnMom', l: 'JN MoM'),
                    ])
                      Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: ChoiceChip(
                          label: Text(tab.l, style: const TextStyle(fontSize: 11.5)),
                          selected: _amrTopMode == tab.k,
                          onSelected: (_) => setState(() => _amrTopMode = tab.k),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              ...topList.asMap().entries.map((entry) {
                final rank = entry.key + 1;
                final c = entry.value;
                String metricVal;
                String metricSub;
                if (_amrTopMode == 'kwh2026') {
                  metricVal = fmtKwhSmart(c.kwh26Total);
                  metricSub = '${fmtDec(c.avgJn26, 1)} JN/bln';
                } else if (_amrTopMode == 'jn2026') {
                  metricVal = '${fmtDec(c.avgJn26, 1)} JN';
                  metricSub = fmtKwhSmart(c.kwh26Total);
                } else if (_amrTopMode == 'kwhYoy') {
                  metricVal = '+${fmtKwhSmart(c.kwhYoyDelta)}';
                  metricSub = c.kwhYoyPct != null ? '+${fmtDec(c.kwhYoyPct, 1)}% YoY' : 'Baru';
                } else if (_amrTopMode == 'jnYoy') {
                  metricVal = '+${fmtDec(c.jnYoyDelta, 1)} JN';
                  metricSub = '${fmtDec(c.avgJn25, 0)} → ${fmtDec(c.avgJn26, 0)} JN';
                } else if (_amrTopMode == 'kwhMom') {
                  metricVal = '+${fmtKwhSmart(c.kwhMomDelta)}';
                  metricSub = c.kwhMomPct != null ? '+${fmtDec(c.kwhMomPct, 1)}% MoM' : 'Baru';
                } else {
                  metricVal = '+${fmtDec(c.jnMomDelta, 1)} JN';
                  metricSub = '${fmtDec(c.jnPrev, 0)} → ${fmtDec(c.jnCurr, 0)} JN';
                }
                return Container(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    border: Border(bottom: BorderSide(color: Colors.white.withValues(alpha: 0.08))),
                  ),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 30,
                        child: Text(
                          '#$rank',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: rank == 1 ? AuroraColors.yellow : (rank <= 3 ? AuroraColors.cyan : Colors.grey),
                          ),
                        ),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(c.nama, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13), maxLines: 1, overflow: TextOverflow.ellipsis),
                            Text('${c.idpel} • ${c.tarif} • ${fmtVaSmart(c.daya)}', style: const TextStyle(fontSize: 11, color: Colors.grey)),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(metricVal, style: const TextStyle(fontWeight: FontWeight.w700, color: AuroraColors.cyan, fontSize: 12.5)),
                          Text(metricSub, style: const TextStyle(fontSize: 11, color: AuroraColors.emerald)),
                        ],
                      ),
                    ],
                  ),
                );
              }),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Anomaly Patterns Card (Flat, <40 JN, 40-100 JN)
        GlassCard(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Deteksi Pola Pemakaian Terus Menerus (2026)', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  ChoiceChip(
                    label: Text('Flat (${amr.anomalyList('flat', flatStrict: _flatStrict).length})'),
                    selected: _amrAnomMode == 'flat',
                    onSelected: (_) => setState(() => _amrAnomMode = 'flat'),
                  ),
                  ChoiceChip(
                    label: Text('< 40 JN (${amr.anomalyList('lt40', includeRm: _includeRm).length})'),
                    selected: _amrAnomMode == 'lt40',
                    onSelected: (_) => setState(() => _amrAnomMode = 'lt40'),
                  ),
                  ChoiceChip(
                    label: Text('40–100 JN (${amr.anomalyList('r40100').length})'),
                    selected: _amrAnomMode == 'r40100',
                    onSelected: (_) => setState(() => _amrAnomMode = 'r40100'),
                  ),
                ],
              ),
              if (_amrAnomMode == 'flat')
                SwitchListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Hanya Flat Ketat (CV ≤ 2%)', style: TextStyle(fontSize: 12.5)),
                  value: _flatStrict,
                  onChanged: (v) => setState(() => _flatStrict = v),
                ),
              if (_amrAnomMode == 'lt40')
                SwitchListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Sertakan Rekening Minimum (= 40 JN)', style: TextStyle(fontSize: 12.5)),
                  value: _includeRm,
                  onChanged: (v) => setState(() => _includeRm = v),
                ),
              const SizedBox(height: 6),
              ...anomList.take(30).map((c) => Container(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    decoration: BoxDecoration(
                      border: Border(bottom: BorderSide(color: Colors.white.withValues(alpha: 0.08))),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(c.nama, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13), maxLines: 1, overflow: TextOverflow.ellipsis),
                              Text('${c.idpel} • ${c.tarif} • ${fmtVaSmart(c.daya)}', style: const TextStyle(fontSize: 11, color: Colors.grey)),
                            ],
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text('${fmtDec(c.avgJn26, 1)} JN', style: const TextStyle(fontWeight: FontWeight.w700, color: AuroraColors.amber, fontSize: 12.5)),
                            Text(
                              'Min ${fmtDec(c.minJn26, 0)}–Maks ${fmtDec(c.maxJn26, 0)}${c.cvJn26 != null ? ' • CV ${fmtDec(c.cvJn26, 1)}%' : ''}',
                              style: const TextStyle(fontSize: 10.5, color: Colors.grey),
                            ),
                          ],
                        ),
                      ],
                    ),
                  )),
            ],
          ),
        ),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;
  final String subtitle;
  const _SectionTitle({required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700)),
        const SizedBox(height: 2),
        Text(subtitle, style: const TextStyle(fontSize: 12, color: Colors.grey)),
      ],
    );
  }
}

class _KpiTile extends StatelessWidget {
  final String eyebrow;
  final String value;
  final String sub;
  final String footer;
  final double progress;
  final Color accent;

  const _KpiTile({
    required this.eyebrow,
    required this.value,
    required this.sub,
    required this.footer,
    required this.progress,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      topAccent: accent,
      padding: const EdgeInsets.all(13),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(eyebrow, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600, letterSpacing: 0.4, color: Colors.grey), maxLines: 1, overflow: TextOverflow.ellipsis),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(value, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700), maxLines: 1, overflow: TextOverflow.ellipsis),
              Text(sub, style: const TextStyle(fontSize: 11, color: Colors.grey), maxLines: 1, overflow: TextOverflow.ellipsis),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(footer, style: const TextStyle(fontSize: 10.5), maxLines: 1, overflow: TextOverflow.ellipsis),
              const SizedBox(height: 4),
              ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: LinearProgressIndicator(
                  value: progress.clamp(0.0, 1.0),
                  minHeight: 5,
                  color: accent,
                  backgroundColor: Colors.grey.withValues(alpha: 0.2),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
