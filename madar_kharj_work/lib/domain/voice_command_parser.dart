class VoiceExpenseDraft {
  final String title;
  final int? amount;
  final String? payer;
  final Set<String>? participants;
  final int? participantCount;

  const VoiceExpenseDraft({
    required this.title,
    required this.amount,
    required this.payer,
    required this.participants,
    required this.participantCount,
  });
}

class VoiceCommandParser {
  static const Map<String, int> _numbers = {
    'صفر': 0, 'یک': 1, 'یه': 1, 'یکی': 1, 'دو': 2, 'سه': 3,
    'چهار': 4, 'پنج': 5, 'شش': 6, 'شیش': 6, 'هفت': 7, 'هشت': 8,
    'نه': 9, 'ده': 10, 'یازده': 11, 'دوازده': 12, 'سیزده': 13,
    'چهارده': 14, 'پانزده': 15, 'شانزده': 16, 'هفده': 17,
    'هجده': 18, 'نوزده': 19, 'بیست': 20, 'سی': 30, 'چهل': 40,
    'پنجاه': 50, 'شصت': 60, 'هفتاد': 70, 'هشتاد': 80, 'نود': 90,
    'صد': 100, 'یکصد': 100, 'دویست': 200, 'سیصد': 300,
    'چهارصد': 400, 'پانصد': 500, 'ششصد': 600, 'هفتصد': 700,
    'هشتصد': 800, 'نهصد': 900,
  };

  static String normalize(String input) {
    const fa = '۰۱۲۳۴۵۶۷۸۹', ar = '٠١٢٣٤٥٦٧٨٩';
    var value = input.replaceAll('ي', 'ی').replaceAll('ك', 'ک')
        .replaceAll('٫', '.').replaceAll('٬', ',').replaceAll('،', ' ');
    for (var i = 0; i < 10; i++) {
      value = value.replaceAll(fa[i], '$i').replaceAll(ar[i], '$i');
    }
    return value.toLowerCase();
  }

  static String _normName(String value) => normalize(value)
      .replaceAll(RegExp(r'[^\p{L}\p{N}]', unicode: true), '')
      .trim();

