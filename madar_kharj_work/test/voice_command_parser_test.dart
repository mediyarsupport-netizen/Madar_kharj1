import 'package:flutter_test/flutter_test.dart';
import 'package:madar_kharj/domain/voice_command_parser.dart';

void main() {
  group('VoiceCommandParser', () {
    test('extracts title, spoken amount, payer and group size safely', () {
      final draft = VoiceCommandParser.parse(
        'دیشب رفتیم رستوران سه میلیون و ششصد هزار شد محمد پرداخت کرد بین چهار نفر تقسیم کن',
        ['محمد', 'علی', 'سارا', 'مینا', 'رضا'],
      );
      expect(draft.title, 'رستوران');
      expect(draft.amount, 3600000);
      expect(draft.payer, 'محمد');
      expect(draft.participantCount, 4);
      expect(draft.participants, isNull);
    });

    test('selects participants only when their names are spoken', () {
      final draft = VoiceCommandParser.parse(
        'رستوران سه میلیون شد بین چهار نفر محمد علی سارا مینا تقسیم کن',
        ['محمد', 'علی', 'سارا', 'مینا', 'رضا'],
      );
      expect(draft.participants, {'محمد', 'علی', 'سارا', 'مینا'});
    });

    test('recognizes the named payer even when they are not first in the member list', () {
      final draft = VoiceCommandParser.parse(
        'ناهار سه میلیون شد محمد پرداخت کرد',
        ['علی', 'محمد', 'سارا'],
      );
      expect(draft.payer, 'محمد');
    });

    test('normalizes Persian digits and reads numeric amount', () {
      final draft = VoiceCommandParser.parse(
        'ناهار ۳۶۰۰۰۰ تومان شد',
        ['محمد'],
      );
      expect(draft.amount, 360000);
    });


    test('combines numeric digits with spoken magnitude units', () {
      final million = VoiceCommandParser.parse('ناهار ۳ میلیون شد', ['محمد']);
      expect(million.amount, 3000000);
      final thousand = VoiceCommandParser.parse('تاکسی ۲ هزار شد', ['محمد']);
      expect(thousand.amount, 2000);
    });

    test('keeps title even when amount is missing', () {
      final draft = VoiceCommandParser.parse('رفتیم سینما', ['محمد']);
      expect(draft.amount, isNull);
      expect(draft.payer, isNull);
      expect(draft.title, 'سینما');
    });
  });
}
