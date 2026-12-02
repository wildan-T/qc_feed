import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/api.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../auth/auth_controller.dart';

/// Form input satu sampel. [id] null = sampel baru, selain itu = edit (PUT).
class SampleFormPage extends ConsumerStatefulWidget {
  const SampleFormPage({super.key, this.id});
  final int? id;
  @override
  ConsumerState<SampleFormPage> createState() => _SampleFormPageState();
}

class _SampleFormPageState extends ConsumerState<SampleFormPage> with SingleTickerProviderStateMixin {
  late final TabController _tab = TabController(length: 5, vsync: this);
  final _forms = List.generate(5, (_) => GlobalKey<FormState>());

  // Produksi
  DateTime _date = DateTime.now();
  int _shift = 1;
  String _grouping = 'REGULER';
  String _status = 'RELEASE';
  final _feed = TextEditingController();
  final _po = TextEditingController();
  final _mixer = TextEditingController();
  final _pellet = TextEditingController();
  final _packing = TextEditingController();
  final _notes = TextEditingController();

  // Tes
  bool _pdiOn = true, _wbOn = true, _hdOn = true, _lnOn = true;
  final _pdi0 = TextEditingController(text: '500');
  final _pdi1 = TextEditingController();
  final _wbT = TextEditingController(text: '50');
  final _wb335 = TextEditingController();
  final _wb200 = TextEditingController();
  final _wb100 = TextEditingController();
  final _wbFines = TextEditingController();
  final _hd = List.generate(10, (_) => TextEditingController());
  final _lnT = TextEditingController(text: '10');
  final _lnG = List.generate(4, (_) => TextEditingController());
  final _lnN = List.generate(4, (_) => TextEditingController());

  bool _loading = false;
  bool _saving = false;
  String? _loadError;

  List<TextEditingController> get _all => [
        _feed, _po, _mixer, _pellet, _packing, _notes,
        _pdi0, _pdi1, _wbT, _wb335, _wb200, _wb100, _wbFines,
        ..._hd, _lnT, ..._lnG, ..._lnN,
      ];

  @override
  void initState() {
    super.initState();
    _tab.addListener(() => setState(() {}));
    for (final c in _all) {
      c.addListener(_refresh);
    }
    if (widget.id != null) _load();
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _tab.dispose();
    for (final c in _all) {
      c.dispose();
    }
    super.dispose();
  }

  // ---------- muat data untuk edit ----------
  Future<void> _load() async {
    setState(() {
      _loading = true;
      _loadError = null;
    });
    try {
      final res = await ref.read(apiProvider).dio.get('/feed-performances/${widget.id}');
      _populate(res.data as Map<String, dynamic>);
    } catch (e) {
      _loadError = errorMessage(e);
    }
    if (mounted) setState(() => _loading = false);
  }

  void _populate(Map<String, dynamic> j) {
    _date = DateTime.parse(j['productionDate'] as String);
    _shift = (j['shift'] as num).toInt();
    _grouping = j['groupingType'] as String;
    _status = j['status'] as String;
    _feed.text = j['feedCode'] as String? ?? '';
    _po.text = j['po'] as String? ?? '';
    _mixer.text = j['mixerNumber'] as String? ?? '';
    _pellet.text = j['pelletNumber'] as String? ?? '';
    _packing.text = j['packingNumber'] as String? ?? '';
    _notes.text = j['notes'] as String? ?? '';

    final pdi = j['pdi'] as Map<String, dynamic>?;
    _pdiOn = pdi != null;
    if (pdi != null) {
      _pdi0.text = numText(pdi['initialWeightG']);
      _pdi1.text = numText(pdi['retainedWeightG']);
    }
    final wb = j['wholeBag'] as Map<String, dynamic>?;
    _wbOn = wb != null;
    if (wb != null) {
      _wbT.text = numText(wb['sampleWeightKg']);
      _wb335.text = numText(wb['kg335']);
      _wb200.text = numText(wb['kg200']);
      _wb100.text = numText(wb['kg100']);
      _wbFines.text = numText(wb['kgFines']);
    }
    final hd = j['hardness'] as Map<String, dynamic>?;
    _hdOn = hd != null;
    final readings = (hd?['readings'] as List?) ?? const [];
    for (var i = 0; i < 10; i++) {
      _hd[i].text = i < readings.length ? numText(readings[i]) : '';
    }
    final ln = j['length'] as Map<String, dynamic>?;
    _lnOn = ln != null;
    if (ln != null) {
      _lnT.text = numText(ln['sampleWeightG']);
      const g = ['gLt1', 'g1to4', 'g4to6', 'g6to8'];
      const n = ['nLt1', 'n1to4', 'n4to6', 'n6to8'];
      for (var i = 0; i < 4; i++) {
        _lnG[i].text = numText(ln[g[i]]);
        _lnN[i].text = numText(ln[n[i]]);
      }
    }
  }

