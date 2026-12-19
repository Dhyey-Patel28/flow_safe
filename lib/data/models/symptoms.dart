/// The symptoms a person can log. Ids are stored (and backed up), so never
/// rename one; add new ids instead.
class SymptomKind {
  const SymptomKind(this.id, this.label);

  final String id;
  final String label;

  static const all = <SymptomKind>[
    SymptomKind('cramps', 'Cramps'),
    SymptomKind('headache', 'Headache'),
    SymptomKind('back_pain', 'Back pain'),
    SymptomKind('bloating', 'Bloating'),
    SymptomKind('fatigue', 'Tiredness'),
    SymptomKind('breast_tenderness', 'Tender breasts'),
    SymptomKind('nausea', 'Nausea'),
    SymptomKind('acne', 'Skin breakouts'),
    SymptomKind('low_mood', 'Low mood'),
  ];

  static SymptomKind? byId(String id) {
    for (final k in all) {
      if (k.id == id) return k;
    }
    return null;
  }

  /// 1 = mild, 2 = moderate, 3 = strong.
  static String severityLabel(int severity) => switch (severity) {
    1 => 'Mild',
    2 => 'Moderate',
    _ => 'Strong',
  };
}
