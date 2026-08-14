import 'package:csv/csv.dart';
import 'package:flutter/foundation.dart';
import 'package:universal_html/html.dart' as html;

import '../models/sales_summary.dart';

class CsvExport {
  CsvExport._();

  static void downloadTopProducts(SalesSummary summary, {String fileName = 'sales_report.csv'}) {
    final rows = <List<dynamic>>[
      ['Product', 'Quantity Sold', 'Revenue'],
      for (final product in summary.topProducts)
        [product.productName, product.quantitySold, product.revenue.toStringAsFixed(2)],
    ];
    _download(const ListToCsvConverter().convert(rows), fileName);
  }

  static void _download(String csv, String fileName) {
    if (!kIsWeb) return;
    final blob = html.Blob([csv], 'text/csv');
    final url = html.Url.createObjectUrlFromBlob(blob);
    html.AnchorElement(href: url)
      ..setAttribute('download', fileName)
      ..click();
    html.Url.revokeObjectUrl(url);
  }
}
