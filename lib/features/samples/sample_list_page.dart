import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/api.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../auth/auth_controller.dart';
import 'sample_form_page.dart';
import 'sample_models.dart';
import 'sample_query.dart';

class SampleListPage extends ConsumerStatefulWidget {
  const SampleListPage({super.key});
  @override
  ConsumerState<SampleListPage> createState() => _SampleListPageState();
}

class _SampleListPageState extends ConsumerState<SampleListPage> {
  final _feed = TextEditingController();
  final _po = TextEditingController();
  bool? _filterOpen;

  @override
  void dispose() {
    _feed.dispose();
    _po.dispose();
    super.dispose();
  }

  ListQuery get _q => ref.read(queryProvider);
  void _set(ListQuery q) => ref.read(queryProvider.notifier).set(q);

  void _applyText() => _set(_q.copyWith(feedCode: _feed.text.trim(), po: _po.text.trim(), page: 1));

  void _reset() {
    _feed.clear();
    _po.clear();
    _set(ListQuery.thisMonth());
  }

  Future<void> _pickRange() async {
    final q = _q;
    final r = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      initialDateRange: DateTimeRange(start: q.from, end: q.to),
    );
    if (r != null) _set(q.copyWith(from: r.start, to: r.end, page: 1));
  }

  void _preset(String key) {
    final n = DateTime.now();
    final today = DateTime(n.year, n.month, n.day);
    switch (key) {
      case 'today':
        _set(_q.copyWith(from: today, to: today, page: 1));
      case '7':
        _set(_q.copyWith(from: today.subtract(const Duration(days: 6)), to: today, page: 1));
      case 'month':
        _set(_q.copyWith(from: DateTime(n.year, n.month, 1), to: today, page: 1));
      case 'last':
        _set(_q.copyWith(from: DateTime(n.year, n.month - 1, 1), to: DateTime(n.year, n.month, 0), page: 1));
    }
  }

  Future<void> _open([int? id]) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => SampleFormPage(id: id)),
    );
    if (saved == true) ref.invalidate(samplesProvider);
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    final q = ref.watch(queryProvider);
    final samples = ref.watch(samplesProvider);
    final wide = MediaQuery.of(context).size.width >= 800;
    final open = _filterOpen ?? wide;

    return Scaffold(
      appBar: AppBar(
        title: const Row(children: [Icon(Icons.science_outlined), SizedBox(width: 8), Text('QC Pakan')]),
        actions: [
          if (auth.name != null && auth.name!.isNotEmpty && wide)
            Padding(padding: const EdgeInsets.only(right: 4), child: Center(child: Text(auth.name!))),
          IconButton(
            tooltip: 'Muat ulang',
            icon: const Icon(Icons.refresh),
            onPressed: () => ref.invalidate(samplesProvider),
          ),
          IconButton(
            tooltip: 'Keluar',
            icon: const Icon(Icons.logout),
            onPressed: () => ref.read(authProvider.notifier).logout(),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _open(),
        icon: const Icon(Icons.add),
        label: const Text('Input data'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    const Icon(Icons.filter_list, size: 20, color: AppTheme.blue),
                    const SizedBox(width: 6),
                    const Text('Filter', style: TextStyle(fontWeight: FontWeight.w600)),
                    const Spacer(),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      icon: Icon(open ? Icons.expand_less : Icons.expand_more),
                      onPressed: () => setState(() => _filterOpen = !open),
                    ),
                  ]),
                  if (open) ...[
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        OutlinedButton.icon(
                          onPressed: _pickRange,
                          icon: const Icon(Icons.date_range, size: 18),
                          label: Text('${dmy(q.from)} – ${dmy(q.to)}'),
                        ),
                        PopupMenuButton<String>(
                          tooltip: 'Pilih cepat',
                          onSelected: _preset,
                          child: const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 4),
                            child: Text('Pilih cepat ▾', style: TextStyle(color: AppTheme.blue)),
                          ),
                          itemBuilder: (_) => const [
                            PopupMenuItem(value: 'today', child: Text('Hari ini')),
                            PopupMenuItem(value: '7', child: Text('7 hari terakhir')),
                            PopupMenuItem(value: 'month', child: Text('Bulan ini')),
                            PopupMenuItem(value: 'last', child: Text('Bulan lalu')),
                          ],
                        ),
                        SizedBox(
                          width: 150,
                          child: TextField(
                            controller: _feed,
                            textCapitalization: TextCapitalization.characters,
                            onSubmitted: (_) => _applyText(),
                            decoration: const InputDecoration(labelText: 'Feed code'),
                          ),
                        ),
                        SizedBox(
                          width: 150,
                          child: TextField(
                            controller: _po,
                            onSubmitted: (_) => _applyText(),
                            decoration: const InputDecoration(labelText: 'PO'),
                          ),
                        ),
                        Dd<String?>(
                          label: 'Status',
                          width: 140,
                          value: q.status,
                          items: const [
                            DropdownMenuItem(value: null, child: Text('Semua')),
                            DropdownMenuItem(value: 'RELEASE', child: Text('Release')),
                            DropdownMenuItem(value: 'BLOKIR', child: Text('Blokir')),
                            DropdownMenuItem(value: 'OUTSPEC', child: Text('Outspec')),
                          ],
                          onChanged: (v) => _set(q.copyWith(status: v, page: 1)),
                        ),
                        Dd<int?>(
                          label: 'Shift',
                          width: 110,
                          value: q.shift,
                          items: const [
                            DropdownMenuItem(value: null, child: Text('Semua')),
                            DropdownMenuItem(value: 1, child: Text('1')),
                            DropdownMenuItem(value: 2, child: Text('2')),
                            DropdownMenuItem(value: 3, child: Text('3')),
                          ],
                          onChanged: (v) => _set(q.copyWith(shift: v, page: 1)),
                        ),
                        Dd<String?>(
                          label: 'Grouping',
                          width: 140,
                          value: q.grouping,
                          items: const [
                            DropdownMenuItem(value: null, child: Text('Semua')),
                            DropdownMenuItem(value: 'REGULER', child: Text('Reguler')),
                            DropdownMenuItem(value: 'EXTERNAL', child: Text('External')),
                          ],
                          onChanged: (v) => _set(q.copyWith(grouping: v, page: 1)),
                        ),
                        FilledButton(onPressed: _applyText, child: const Text('Terapkan')),
                        TextButton(onPressed: _reset, child: const Text('Reset')),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 10),
            Expanded(
              child: Panel(
                padding: EdgeInsets.zero,
                child: _body(samples, q),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _body(AsyncValue<PagedSamples> samples, ListQuery q) {
    final data = samples.value;
    if (data == null) {
      if (samples.hasError) {
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text(errorMessage(samples.error!), textAlign: TextAlign.center),
              const SizedBox(height: 12),
              FilledButton(onPressed: () => ref.invalidate(samplesProvider), child: const Text('Coba lagi')),
            ]),
          ),
        );
      }
      return const Center(child: CircularProgressIndicator());
    }
    return Column(
      children: [
        if (samples.isLoading) const LinearProgressIndicator(minHeight: 2),
        Expanded(
          child: data.items.isEmpty
              ? const Center(child: Text('Tidak ada data untuk filter ini.'))
              : _SampleTable(items: data.items, onTap: (s) => _open(s.id)),
        ),
        _Pager(data: data, q: q, onChange: _set),
      ],
    );
  }
}

