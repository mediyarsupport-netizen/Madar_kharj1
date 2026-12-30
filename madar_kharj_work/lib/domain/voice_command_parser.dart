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

  static String normalize(String input) => input
      .replaceAll('ي', 'ی')
      .replaceAll('ك', 'ک')
      .replaceAll('۰', '0').replaceAll('۱', '1').replaceAll('۲', '2')
      .replaceAll('۳', '3').replaceAll('۴', '4').replaceAll('۵', '5')
      .replaceAll('۶', '6').replaceAll('۷', '7').replaceAll('۸', '8')
      .replaceAll('۹', '9')
      .replaceAll('٠', '0').replaceAll('١', '1').replaceAll('٢', '2')
      .replaceAll('٣', '3').replaceAll('٤', '4').replaceAll('٥', '5')
      .replaceAll('٦', '6').replaceAll('٧', '7').replaceAll('٨', '8')
      .replaceAll('٩', '9');

  static VoiceExpenseDraft parse(String input, List<String> people) {
    final normalized = normalize(input).toLowerCase();
    final words = normalized
        .replaceAll(RegExp(r'[،,؛.!؟?]'), ' ')
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty)
        .toList();

    String? payer;
    for (final person in people) {
      if (normalized.contains(normalize(person).toLowerCase())) {
        payer = person;
        break;
      }
    }

    int? participantCount;
    final betweenIndex = words.indexWhere((word) => word == 'بین' || word == 'برای');
    if (betweenIndex >= 0 && betweenIndex + 1 < words.length) {
      participantCount = _numberValue(words[betweenIndex + 1]);
      if (participantCount == null && betweenIndex + 2 < words.length) {
        participantCount = _numberValue(words[betweenIndex + 2]);
      }
    }
    final mentionedPeople = people.where((person) =>
        normalized.contains(normalize(person).toLowerCase())).toSet();
    Set<String>? participants;
    if (participantCount == people.length && participantCount > 0) {
      participants = people.toSet();
    } else if (participantCount != null &&
        participantCount > 0 &&
        mentionedPeople.length == participantCount) {
      participants = mentionedPeople;
    } else if (participantCount == null && mentionedPeople.length > 1) {
      participants = mentionedPeople;
    }

    final amount = _extractAmount(words);
    final numberStart = words.indexWhere((word) =>
        _numbers.containsKey(word) ||
        word == 'هزار' || word == 'میلیون' ||
        RegExp(r'^\d+[\d.]*.hasMatch(word));
    var titleWords = numberStart > 0 ? words.take(numberStart).toList() : <String>[];
    const fillers = {'دیشب', 'امشب', 'امروز', 'دیروز', 'رفتیم', 'رفت', 'به', 'یه', 'یک', 'برای', 'با'};
    titleWords = titleWords.where((word) => !fillers.contains(word) && word != payer).toList();
    final title = titleWords.join(' ').trim();

    return VoiceExpenseDraft(
      title: title.isEmpty ? 'هزینه جدید' : title,
      amount: amount,
      payer: payer,
      participants: participants,
      participantCount: participantCount,
    );
  }

  static int? _numberValue(String word) {
    final digits = int.tryParse(word);
    return digits ?? _numbers[word];
  }

  static int? _extractAmount(List<String> words) {
    final numeric = words.where((word) => RegExp(r'^\d[\d,.]*.hasMatch(word)).toList();
    if (numeric.isNotEmpty) {
      final cleaned = numeric.first.replaceAll(RegExp(r'[^0-9]'), '');
      return int.tryParse(cleaned);
    }

    var total = 0;
    var current = 0;
    var found = false;
    var hadMillion = false;
    for (final word in words) {
      if (_numbers.containsKey(word)) {
        current += _numbers[word]!;
        found = true;
      } else if (word == 'هزار') {
        total += (current == 0 ? 1 : current) * 1000;
        current = 0;
        found = true;
      } else if (word == 'میلیون') {
        total += (current == 0 ? 1 : current) * 1000000;
        current = 0;
        hadMillion = true;
        found = true;
      } else if (word == 'و' && found) {
        continue;
      } else if (found) {
        break;
      }
    }
    if (!found) return null;
    if (hadMillion && current > 0 && current < 1000) current *= 1000;
    return total + current;
  }
}
).hasMatch(word));
    var titleWords = numberStart > 0 ? words.take(numberStart).toList() : <String>[];
    const fillers = {'دیشب', 'امشب', 'امروز', 'دیروز', 'رفتیم', 'رفت', 'به', 'یه', 'یک', 'برای', 'با'};
    titleWords = titleWords.where((word) => !fillers.contains(word) && word != payer).toList();
    final title = titleWords.join(' ').trim();

    return VoiceExpenseDraft(
      title: title.isEmpty ? 'هزینه جدید' : title,
      amount: amount,
      payer: payer,
      participants: participants,
      participantCount: participantCount,
    );
  }

  static int? _numberValue(String word) {
    final digits = int.tryParse(word);
    return digits ?? _numbers[word];
  }

  static int? _extractAmount(List<String> words) {
    final numeric = words.where((word) => RegExp(r'^\\d[\\d,.]*$').hasMatch(word)).toList();
    if (numeric.isNotEmpty) {
      final cleaned = numeric.first.replaceAll(RegExp(r'[^0-9]'), '');
      return int.tryParse(cleaned);
    }

    var total = 0;
    var current = 0;
    var found = false;
    var hadMillion = false;
    for (final word in words) {
      if (_numbers.containsKey(word)) {
        current += _numbers[word]!;
        found = true;
      } else if (word == 'هزار') {
        total += (current == 0 ? 1 : current) * 1000;
        current = 0;
        found = true;
      } else if (word == 'میلیون') {
        total += (current == 0 ? 1 : current) * 1000000;
        current = 0;
        hadMillion = true;
        found = true;
      } else if (word == 'و' && found) {
        continue;
      } else if (found) {
        break;
      }
    }
    if (!found) return null;
    if (hadMillion && current > 0 && current < 1000) current *= 1000;
    return total + current;
  }
}
).hasMatch(word)).toList();
    if (numeric.isNotEmpty) {
      final cleaned = numeric.first.replaceAll(RegExp(r'[^0-9]'), '');
      return int.tryParse(cleaned);
    }

    var total = 0;
    var current = 0;
    var found = false;
    var hadMillion = false;
    for (final word in words) {
      if (_numbers.containsKey(word)) {
        current += _numbers[word]!;
        found = true;
      } else if (word == 'هزار') {
        total += (current == 0 ? 1 : current) * 1000;
        current = 0;
        found = true;
      } else if (word == 'میلیون') {
        total += (current == 0 ? 1 : current) * 1000000;
        current = 0;
        hadMillion = true;
        found = true;
      } else if (word == 'و' && found) {
        continue;
      } else if (found) {
        break;
      }
    }
    if (!found) return null;
    if (hadMillion && current > 0 && current < 1000) current *= 1000;
    return total + current;
  }
}
).hasMatch(word));
    var titleWords = numberStart > 0 ? words.take(numberStart).toList() : <String>[];
    const fillers = {'دیشب', 'امشب', 'امروز', 'دیروز', 'رفتیم', 'رفت', 'به', 'یه', 'یک', 'برای', 'با'};
    titleWords = titleWords.where((word) => !fillers.contains(word) && word != payer).toList();
    final title = titleWords.join(' ').trim();

    return VoiceExpenseDraft(
      title: title.isEmpty ? 'هزینه جدید' : title,
      amount: amount,
      payer: payer,
      participants: participants,
      participantCount: participantCount,
    );
  }

  static int? _numberValue(String word) {
    final digits = int.tryParse(word);
    return digits ?? _numbers[word];
  }

  static int? _extractAmount(List<String> words) {
    final numeric = words.where((word) => RegExp(r'^\d[\d,.]*.hasMatch(word)).toList();
    if (numeric.isNotEmpty) {
      final cleaned = numeric.first.replaceAll(RegExp(r'[^0-9]'), '');
      return int.tryParse(cleaned);
    }

    var total = 0;
    var current = 0;
    var found = false;
    var hadMillion = false;
    for (final word in words) {
      if (_numbers.containsKey(word)) {
        current += _numbers[word]!;
        found = true;
      } else if (word == 'هزار') {
        total += (current == 0 ? 1 : current) * 1000;
        current = 0;
        found = true;
      } else if (word == 'میلیون') {
        total += (current == 0 ? 1 : current) * 1000000;
        current = 0;
        hadMillion = true;
        found = true;
      } else if (word == 'و' && found) {
        continue;
      } else if (found) {
        break;
      }
    }
    if (!found) return null;
    if (hadMillion && current > 0 && current < 1000) current *= 1000;
    return total + current;
  }
}
).hasMatch(word)).toList();
    if (numeric.isNotEmpty) {
      final cleaned = numeric.first.replaceAll(RegExp(r'[^0-9]'), '');
      return int.tryParse(cleaned);
    }

    var total = 0;
    var current = 0;
    var found = false;
    var hadMillion = false;
    for (final word in words) {
      if (_numbers.containsKey(word)) {
        current += _numbers[word]!;
        found = true;
      } else if (word == 'هزار') {
        total += (current == 0 ? 1 : current) * 1000;
        current = 0;
        found = true;
      } else if (word == 'میلیون') {
        total += (current == 0 ? 1 : current) * 1000000;
        current = 0;
        hadMillion = true;
        found = true;
      } else if (word == 'و' && found) {
        continue;
      } else if (found) {
        break;
      }
    }
    if (!found) return null;
    if (hadMillion && current > 0 && current < 1000) current *= 1000;
    return total + current;
  }
}
