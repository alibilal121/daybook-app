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
      id: json['id']?.toString() ?? '',
      label: json['label']?.toString() ?? '',
      time: json['time']?.toString(),
      checked: json['checked'] == true,
      isExample: json['isExample'] == true,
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
