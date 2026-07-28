enum Classification {
  event,
  task,
  reminder,
  memory,
  idea,
  list,
  preference;

  static Classification fromValue(String? value) {
    return Classification.values.firstWhere(
      (classification) => classification.name == value?.toLowerCase(),
      orElse: () => Classification.memory,
    );
  }

  String get label => switch (this) {
        Classification.event => 'Dogodek',
        Classification.task => 'Naloga',
        Classification.reminder => 'Opomnik',
        Classification.memory => 'Spomin',
        Classification.idea => 'Ideja',
        Classification.list => 'Seznam',
        Classification.preference => 'Preferenca',
      };
}
