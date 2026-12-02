class SampleSummary {
  SampleSummary({
    required this.id,
    required this.productionDate,
    required this.shift,
    required this.feedCode,
    required this.groupingType,
    required this.status,
    required this.needsReview,
    this.picName,
    this.po,
    this.mixerNumber,
    this.pelletNumber,
    this.packingNumber,
    this.pdiPct,
    this.wb335Pct,
    this.hardnessAvg,
  });

  final int id;
  final String productionDate; // yyyy-MM-dd
  final int shift;
  final String? picName;
  final String feedCode;
  final String? po;
  final String? mixerNumber;
  final String? pelletNumber;
  final String? packingNumber;
  final String groupingType;
  final String status;
  final double? pdiPct;
  final double? wb335Pct;
  final double? hardnessAvg;
  final bool needsReview;

  static double? _d(Object? v) => (v as num?)?.toDouble();

  factory SampleSummary.fromJson(Map<String, dynamic> j) => SampleSummary(
        id: (j['id'] as num).toInt(),
        productionDate: j['productionDate'] as String,
        shift: (j['shift'] as num).toInt(),
        picName: j['picName'] as String?,
        feedCode: j['feedCode'] as String,
        po: j['po'] as String?,
        mixerNumber: j['mixerNumber'] as String?,
        pelletNumber: j['pelletNumber'] as String?,
        packingNumber: j['packingNumber'] as String?,
        groupingType: j['groupingType'] as String,
        status: j['status'] as String,
        pdiPct: _d(j['pdiPct']),
        wb335Pct: _d(j['wb335Pct']),
        hardnessAvg: _d(j['hardnessAvg']),
        needsReview: j['needsReview'] as bool? ?? false,
      );
}

class PagedSamples {
  PagedSamples({required this.page, required this.pageSize, required this.total, required this.items});
  final int page;
  final int pageSize;
  final int total;
  final List<SampleSummary> items;

  factory PagedSamples.fromJson(Map<String, dynamic> j) => PagedSamples(
        page: (j['page'] as num).toInt(),
        pageSize: (j['pageSize'] as num).toInt(),
        total: (j['total'] as num).toInt(),
        items: (j['items'] as List).map((e) => SampleSummary.fromJson(e as Map<String, dynamic>)).toList(),
      );
}
