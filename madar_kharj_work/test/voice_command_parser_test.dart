import 'package:flutter_test/flutter_test.dart';
import 'package:madar_kharj/domain/voice_command_parser.dart';

void main() {
  group('VoiceCommandParser', () {
    test('extracts title, spoken amount, payer and participant count', () {
      final draft = VoiceCommandParser.parse(
        'دیشب رفتیم رستوران سه میلیون و ششصد هزار شد محمد پرداخت کرد بین چهار نفر تقسیم کن',
        ['محمد', 'علی', 'سارا', 'مینا', 'رضا'],
      );
      expect(draft.title, 'رستوران');
      expect(draft.amount, 3600000);
      expect(draft.payer, 'محمد');
      expect(draft.participants, {'محمد', 'علی', 'سارا', 'مینا'});
    });

    test('normalizes Persian digits and reads numeric amount', () {
      final draft = VoiceCommandParser.parse(
        'ناهار ۳۶۰۰۰۰ تومان شد',
        ['محمد'],
      );
      expect(draft.amount, 360000);
    });

    test('does not invent payer or amount when absent', () {
      final draft = VoiceCommandParser.parse('رفتیم سینما', ['محمد']);
      expect(draft.amount, isNull);
      expect(draft.payer, isNull);
      expect(draft.title, 'سینما');
    });
  });
}
