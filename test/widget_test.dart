import 'package:flutter_test/flutter_test.dart';
import 'package:pinglo/app.dart';
import 'package:pinglo/models.dart';

void main() {
  testWidgets('Join screen shows Pinglo and username field', (tester) async {
    await tester.pumpWidget(const PingloApp());
    expect(find.text('Pinglo'), findsOneWidget);
    expect(find.text('Join chat'), findsOneWidget);
  });

  test('Message ticks and parsing', () {
    final m = ChatMessage.fromJson({
      'id': '1',
      'from': 'a',
      'to': 'b',
      'text': 'hi',
      'createdAt': '2026-12-26T12:00:00.000Z',
      'status': 'delivered',
    });
    expect(m.ticks, '✓✓');
    expect(m.copyWith(status: 'read').ticks, '✓✓ read');
  });
}
