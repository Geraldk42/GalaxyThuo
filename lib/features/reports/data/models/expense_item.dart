/// Model representing an operational business expense recorded for a specific date.
class ExpenseItem {
  final String id;
  final String date; // Format: YYYY-MM-DD
  final String title;
  final double amount;
  final String category; // 'inventory', 'utilities', 'wages', 'transport', 'other'
  final String createdAt;

  const ExpenseItem({
    required this.id,
    required this.date,
    required this.title,
    required this.amount,
    this.category = 'other',
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'date': date,
        'title': title,
        'amount': amount,
        'category': category,
        'created_at': createdAt,
      };

  factory ExpenseItem.fromJson(Map<String, dynamic> json) {
    return ExpenseItem(
      id: json['id'] as String? ?? '',
      date: json['date'] as String? ?? '',
      title: json['title'] as String? ?? 'Expense',
      amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
      category: json['category'] as String? ?? 'other',
      createdAt: json['created_at'] as String? ?? DateTime.now().toIso8601String(),
    );
  }

  ExpenseItem copyWith({
    String? id,
    String? date,
    String? title,
    double? amount,
    String? category,
    String? createdAt,
  }) {
    return ExpenseItem(
      id: id ?? this.id,
      date: date ?? this.date,
      title: title ?? this.title,
      amount: amount ?? this.amount,
      category: category ?? this.category,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
