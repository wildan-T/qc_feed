import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/api.dart';
import '../../core/format.dart';
import '../auth/auth_controller.dart';
import 'sample_models.dart';

const _keep = Object();

/// Filter + halaman yang sedang dilihat pada tabel data.
class ListQuery {
  const ListQuery({
    required this.from,
    required this.to,
    this.feedCode = '',
    this.po = '',
    this.status,
    this.shift,
    this.grouping,
    this.page = 1,
    this.pageSize = 50,
  });

  final DateTime from;
  final DateTime to;
  final String feedCode;
  final String po;
  final String? status;
  final int? shift;
  final String? grouping;
  final int page;
  final int pageSize;

  factory ListQuery.thisMonth() {
    final n = DateTime.now();
    return ListQuery(from: DateTime(n.year, n.month, 1), to: DateTime(n.year, n.month, n.day));
  }

  ListQuery copyWith({
    DateTime? from,
    DateTime? to,
    String? feedCode,
    String? po,
    Object? status = _keep,
    Object? shift = _keep,
    Object? grouping = _keep,
    int? page,
    int? pageSize,
  }) =>
      ListQuery(
        from: from ?? this.from,
        to: to ?? this.to,
        feedCode: feedCode ?? this.feedCode,
        po: po ?? this.po,
        status: identical(status, _keep) ? this.status : status as String?,
        shift: identical(shift, _keep) ? this.shift : shift as int?,
        grouping: identical(grouping, _keep) ? this.grouping : grouping as String?,
        page: page ?? this.page,
        pageSize: pageSize ?? this.pageSize,
      );

  Map<String, dynamic> toParams() => {
        'from': ymd(from),
        'to': ymd(to),
        if (feedCode.isNotEmpty) 'feedCode': feedCode,
        if (po.isNotEmpty) 'po': po,
        if (status != null) 'status': status,
        if (shift != null) 'shift': shift,
        if (grouping != null) 'groupingType': grouping,
        'page': page,
        'pageSize': pageSize,
      };
}

class QueryNotifier extends Notifier<ListQuery> {
  @override
  ListQuery build() => ListQuery.thisMonth();
  void set(ListQuery q) => state = q;
}

final queryProvider = NotifierProvider<QueryNotifier, ListQuery>(QueryNotifier.new);

final samplesProvider = FutureProvider.autoDispose<PagedSamples>((ref) async {
  final q = ref.watch(queryProvider);
  final res = await ref.read(apiProvider).dio.get('/feed-performances', queryParameters: q.toParams());
  return PagedSamples.fromJson(res.data as Map<String, dynamic>);
});
