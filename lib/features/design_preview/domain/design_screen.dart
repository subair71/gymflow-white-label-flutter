class DesignBlock {
  final String kind, label, value;
  const DesignBlock(this.kind, this.label, this.value);
  factory DesignBlock.fromJson(Map<String, dynamic> j) => DesignBlock(
      j['kind'] as String, j['label'] as String, j['value'] as String);
}

class DesignScreen {
  final String id, title, chapter, role, status;
  final List<DesignBlock> blocks;
  final List<String> related;
  const DesignScreen(this.id, this.title, this.chapter, this.role, this.status,
      this.blocks, this.related);
  factory DesignScreen.fromJson(Map<String, dynamic> j) => DesignScreen(
      j['id'],
      j['title'],
      j['chapter'],
      j['role'],
      j['status'],
      (j['blocks'] as List).map((e) => DesignBlock.fromJson(e)).toList(),
      List<String>.from(j['related']));
}

abstract interface class DesignCatalogue {
  Future<List<DesignScreen>> load();
}