class _Col {
  const _Col(this.label, this.width, [this.align = Alignment.centerLeft]);
  final String label;
  final double width;
  final Alignment align;
}

const _cols = <_Col>[
  _Col('Tanggal', 100),
  _Col('Shift', 60, Alignment.center),
  _Col('Feed code', 120),
  _Col('PO', 120),
  _Col('Mixer', 70),
  _Col('Pellet', 70),
  _Col('Packing', 80),
  _Col('PIC', 120),
  _Col('Grouping', 90),
  _Col('PDI %', 80, Alignment.centerRight),
  _Col('WB 3.35 %', 95, Alignment.centerRight),
  _Col('Hardness', 90, Alignment.centerRight),
  _Col('Status', 100, Alignment.center),
  _Col('', 44, Alignment.center),
];

class _SampleTable extends StatelessWidget {
  const _SampleTable({required this.items, required this.onTap});
  final List<SampleSummary> items;
  final void Function(SampleSummary) onTap;

  Widget _cell(int i, Widget child) => SizedBox(
        width: _cols[i].width,
        child: Align(alignment: _cols[i].align, child: child),
      );

  Widget _txt(int i, String? v, {FontWeight? w}) => _cell(
        i,
        Text(v == null || v.isEmpty ? '-' : v,
            maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13, fontWeight: w)),
      );

  @override
  Widget build(BuildContext context) {
    final total = _cols.fold<double>(0, (a, c) => a + c.width) + 24;
    return LayoutBuilder(builder: (context, box) {
      final w = math.max(box.maxWidth, total);
      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: SizedBox(
          width: w,
          child: Column(
            children: [
              Container(
                color: AppTheme.blueSoft,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                child: Row(children: [
                  for (var i = 0; i < _cols.length; i++)
                    _cell(i, Text(_cols[i].label,
                        style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: Color(0xFF0D47A1)))),
                ]),
              ),
              Expanded(
                child: ListView.builder(
                  itemCount: items.length,
                  itemExtent: 44,
                  itemBuilder: (_, r) {
                    final s = items[r];
                    return InkWell(
                      onTap: () => onTap(s),
                      child: Container(
                        color: r.isOdd ? const Color(0xFFF8FAFD) : Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Row(children: [
                          _txt(0, dmy(DateTime.parse(s.productionDate))),
                          _txt(1, '${s.shift}'),
                          _txt(2, s.feedCode, w: FontWeight.w600),
                          _txt(3, s.po),
                          _txt(4, s.mixerNumber),
                          _txt(5, s.pelletNumber),
                          _txt(6, s.packingNumber),
                          _txt(7, s.picName),
                          _txt(8, s.groupingType),
                          _txt(9, fix(s.pdiPct)),
                          _txt(10, fix(s.wb335Pct)),
                          _txt(11, fix(s.hardnessAvg, 2)),
                          _cell(12, StatusPill(s.status)),
                          _cell(
                            13,
                            s.needsReview
                                ? const Tooltip(
                                    message: 'Ada hasil di luar standar',
                                    child: Icon(Icons.warning_amber_rounded, color: Color(0xFFEF6C00), size: 20),
                                  )
                                : const SizedBox.shrink(),
                          ),
                        ]),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      );
    });
  }
}

class _Pager extends StatelessWidget {
  const _Pager({required this.data, required this.q, required this.onChange});
  final PagedSamples data;
  final ListQuery q;
  final void Function(ListQuery) onChange;

  @override
  Widget build(BuildContext context) {
    final pages = math.max(1, (data.total / data.pageSize).ceil());
    final start = data.total == 0 ? 0 : (data.page - 1) * data.pageSize + 1;
    final end = math.min(data.total, data.page * data.pageSize);
    return Container(
      decoration: const BoxDecoration(border: Border(top: BorderSide(color: AppTheme.line))),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text('${thousands(start)}–${thousands(end)} dari ${thousands(data.total)} data',
              style: const TextStyle(fontSize: 13)),
          Row(mainAxisSize: MainAxisSize.min, children: [
            const Text('Per halaman', style: TextStyle(fontSize: 13)),
            const SizedBox(width: 8),
            DropdownButton<int>(
              value: q.pageSize,
              underline: const SizedBox.shrink(),
              items: const [25, 50, 100].map((n) => DropdownMenuItem(value: n, child: Text('$n'))).toList(),
              onChanged: (v) => onChange(q.copyWith(pageSize: v, page: 1)),
            ),
            const SizedBox(width: 8),
            IconButton(
              tooltip: 'Sebelumnya',
              icon: const Icon(Icons.chevron_left),
              onPressed: data.page > 1 ? () => onChange(q.copyWith(page: data.page - 1)) : null,
            ),
            Text('Hal ${data.page} / $pages', style: const TextStyle(fontSize: 13)),
            IconButton(
              tooltip: 'Berikutnya',
              icon: const Icon(Icons.chevron_right),
              onPressed: data.page < pages ? () => onChange(q.copyWith(page: data.page + 1)) : null,
            ),
          ]),
        ],
      ),
    );
  }
}
