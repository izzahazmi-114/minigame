/// One line in a merged log: when, which system, what happened.
class LogEntry {
  const LogEntry(this.time, this.source, this.text, {required this.suspicious});

  /// 'HH:MM:SS'.
  final String time;

  /// 'Lift', 'Door', 'Smart-home' or 'Camera'.
  final String source;
  final String text;
  final bool suspicious;
}

class LogReaderConfig {
  const LogReaderConfig({required this.entries});
  final List<LogEntry> entries;
}

enum FlagResult { flagged, checksOut, already }

/// Read the logs and flag every entry that doesn't fit.
class LogReader {
  LogReader(this.config);

  final LogReaderConfig config;
  final Set<int> flaggedRows = {};

  FlagResult flag(int i) {
    if (flaggedRows.contains(i)) return FlagResult.already;
    if (!config.entries[i].suspicious) return FlagResult.checksOut;
    flaggedRows.add(i);
    return FlagResult.flagged;
  }

  int get flagged => flaggedRows.length;
  int get needed => config.entries.where((e) => e.suspicious).length;
  bool get solved => flagged == needed;
}
