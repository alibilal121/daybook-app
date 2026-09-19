class HealthItem {
  HealthItem({
    required this.id,
    required this.label,
    this.time,
    this.checked = false,
    this.isExample = false,
  });

  factory HealthItem.fromJson(Map<String, dynamic> json) {
    return HealthItem(
      id: json['id'],
      label: json['label'],
      time: json['time'],
      checked: json['checked'] ?? false,
      isExample: json['isExample'] ?? false,
    );
  }
  final String id;
  final String label;
  final String? time;
  bool checked;
  final bool isExample;

  Map<String, dynamic> toJson() => {
        'id': id,
        'label': label,
        'time': time,
        'checked': checked,
        'isExample': isExample,
      };
}
