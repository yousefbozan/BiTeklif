import 'package:flutter/foundation.dart';

class DemoActivity {
  const DemoActivity({required this.id, required this.kind, required this.title,
    required this.subtitle, required this.detail, this.completed = false});
  final String id, kind, title, subtitle, detail;
  final bool completed;
}

/// UI-only, session-scoped. Never written to Firebase or a payment provider.
class DemoActivityStore {
  static final entries = ValueNotifier<List<DemoActivity>>(<DemoActivity>[]);
  static void add(DemoActivity activity) {
    entries.value = [activity, ...entries.value.where((e) => e.id != activity.id)];
  }
}