  // ---------- kirim ----------
  double _v(TextEditingController c) => parseNum(c.text) ?? 0;
  int _i(TextEditingController c) => int.tryParse(c.text.trim()) ?? 0;
  String? _t(TextEditingController c) => c.text.trim().isEmpty ? null : c.text.trim();

  Map<String, dynamic> _payload() => {
        'productionDate': ymd(_date),
        'shift': _shift,
        'mixerNumber': _t(_mixer),
        'pelletNumber': _t(_pellet),
        'packingNumber': _t(_packing),
        'feedCode': _feed.text.trim().toUpperCase(),
        'po': _t(_po),
        'groupingType': _grouping,
        'status': _status,
        'notes': _t(_notes),
        'pdi': _pdiOn ? {'initialWeightG': _v(_pdi0), 'retainedWeightG': _v(_pdi1)} : null,
        'wholeBag': _wbOn
            ? {
                'sampleWeightKg': _v(_wbT),
                'kg335': _v(_wb335),
                'kg200': _v(_wb200),
                'kg100': _v(_wb100),
                'kgFines': _v(_wbFines),
              }
            : null,
        'hardness': _hdOn
            ? {'readings': [for (final c in _hd) if (parseNum(c.text) != null) parseNum(c.text)]}
            : null,
        'length': _lnOn
            ? {
                'sampleWeightG': _v(_lnT),
                'gLt1': _v(_lnG[0]), 'g1to4': _v(_lnG[1]), 'g4to6': _v(_lnG[2]), 'g6to8': _v(_lnG[3]),
                'nLt1': _i(_lnN[0]), 'n1to4': _i(_lnN[1]), 'n4to6': _i(_lnN[2]), 'n6to8': _i(_lnN[3]),
              }
            : null,
      };

