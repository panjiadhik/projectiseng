import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models/monitoring_models.dart';
import '../theme/aurora_theme.dart';

class KinerjaScreen extends StatefulWidget {
  final String kinerjaKey;
  final String title;
  final ParsedMetricSheet sheet;
  final int monthIdx;
  final Color accent;
  final KinerjaNote note;
  final Future<void> Function(String supportUp3, String lessonLearn, String strategi) onSaveNote;
  final VoidCallback onOpenWhatsApp;

  const KinerjaScreen({
    super.key,
    required this.kinerjaKey,
    required this.title,
    required this.sheet,
    required this.monthIdx,
    required this.accent,
    required this.note,
    required this.onSaveNote,
    required this.onOpenWhatsApp,
  });

  @override
  State<KinerjaScreen> createState() => _KinerjaScreenState();
}

class _KinerjaScreenState extends State<KinerjaScreen> {
  String _vaUnit = 'MVA';
  late TextEditingController _supCtrl;
  late TextEditingController _lesCtrl;
  late TextEditingController _strCtrl;
  bool _dirty = false;

  @override
  void initState() {
    super.initState();
    _supCtrl = TextEditingController(text: widget.note.supportUp3);
    _lesCtrl = TextEditingController(text: widget.note.lessonLearn);
    _strCtrl = TextEditingController(text: widget.note.strategiTindakLanjut);
  }

  @override
  void didUpdateWidget(covariant KinerjaScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.monthIdx != widget.monthIdx || oldWidget.note.updatedAt != widget.note.updatedAt) {
      if (!_dirty) {
        _supCtrl.text = widget.note.supportUp3;
        _lesCtrl.text = widget.note.lessonLearn;
        _strCtrl.text = widget.note.strategiTindakLanjut;
      }
    }
  }

  @override
  void dispose() {
    _supCtrl.dispose();
    _lesCtrl.dispose();
    _strCtrl.dispose();
    super.dispose();
  }

  String _fmtVal(double val) {
    if (widget.kinerjaKey == 'kwh') return fmtKwhSmart(val);
    if (widget.kinerjaKey == 'va') return fmtVaUnit(val, _vaUnit);
    return '${fmtInt(val)} Plg';
  }

  @override
  Widget build(BuildContext context) {
    final sheet = widget.sheet;
    if (sheet.months.isEmpty) {
      return const Center(child: Text('Data belum tersedia.'));
    }
    final idx = widget.monthIdx.clamp(0, sheet.months.length - 1);
    final m = sheet.months[idx];
    final maxMonthVal = sheet.months.fold<double>(1, (mx, x) => math.max(mx, x.total));

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(widget.title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                  Text('Periode Acuan: ${m.monthId} 2026 • Read-Only Data', style: const TextStyle(fontSize: 12, color: Colors.grey)),
                ],
              ),
            ),
            if (widget.kinerjaKey == 'va')
              SegmentedButton<String>(
                showSelectedIcon: false,
                style: ButtonStyle(visualDensity: VisualDensity.compact),
                segments: const [
                  ButtonSegment(value: 'MVA', label: Text('MVA')),
                  ButtonSegment(value: 'kVA', label: Text('kVA')),
                  ButtonSegment(value: 'VA', label: Text('VA')),
                ],
                selected: {_vaUnit},
                onSelectionChanged: (s) => setState(() => _vaUnit = s.first),
              ),
          ],
        ),
        const SizedBox(height: 14),

        // Summary KPI Row
        Row(
          children: [
            Expanded(
              child: GlassCard(
                topAccent: widget.accent,
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('TOTAL ${m.monthShort.toUpperCase()}', style: const TextStyle(fontSize: 10.5, color: Colors.grey, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 4),
                    Text(_fmtVal(m.total), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: GlassCard(
                topAccent: AuroraColors.violet,
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('KOMPOSISI TR / TM', style: TextStyle(fontSize: 10.5, color: Colors.grey, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 4),
                    Text('TR: ${_fmtVal(m.trTotal)}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AuroraColors.cyan)),
                    Text('TM: ${_fmtVal(m.tmTotal)}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AuroraColors.violet)),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // Monthly Bar Breakdown (Clean Native Bars)
        GlassCard(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Tren Bulanan 2026 (TR & TM)', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
              const SizedBox(height: 10),
              ...sheet.months.where((x) => x.hasData).map((x) {
                final ratio = (x.total / maxMonthVal).clamp(0.0, 1.0);
                final isSelected = x.idx == idx;
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 40,
                        child: Text(
                          x.monthShort,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                            color: isSelected ? widget.accent : null,
                          ),
                        ),
                      ),
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: LinearProgressIndicator(
                            value: ratio,
                            minHeight: 11,
                            color: isSelected ? widget.accent : widget.accent.withValues(alpha: 0.55),
                            backgroundColor: Colors.grey.withValues(alpha: 0.16),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      SizedBox(
                        width: 92,
                        child: Text(
                          _fmtVal(x.total),
                          textAlign: TextAlign.right,
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Editable 3-Column Evaluasi Kinerja (Support UP3 Purwakarta, Lesson Learn, Strategi Tindak Lanjut)
        GlassCard(
          topAccent: AuroraColors.emerald,
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Evaluasi Kinerja (${m.monthId} 2026)', style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700)),
                        const Text('Kolom Support UP3 Purwakarta, Lesson Learn & Strategi (Editable)', style: TextStyle(fontSize: 11.5, color: Colors.grey)),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: (_dirty ? AuroraColors.amber : AuroraColors.emerald).withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      _dirty ? 'Belum disimpan' : 'Tersimpan',
                      style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: _dirty ? AuroraColors.amber : AuroraColors.emerald),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              _buildNoteField('1. Support UP3 Purwakarta', _supCtrl, AuroraColors.cyan),
              const SizedBox(height: 12),
              _buildNoteField('2. Lesson Learn', _lesCtrl, AuroraColors.yellow),
              const SizedBox(height: 12),
              _buildNoteField('3. Strategi Tindak Lanjut', _strCtrl, AuroraColors.emerald),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.chat_rounded, size: 17),
                      label: const Text('Format WA'),
                      onPressed: widget.onOpenWhatsApp,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton.icon(
                      icon: const Icon(Icons.save_rounded, size: 17),
                      label: const Text('Simpan Catatan'),
                      onPressed: () async {
                        await widget.onSaveNote(_supCtrl.text, _lesCtrl.text, _strCtrl.text);
                        if (mounted) setState(() => _dirty = false);
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildNoteField(String label, TextEditingController ctrl, Color badgeColor) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: badgeColor)),
        const SizedBox(height: 5),
        TextField(
          controller: ctrl,
          minLines: 3,
          maxLines: 6,
          onChanged: (_) {
            if (!_dirty) setState(() => _dirty = true);
          },
          style: const TextStyle(fontSize: 13, height: 1.5),
          decoration: InputDecoration(
            hintText: 'Tuliskan $label...',
            filled: true,
            fillColor: Colors.white.withValues(alpha: Theme.of(context).brightness == Brightness.dark ? 0.05 : 0.65),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(11)),
          ),
        ),
      ],
    );
  }
}
