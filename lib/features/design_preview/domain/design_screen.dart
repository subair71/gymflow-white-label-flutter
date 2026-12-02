class DesignBlock {
  final String kind, label, value;
  final String? target;
  const DesignBlock(this.kind, this.label, this.value, [this.target]);
  factory DesignBlock.fromJson(Map<String, dynamic> j) => DesignBlock(
      j['kind'] as String,
      j['label'] as String,
      j['value'] as String,
      j['target'] as String?);
}

class DesignCompanion {
  final String title;
  final int image;
  final List<(String, String)> rows;
  DesignCompanion.fromJson(Map<String, dynamic> json)
      : title = json['title'],
        image = json['image'],
        rows = [
          for (final row in json['rows']) (row[0] as String, row[1] as String)
        ];
}

class DesignScreen {
  final DesignCompanion companion;
  final Map<String, String> navigation;
  final String selected;
  final String id, title, chapter, role, status;
  final List<DesignBlock> blocks;
  final List<String> related;
  const DesignScreen(
      this.id,
      this.title,
      this.chapter,
      this.role,
      this.status,
      this.blocks,
      this.related,
      this.companion,
      this.navigation,
      this.selected);
  factory DesignScreen.fromJson(Map<String, dynamic> j) => DesignScreen(
      j['id'],
      j['title'],
      j['chapter'],
      j['role'],
      j['status'],
      (j['blocks'] as List).map((e) => DesignBlock.fromJson(e)).toList(),
      List<String>.from(j['related']),
      DesignCompanion.fromJson(j['companion']),
      Map<String, String>.from(j['navigation']),
      j['selected']);
}

abstract interface class DesignCatalogue {
  Future<List<DesignScreen>> load();
}