  void _toast(String m) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  Future<void> _save() async {
    for (var i = 0; i < 5; i++) {
      if (!(_forms[i].currentState?.validate() ?? true)) {
        _tab.animateTo(i);
        _toast('Ada isian yang belum benar di tab ini.');
        return;
      }
    }
    if (_hdOn && _hd.every((c) => parseNum(c.text) == null)) {
      _tab.animateTo(3);
      _toast('Isi minimal 1 pembacaan hardness, atau matikan tes hardness.');
      return;
    }
    setState(() => _saving = true);
    try {
      final dio = ref.read(apiProvider).dio;
      final res = widget.id == null
          ? await dio.post('/feed-performances', data: _payload())
          : await dio.put('/feed-performances/${widget.id}', data: _payload());
      if (!mounted) return;
      await _showResult(res.data as Map<String, dynamic>);
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) _toast(errorMessage(e));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _delete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus sampel ini?'),
        content: const Text('Seluruh hasil tes pada sampel ini ikut terhapus dan tidak bisa dikembalikan.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Hapus')),
        ],
      ),
    );
    if (ok != true) return;
    setState(() => _saving = true);
    try {
      await ref.read(apiProvider).dio.delete('/feed-performances/${widget.id}');
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        _toast(errorMessage(e));
      }
    }
  }

  Future<void> _showResult(Map<String, dynamic> j) async {
    final ev = j['evaluation'] as Map<String, dynamic>;
    final checks = (ev['checks'] as List).cast<Map<String, dynamic>>();
    final review = ev['needsReview'] == true;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: Text(review ? 'Tersimpan – perlu ditinjau' : 'Tersimpan'),
        content: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (checks.isEmpty) const Text('Tidak ada tes yang dinilai.'),
              for (final c in checks)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    _resultIcon(c['result'] as String),
                    const SizedBox(width: 8),
                    Expanded(child: Text('${c['test']}: ${c['detail']}')),
                  ]),
                ),
            ],
          ),
        ),
        actions: [FilledButton(onPressed: () => Navigator.pop(ctx), child: const Text('Selesai'))],
      ),
    );
  }

  Widget _resultIcon(String r) => switch (r) {
        'PASS' => const Icon(Icons.check_circle, color: Color(0xFF2E7D32), size: 20),
        'FAIL' => const Icon(Icons.cancel, color: Color(0xFFC62828), size: 20),
        'HOLD' => const Icon(Icons.pause_circle, color: Color(0xFFEF6C00), size: 20),
        _ => const Icon(Icons.remove_circle_outline, color: Colors.grey, size: 20),
      };

  // ---------- validator & field ----------
  String? _req(String? v) => (v == null || v.trim().isEmpty) ? 'Wajib diisi' : null;

  String? _numV(String? v, {bool optional = false, bool positive = false}) {
    if (v == null || v.trim().isEmpty) return optional ? null : 'Wajib diisi';
    final n = parseNum(v);
    if (n == null) return 'Angka tidak valid';
    if (n < 0) return 'Tidak boleh negatif';
    if (positive && n <= 0) return 'Harus lebih dari 0';
    return null;
  }

  Widget _num(String label, TextEditingController c,
      {String? suffix, bool optional = false, bool positive = false, double width = 200, String? Function(String?)? validator}) {
    return SizedBox(
      width: width,
      child: TextFormField(
        controller: c,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
        decoration: InputDecoration(labelText: label, suffixText: suffix),
        validator: validator ?? (v) => _numV(v, optional: optional, positive: positive),
      ),
    );
  }

  Widget _int(String label, TextEditingController c, {double width = 150}) => SizedBox(
        width: width,
        child: TextFormField(
          controller: c,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: InputDecoration(labelText: label, suffixText: 'butir'),
          validator: (v) => (v == null || v.trim().isEmpty) ? 'Wajib diisi' : null,
        ),
      );

  Widget _text(String label, TextEditingController c, {bool required = false, bool caps = false}) => SizedBox(
        width: 200,
        child: TextFormField(
          controller: c,
          maxLength: 30,
          textCapitalization: caps ? TextCapitalization.characters : TextCapitalization.none,
          decoration: InputDecoration(labelText: label, counterText: ''),
          validator: required ? _req : null,
        ),
      );

  Widget _preview(String text) => Container(
        width: double.infinity,
        margin: const EdgeInsets.only(top: 14),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: AppTheme.blueSoft, borderRadius: BorderRadius.circular(8)),
        child: Text(text, style: const TextStyle(color: Color(0xFF0D47A1), fontWeight: FontWeight.w500)),
      );

  Widget _toggle(String title, String sub, bool value, ValueChanged<bool> onChanged) => Panel(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: SwitchListTile(title: Text(title), subtitle: Text(sub), value: value, onChanged: onChanged),
      );

  Widget _section(int i, List<Widget> children) => Form(
        key: _forms[i],
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children),
            ),
          ),
        ),
      );

  Future<void> _pickDate() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 1)),
    );
    if (d != null) setState(() => _date = d);
  }

  // ---------- tab ----------
  Widget _tabProduksi() => _section(0, [
        Panel(
          padding: const EdgeInsets.all(16),
          child: Wrap(spacing: 12, runSpacing: 14, children: [
            SizedBox(
              width: 200,
              child: InkWell(
                onTap: _pickDate,
                child: InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'Tanggal produksi',
                    suffixIcon: Icon(Icons.calendar_today, size: 18),
                  ),
                  child: Text(dmy(_date)),
                ),
              ),
            ),
            Dd<int>(
              label: 'Shift',
              width: 200,
              value: _shift,
              items: [1, 2, 3].map((s) => DropdownMenuItem(value: s, child: Text('Shift $s'))).toList(),
              onChanged: (v) => setState(() => _shift = v ?? 1),
            ),
            _text('Feed code', _feed, required: true, caps: true),
            _text('PO', _po),
            _text('Mixer number', _mixer),
            _text('Pellet number', _pellet),
            _text('Packing number', _packing),
            Dd<String>(
              label: 'Grouping',
              width: 200,
              value: _grouping,
              items: const [
                DropdownMenuItem(value: 'REGULER', child: Text('Reguler')),
                DropdownMenuItem(value: 'EXTERNAL', child: Text('External')),
              ],
              onChanged: (v) => setState(() => _grouping = v ?? 'REGULER'),
            ),
            Dd<String>(
              label: 'Status',
              width: 200,
              value: _status,
              items: const [
                DropdownMenuItem(value: 'RELEASE', child: Text('Release')),
                DropdownMenuItem(value: 'BLOKIR', child: Text('Blokir')),
                DropdownMenuItem(value: 'OUTSPEC', child: Text('Outspec')),
              ],
              onChanged: (v) => setState(() => _status = v ?? 'RELEASE'),
            ),
          ]),
        ),
        const SizedBox(height: 12),
        Panel(
          padding: const EdgeInsets.all(16),
          child: TextFormField(
            controller: _notes,
            maxLines: 3,
            maxLength: 500,
            decoration: const InputDecoration(labelText: 'Catatan (opsional)'),
          ),
        ),
      ]);

  Widget _tabPdi() {
    final i = parseNum(_pdi0.text), r = parseNum(_pdi1.text);
    final pct = (i != null && i > 0 && r != null) ? r / i * 100 : null;
    return _section(1, [
      _toggle('Tes PDI', 'Thumbler 10 menit, 60 RPM. Untuk pelet dan crumble.', _pdiOn, (v) => setState(() => _pdiOn = v)),
      if (_pdiOn) ...[
        const SizedBox(height: 12),
        Panel(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Wrap(spacing: 12, runSpacing: 14, children: [
              _num('Berat awal', _pdi0, suffix: 'g', positive: true),
              _num('Berat tertahan setelah ayak', _pdi1, suffix: 'g', width: 240, validator: (v) {
                final e = _numV(v);
                if (e != null) return e;
                final a = parseNum(_pdi0.text);
                if (a != null && parseNum(v!)! > a) return 'Melebihi berat awal';
                return null;
              }),
            ]),
            _preview(pct == null ? 'PDI: -' : 'PDI: ${pct.toStringAsFixed(2)} %'),
          ]),
        ),
      ],
    ]);
  }

  Widget _tabWb() {
    final t = parseNum(_wbT.text);
    final parts = [_wb335, _wb200, _wb100, _wbFines].map((c) => parseNum(c.text)).toList();
    String pc(double? v) => (t != null && t > 0 && v != null) ? '${(v / t * 100).toStringAsFixed(1)} %' : '-';
    final sum = parts.fold<double>(0, (a, b) => a + (b ?? 0));
    final off = t != null && t > 0 && parts.every((p) => p != null) && (sum - t).abs() / t > 0.02;
    return _section(2, [
      _toggle('Tes Whole Bag', 'Satu bag diayak: 3.35 mm, 2 mm, 1 mm, dan <1 mm.', _wbOn, (v) => setState(() => _wbOn = v)),
      if (_wbOn) ...[
        const SizedBox(height: 12),
        Panel(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Wrap(spacing: 12, runSpacing: 14, children: [
              _num('Berat sampel', _wbT, suffix: 'kg', positive: true),
              _num('Tertahan 3.35 mm', _wb335, suffix: 'kg'),
              _num('Tertahan 2 mm', _wb200, suffix: 'kg'),
              _num('Tertahan 1 mm', _wb100, suffix: 'kg'),
              _num('Lolos <1 mm', _wbFines, suffix: 'kg'),
            ]),
            _preview('3.35 mm ${pc(parts[0])}  ·  2 mm ${pc(parts[1])}  ·  1 mm ${pc(parts[2])}  ·  <1 mm ${pc(parts[3])}'),
            if (off)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text('Total fraksi ${sum.toStringAsFixed(2)} kg berbeda dari berat sampel. Cek timbangan.',
                    style: const TextStyle(color: Color(0xFFEF6C00))),
              ),
          ]),
        ),
      ],
    ]);
  }

  Widget _tabHardness() {
    final vals = [for (final c in _hd) if (parseNum(c.text) != null) parseNum(c.text)!];
    final avg = vals.isEmpty ? null : vals.reduce((a, b) => a + b) / vals.length;
    return _section(3, [
      _toggle('Tes Hardness', 'Alat Orchid, 10 pelet (10 ulangan).', _hdOn, (v) => setState(() => _hdOn = v)),
      if (_hdOn) ...[
        const SizedBox(height: 12),
        Panel(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Wrap(spacing: 12, runSpacing: 14, children: [
              for (var i = 0; i < 10; i++) _num('Pelet #${i + 1}', _hd[i], width: 110, optional: true),
            ]),
            _preview(vals.isEmpty
                ? 'Belum ada data'
                : '${vals.length}/10 pelet  ·  rata-rata ${avg!.toStringAsFixed(2)}  ·  '
                    'min ${vals.reduce((a, b) => a < b ? a : b)}  ·  maks ${vals.reduce((a, b) => a > b ? a : b)}'),
          ]),
        ),
      ],
    ]);
  }

  Widget _tabLength() {
    const labels = ['< 1 mm', '1–4 mm', '4–6 mm', '6–8 mm'];
    final t = parseNum(_lnT.text);
    final g = _lnG.map((c) => parseNum(c.text)).toList();
    final n = _lnN.map((c) => int.tryParse(c.text.trim())).toList();
    final gSum = g.fold<double>(0, (a, b) => a + (b ?? 0));
    final nSum = n.fold<int>(0, (a, b) => a + (b ?? 0));
    String pn(int? v) => (nSum > 0 && v != null) ? '${(v / nSum * 100).toStringAsFixed(1)} %' : '-';
    final off = t != null && t > 0 && g.every((x) => x != null) && (gSum - t).abs() / t > 0.02;
    return _section(4, [
      _toggle('Panjang pelet', 'Sampel dari ayakan 3.35 mm: catat berat dan jumlah butir tiap kelas.', _lnOn, (v) => setState(() => _lnOn = v)),
      if (_lnOn) ...[
        const SizedBox(height: 12),
        Panel(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _num('Berat sampel', _lnT, suffix: 'g', positive: true),
            const SizedBox(height: 14),
            for (var i = 0; i < 4; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Wrap(spacing: 12, runSpacing: 14, crossAxisAlignment: WrapCrossAlignment.center, children: [
                  SizedBox(width: 70, child: Text(labels[i], style: const TextStyle(fontWeight: FontWeight.w600))),
                  _num('Berat', _lnG[i], suffix: 'g', width: 150),
                  _int('Jumlah', _lnN[i]),
                ]),
              ),
            _preview('Total $nSum butir, ${gSum.toStringAsFixed(2)} g\n'
                'Sebaran butir: <1 mm ${pn(n[0])}  ·  1–4 mm ${pn(n[1])}  ·  4–6 mm ${pn(n[2])}  ·  6–8 mm ${pn(n[3])}'),
            if (off)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text('Total berat ${gSum.toStringAsFixed(2)} g berbeda dari berat sampel. Cek timbangan.',
                    style: const TextStyle(color: Color(0xFFEF6C00))),
              ),
          ]),
        ),
      ],
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.id != null;
    return Scaffold(
      appBar: AppBar(
        title: Text(editing ? 'Edit sampel #${widget.id}' : 'Input tes baru'),
        actions: [
          if (editing)
            IconButton(tooltip: 'Hapus', icon: const Icon(Icons.delete_outline), onPressed: _saving ? null : _delete),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: Colors.white, foregroundColor: AppTheme.blue),
              onPressed: (_saving || _loading || _loadError != null) ? null : _save,
              icon: _saving
                  ? const SizedBox(height: 16, width: 16, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.save_outlined, size: 18),
              label: const Text('Simpan'),
            ),
          ),
        ],
        bottom: TabBar(
          controller: _tab,
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          indicatorColor: Colors.white,
          tabs: const [
            Tab(text: 'Produksi'),
            Tab(text: 'PDI'),
            Tab(text: 'Whole Bag'),
            Tab(text: 'Hardness'),
            Tab(text: 'Panjang'),
          ],
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _loadError != null
              ? Center(
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Text(_loadError!),
                    const SizedBox(height: 12),
                    FilledButton(onPressed: _load, child: const Text('Coba lagi')),
                  ]),
                )
              : IndexedStack(
                  index: _tab.index,
                  children: [_tabProduksi(), _tabPdi(), _tabWb(), _tabHardness(), _tabLength()],
                ),
    );
  }
}
