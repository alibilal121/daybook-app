class RadioEpisode {
  final String id;
  final String title;
  final String description;
  final String? coverImageUrl;
  final int durationSeconds;
  final int difficulty;
  final int xpReward;
  final bool completed;
  final int lastLineIndex;

  RadioEpisode({
    required this.id,
    required this.title,
    required this.description,
    this.coverImageUrl,
    required this.durationSeconds,
    required this.difficulty,
    required this.xpReward,
    required this.completed,
    required this.lastLineIndex,
  });

  factory RadioEpisode.fromJson(Map<String, dynamic> j) => RadioEpisode(
        id: j['id'].toString(),
        title: j['title']?.toString() ?? '',
        description: j['description']?.toString() ?? '',
        coverImageUrl: j['coverImageUrl']?.toString(),
        durationSeconds: (j['durationSeconds'] as num?)?.toInt() ?? 0,
        difficulty: (j['difficulty'] as num?)?.toInt() ?? 1,
        xpReward: (j['xpReward'] as num?)?.toInt() ?? 25,
        completed: j['completed'] == true,
        lastLineIndex: (j['lastLineIndex'] as num?)?.toInt() ?? 0,
      );

  String get durationLabel {
    final m = durationSeconds ~/ 60;
    final s = durationSeconds % 60;
    return '${m}:${s.toString().padLeft(2, "0")}';
  }
}

class RadioLine {
  final String id;
  final String? speaker;
  final String? speakerAvatar;
  final String text;
  final String? translation;
  final String? audioUrl;
  final int orderNumber;

  RadioLine({
    required this.id,
    this.speaker,
    this.speakerAvatar,
    required this.text,
    this.translation,
    this.audioUrl,
    required this.orderNumber,
  });

  factory RadioLine.fromJson(Map<String, dynamic> j) => RadioLine(
        id: j['id'].toString(),
        speaker: j['speaker']?.toString(),
        speakerAvatar: j['speakerAvatar']?.toString(),
        text: j['text']?.toString() ?? '',
        translation: j['translation']?.toString(),
        audioUrl: j['audioUrl']?.toString(),
        orderNumber: (j['orderNumber'] as num?)?.toInt() ?? 0,
      );
}

class RadioDetail {
  final String id;
  final String title;
  final String description;
  final String? coverImageUrl;
  final int durationSeconds;
  final int xpReward;
  final bool completed;
  final int lastLineIndex;
  final List<RadioLine> lines;

  RadioDetail({
    required this.id,
    required this.title,
    required this.description,
    this.coverImageUrl,
    required this.durationSeconds,
    required this.xpReward,
    required this.completed,
    required this.lastLineIndex,
    required this.lines,
  });

  factory RadioDetail.fromJson(Map<String, dynamic> j) => RadioDetail(
        id: j['id'].toString(),
        title: j['title']?.toString() ?? '',
        description: j['description']?.toString() ?? '',
        coverImageUrl: j['coverImageUrl']?.toString(),
        durationSeconds: (j['durationSeconds'] as num?)?.toInt() ?? 0,
        xpReward: (j['xpReward'] as num?)?.toInt() ?? 25,
        completed: j['completed'] == true,
        lastLineIndex: (j['lastLineIndex'] as num?)?.toInt() ?? 0,
        lines: (j['lines'] as List? ?? [])
            .map((l) => RadioLine.fromJson(l))
            .toList(),
      );
}