  static VoiceExpenseDraft parse(String input, List<String> people) {
    final normalized = normalize(input);
    final words = normalized.replaceAll(RegExp(r'[،,؛.!؟?]'), ' ')
        .split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();

    final participantMatch = RegExp(
      r'(?:بین|ميان|میان|تقسیم\s+بین)\s+([\p{L}\d]+)\s*(?:نفر|تایی)?',
      unicode: true,
    ).firstMatch(normalized);
    final participantCount = participantMatch == null
        ? null : _numberValue(participantMatch.group(1)!);

    final nameText = normalized
        .replaceAll(RegExp(r'[^\p{L}\p{N}]', unicode: true), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    String? payer;
    for (final person in people) {
      final name = RegExp.escape(normalize(person).trim());
      final boundedName = '(?:^|\\s)$name(?:\\s|\$)';
      if (RegExp('$boundedName\\s*(?:پرداخت کرد|حساب کرد|کارت کشید|داد)').hasMatch(nameText) ||
          RegExp('(?:پرداخت کرد|حساب کرد|کارت کشید)\\s*$name(?:\\s|\$)').hasMatch(nameText)) {
        payer = person;
        break;
      }
    }

    final mentionedPeople = <String>{};
    for (final person in people) {
      final name = RegExp.escape(normalize(person).trim());
      if (name.isNotEmpty && RegExp('(?:^|\\s)$name(?:\\s|\$)').hasMatch(nameText)) {
        mentionedPeople.add(person);
      }
    }
    Set<String>? participants;
    if (participantCount != null && participantCount > 0) {
      if (participantCount == people.length) {
        participants = people.toSet();
      } else if (mentionedPeople.length == participantCount) {
        participants = mentionedPeople;
      }
    } else if (mentionedPeople.length > 1) {
      participants = mentionedPeople;
    }

    final amount = _extractAmount(words, participantMatch?.group(1));
    final firstAmountWord = words.indexWhere((word) =>
      _numbers.containsKey(word) || word == 'هزار' || word == 'میلیون' ||
      RegExp(r'^\d[\d,.]*$').hasMatch(word));
    var titleWords = firstAmountWord >= 0 ? words.take(firstAmountWord).toList() : words.toList();
    const fillers = {'دیشب','امشب','امروز','دیروز','رفتیم','رفت','به','یه','یک','برای','با','هزینه','مبلغ'};
    titleWords = titleWords.where((word) => !fillers.contains(word) &&
      !people.any((p) => _normName(p) == _normName(word))).toList();

    return VoiceExpenseDraft(
      title: titleWords.join(' ').trim().isEmpty ? 'هزینه جدید' : titleWords.join(' ').trim(),
      amount: amount, payer: payer, participants: participants,
      participantCount: participantCount,
    );
  }

  static int? _numberValue(String word) =>
      int.tryParse(word) ?? _numbers[word];

  static int? _parseNumeric(String word) {
    final value = word.replaceAll(',', '');
    if (value.contains('.') && value.split('.').last.length == 3) {
      return int.tryParse(value.replaceAll('.', ''));
    }
    return double.tryParse(value)?.round();
  }

  static int? _extractAmount(List<String> words, String? participantToken) {
    // Handle common spoken halves such as «سه و نیم میلیون» explicitly.
    for (var j = 0; j + 3 < words.length; j++) {
      final base = _numberValue(words[j]);
      if (base != null && words[j + 1] == 'و' && words[j + 2] == 'نیم' &&
          (words[j + 3] == 'میلیون' || words[j + 3] == 'هزار')) {
        final scale = words[j + 3] == 'میلیون' ? 1000000 : 1000;
        return base * scale + scale ~/ 2;
      }
    }
    final excluded = <int>{};
    if (participantToken != null) {
      final idx = words.indexOf(participantToken);
      if (idx >= 0) { excluded.add(idx); if (idx + 1 < words.length && words[idx + 1] == 'نفر') excluded.add(idx + 1); }
    }
    final cues = {'مبلغ','هزینه','شد','میشه','می‌شود','تومان','تومن','ریال','جمع','کل','قیمت','پرداخت'};
    final segments = <({int start, int end, int value, bool magnitude})>[];
    var i = 0;
    while (i < words.length) {
      if (excluded.contains(i)) { i++; continue; }
      final start = i;
      var total = 0, current = 0;
      var found = false, magnitude = false, million = false;
      while (i < words.length) {
        if (excluded.contains(i)) break;
        final word = words[i];
        final numeric = _parseNumeric(word);
        if (numeric != null) { current += numeric; found = true; i++; continue; }
        if (_numbers.containsKey(word)) { current += _numbers[word]!; found = true; i++; continue; }
        if (word == 'هزار') { total += (current == 0 ? 1 : current) * 1000; current = 0; found = true; magnitude = true; i++; continue; }
        if (word == 'میلیون') { total += (current == 0 ? 1 : current) * 1000000; current = 0; found = true; magnitude = true; million = true; i++; continue; }
        if (word == 'و' && found && i + 1 < words.length &&
            (_numbers.containsKey(words[i + 1]) || _parseNumeric(words[i + 1]) != null)) { i++; continue; }
        break;
      }
      if (found) {
        if (million && current > 0 && current < 1000) current *= 1000;
        final value = total + current;
        if (value > 0) segments.add((start:start,end:i,value:value,magnitude:magnitude));
      }
      if (i == start) i++;
    }
    if (segments.isEmpty) return null;
    for (final segment in segments) {
      final before = segment.start > 0 ? words[segment.start - 1] : '';
      final after = segment.end < words.length ? words[segment.end] : '';
      if (segment.magnitude || cues.contains(before) || cues.contains(after)) return segment.value;
    }
    return segments.first.value;
  }
}
