class GymReport {
  final DateTime start, end;
  final int visits, uniqueVisitors, renewals, renewalsDue;
  final Map<String, double> receiptsByCurrency;
  final List<int> dailyVisits;
  const GymReport(
      this.start,
      this.end,
      this.visits,
      this.uniqueVisitors,
      this.renewals,
      this.renewalsDue,
      this.receiptsByCurrency,
      this.dailyVisits);
  String csv() {
    final rows = [
      ['Date', 'Visits'],
      for (var i = 0; i < dailyVisits.length; i++)
        [
          DateTime(start.year, start.month, start.day + i)
              .toIso8601String()
              .split('T')
              .first,
          '${dailyVisits[i]}'
        ],
      ['', '', ''],
      ['Currency', 'Physical membership receipts'],
      for (final v in receiptsByCurrency.entries)
        [v.key, v.value.toStringAsFixed(2)]
    ];
    return rows
        .map((row) =>
            row.map((value) => '"${value.replaceAll('"', '""')}"').join(','))
        .join('\n');
  }
}

abstract interface class GymReports {
  Future<GymReport> period(String gym, DateTime today, int days);
}
