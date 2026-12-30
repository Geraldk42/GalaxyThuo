import 'package:uuid/uuid.dart';

const _uuid = Uuid();

String generateId() => _uuid.v4();

String generateOrderNumber() {
  final now = DateTime.now();
  final date = '${now.year}${now.month.toString().padLeft(2,'0')}${now.day.toString().padLeft(2,'0')}';
  final suffix = _uuid.v4().replaceAll('-', '').substring(0, 8).toUpperCase();
  return 'ORD-$date-$suffix';
}
