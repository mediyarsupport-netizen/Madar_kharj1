import 'dart:ui';
import 'dart:io';
import 'package:image/image.dart' as img;
import 'package:crypto/crypto.dart';
import 'package:tesseract_ocr/tesseract_ocr.dart';
import 'package:tesseract_ocr/ocr_engine_config.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:url_launcher/url_launcher.dart';
import 'domain/voice_command_parser.dart';
import 'data/local_store.dart';
import 'domain/gathering.dart';
import 'domain/expense_allocation.dart';
import 'domain/settlement_engine.dart';
import 'domain/settlement_record.dart';
import 'domain/invoice_parser.dart';

void main() => runApp(const MadarApp());

const bg = Color(0xFF07131D);
const mint = Color(0xFF8DE2C5);
const gold = Color(0xFFE7C98A);

class MadarApp extends StatelessWidget {
  const MadarApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'مادر خرج',
    theme: ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      fontFamily: 'Vazirmatn',
      textTheme: const TextTheme(
        displayLarge: TextStyle(fontSize: 34, fontWeight: FontWeight.w800, height: 1.2),
        displayMedium: TextStyle(fontSize: 30, fontWeight: FontWeight.w800, height: 1.2),
        displaySmall: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, height: 1.25),
        headlineLarge: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, height: 1.25),
        headlineMedium: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, height: 1.3),
        headlineSmall: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, height: 1.3),
        titleLarge: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, height: 1.3),
        titleMedium: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, height: 1.35),
        titleSmall: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, height: 1.35),
        bodyLarge: TextStyle(fontSize: 17, height: 1.55),
        bodyMedium: TextStyle(fontSize: 16, height: 1.5),
        bodySmall: TextStyle(fontSize: 14, height: 1.45),
        labelLarge: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, height: 1.3),
        labelMedium: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, height: 1.3),
        labelSmall: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, height: 1.3),
      ),
      scaffoldBackgroundColor: bg,
      colorScheme: ColorScheme.fromSeed(
        seedColor: mint,
        brightness: Brightness.dark,
        surface: const Color(0xFF102331),
      ).copyWith(
        primary: mint,
        secondary: gold,
        surface: const Color(0xFF102331),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: Colors.white,
          fontSize: 21,
          fontWeight: FontWeight.w800,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: mint,
          textStyle: const TextStyle(fontFamily: 'Vazirmatn', fontSize: 15, fontWeight: FontWeight.w700),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: mint,
          foregroundColor: const Color(0xFF09202B),
          textStyle: const TextStyle(fontFamily: 'Vazirmatn', fontSize: 15, fontWeight: FontWeight.w800),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
          padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 12),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: mint,
          textStyle: const TextStyle(fontFamily: 'Vazirmatn', fontSize: 15, fontWeight: FontWeight.w700),
          side: BorderSide(color: mint.withOpacity(.45)),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        ),
      ),
      listTileTheme: const ListTileThemeData(
        titleTextStyle: TextStyle(fontFamily: 'Vazirmatn', fontSize: 16, fontWeight: FontWeight.w700, color: Colors.white),
        subtitleTextStyle: TextStyle(fontFamily: 'Vazirmatn', fontSize: 14, height: 1.45, color: Colors.white70),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white.withOpacity(.055),
        labelStyle: const TextStyle(color: Colors.white70),
        hintStyle: const TextStyle(color: Colors.white38),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: Colors.white.withOpacity(.12)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: Colors.white.withOpacity(.12)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: mint, width: 1.4),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: const Color(0xFF0B1B27),
        indicatorColor: mint.withOpacity(.16),
        elevation: 0,
        height: 72,
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        elevation: 8,
        shape: StadiumBorder(),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: const Color(0xFF183142),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      dividerTheme: DividerThemeData(
        color: Colors.white.withOpacity(.10),
        thickness: 1,
      ),
    ),
    home: const Home(),
  );
}

class Home extends StatefulWidget {
  const Home({super.key});
  @override State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  final people = <String>[];
  final memberContacts = <String, Map<String, dynamic>>{};
  final costs = <Map<String,dynamic>>[];
  final gatherings = <Gathering>[];
  final settlements = <Map<String, dynamic>>[];
  String activeGatheringId = 'default';
  Gathering? get activeGathering {
    for (final gathering in gatherings) {
      if (gathering.id == activeGatheringId) return gathering;
    }
    return null;
  }
  final localStore = LocalStore();
  final personCtrl = TextEditingController();
  final titleCtrl = TextEditingController();
  final amountCtrl = TextEditingController();
  int tab = 0;
  int get total => costs.fold(0, (s,e) => s + ((e['amount'] as num?)?.toInt() ?? 0));
  int get thisMonthTotal {
    final now = DateTime.now();
    return costs.where((e) {
      final raw = e['createdAt']?.toString();
      if (raw == null) return false;
      final date = DateTime.tryParse(raw);
      return date != null && date.year == now.year && date.month == now.month;
    }).fold(0, (sum, e) => sum + ((e['amount'] as num?)?.toInt() ?? 0));
  }
  double get monthExpenseRatio => total == 0 ? 0 : (thisMonthTotal / total).clamp(0.0, 1.0);
  String money(int n) => '${n.toString().replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+(?!\d))'), (m) => '${m[1]},')} تومان';

  @override void initState() { super.initState(); load(); }

  @override
  void dispose() {
    personCtrl.dispose();
    titleCtrl.dispose();
    amountCtrl.dispose();
    super.dispose();
  }

  bool _hasFinancialHistory(String person) {
    final appearsInCost = costs.any((cost) {
      if (cost['payer'] == person) return true;
      final participants = cost['participants'];
      if (participants is List && participants.contains(person)) return true;
      final allocation = cost['allocation'];
      if (allocation is Map) {
        final paidBy = allocation['paidBy'];
        final shares = allocation['shares'];
        if (paidBy is Map && paidBy.containsKey(person)) return true;
        if (shares is Map && shares.containsKey(person)) return true;
      }
      return false;
    });
    return appearsInCost || settlements.any((raw) =>
      raw['fromPerson'] == person || raw['toPerson'] == person);
  }

  void removePerson(String person) {
    if (_hasFinancialHistory(person)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('نمی‌شه $person رو حذف کرد؛ در هزینه‌های قبلی ثبت شده و حذفش حساب‌ها رو به‌هم می‌ریزه.'),
          duration: const Duration(seconds: 4),
        ),
      );
      return;
    }
    setState(() { people.remove(person); memberContacts.remove(person); });
    save();
  }
  Future<void> load() async {
    try {
      final data = await localStore.load();
      people
        ..clear()
        ..addAll(List<String>.from(data['people'] as List));
      costs
        ..clear()
        ..addAll((data['costs'] as List).map(
          (e) => Map<String, dynamic>.from(e as Map),
        ));
      gatherings
        ..clear()
        ..addAll((data['gatherings'] as List).cast<Gathering>());
      activeGatheringId = data['activeGatheringId'] as String? ??
          (gatherings.isEmpty ? 'default' : gatherings.first.id);
      if (gatherings.isNotEmpty) {
        final active = gatherings.firstWhere(
          (g) => g.id == activeGatheringId,
          orElse: () => gatherings.first,
        );
        activeGatheringId = active.id;
        people..clear()..addAll(active.people);
        costs..clear()..addAll(active.costs.map((e) => Map<String, dynamic>.from(e)));
      settlements..clear()..addAll(active.settlements.map((e) => Map<String, dynamic>.from(e)));
      memberContacts..clear()..addAll(active.memberContacts.map((name, contact) => MapEntry(name, Map<String, dynamic>.from(contact))));
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('خواندن اطلاعات ذخیره‌شده با مشکل روبه‌رو شد.')),
        );
      }
    }
    if (mounted) setState(() {});
  }
  Future<void> save() async {
    try {
      if (gatherings.isEmpty) {
        gatherings.add(Gathering.migrateLegacy(people: people, costs: costs));
        activeGatheringId = gatherings.first.id;
      } else {
        final index = gatherings.indexWhere((g) => g.id == activeGatheringId);
        if (index >= 0) {
          gatherings[index] = Gathering(
            id: activeGatheringId,
            title: gatherings[index].title,
            createdAt: gatherings[index].createdAt,
            archivedAt: gatherings[index].archivedAt,
            people: people,
            costs: costs,
            settlements: settlements,
            memberContacts: memberContacts,
          );
        }
      }
      await localStore.save(
        people: people,
        costs: costs,
        gatherings: gatherings,
        activeGatheringId: activeGatheringId,
      );
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('ذخیره اطلاعات انجام نشد؛ فضای گوشی را بررسی کن.')),
        );
      }
    }
  }
  Widget glass({required Widget child, EdgeInsets padding = const EdgeInsets.all(16)}) =>
    ClipRRect(
      borderRadius: BorderRadius.circular(26),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
              colors: [
                Colors.white.withOpacity(.16),
                const Color(0xFF163F5A).withOpacity(.58),
                const Color(0xFF071522).withOpacity(.72),
              ],
              stops: const [0, .52, 1],
            ),
            borderRadius: BorderRadius.circular(26),
            border: Border.all(
              color: Colors.white.withOpacity(.28),
              width: 1.15,
            ),
            boxShadow: [
              BoxShadow(
                color: mint.withOpacity(.055),
                blurRadius: 28,
                spreadRadius: -8,
                offset: const Offset(0, 12),
              ),
              BoxShadow(
                color: Colors.black.withOpacity(.20),
                blurRadius: 20,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: child,
        ),
      ),
    );
  Future<void> createGathering() async {
    final controller = TextEditingController();
    try {
      final title = await showDialog<String>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('دورهمی جدید'),
          content: TextField(
            controller: controller,
            autofocus: true,
            textInputAction: TextInputAction.done,
            decoration: const InputDecoration(labelText: 'اسم دورهمی', hintText: 'مثلاً سفر شمال'),
            onSubmitted: (value) => Navigator.pop(dialogContext, value.trim()),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('لغو')),
            FilledButton(onPressed: () => Navigator.pop(dialogContext, controller.text.trim()), child: const Text('ساختن')),
          ],
        ),
      );
      if (title == null || title.trim().isEmpty || !mounted) return;
      final duplicate = gatherings.any((g) => g.title.trim().toLowerCase() == title.trim().toLowerCase() && !g.isArchived);
      if (duplicate) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('یک دورهمی فعال با این اسم داری.')));
        return;
      }
      final gathering = Gathering(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        title: title.trim(),
        createdAt: DateTime.now(),
        people: const [],
        costs: const [],
      );
      setState(() {
        gatherings.add(gathering);
        activeGatheringId = gathering.id;
        people.clear();
        costs.clear();
        settlements.clear();
        memberContacts.clear();
        tab = 0;
      });
      await save();
    } finally {
      controller.dispose();
    }
  }

  Future<void> selectGathering(Gathering gathering) async {
    if (gathering.isArchived) return;
    setState(() {
      activeGatheringId = gathering.id;
      people..clear()..addAll(gathering.people);
      costs..clear()..addAll(gathering.costs.map((e) => Map<String, dynamic>.from(e)));
      settlements..clear()..addAll(gathering.settlements.map((e) => Map<String, dynamic>.from(e)));
      memberContacts..clear()..addAll(gathering.memberContacts.map((name, contact) => MapEntry(name, Map<String, dynamic>.from(contact))));
      tab = 0;
    });
    await save();
  }

  Future<void> archiveGathering(Gathering gathering) async {
    final activeCount = gatherings.where((g) => !g.isArchived).length;
    if (activeCount <= 1) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('حداقل یک دورهمی فعال باید باقی بمونه.')));
      return;
    }
    final index = gatherings.indexWhere((g) => g.id == gathering.id);
    if (index < 0 || gathering.isArchived) return;
    setState(() {
      gatherings[index] = gathering.archive();
      if (activeGatheringId == gathering.id) {
        final next = gatherings.firstWhere((g) => !g.isArchived);
        activeGatheringId = next.id;
        people..clear()..addAll(next.people);
        costs..clear()..addAll(next.costs.map((e) => Map<String, dynamic>.from(e)));
        settlements..clear()..addAll(next.settlements.map((e) => Map<String, dynamic>.from(e)));
        memberContacts..clear()..addAll(next.memberContacts.map((name, contact) => MapEntry(name, Map<String, dynamic>.from(contact))));
      }
    });
    await save();
  }

  Future<void> restoreGathering(Gathering gathering) async {
    final index = gatherings.indexWhere((g) => g.id == gathering.id);
    if (index < 0 || !gathering.isArchived) return;
    setState(() => gatherings[index] = gathering.restore());
    await save();
  }

  Future<void> manageGatherings() async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, refreshDialog) => AlertDialog(
          title: const Text('دورهمی‌های من'),
          content: SizedBox(
            width: double.maxFinite,
            child: ListView(
              shrinkWrap: true,
              children: [
                ...gatherings.map((gathering) => ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    gathering.isArchived ? Icons.archive_outlined : Icons.groups_rounded,
                    color: gathering.isArchived ? Colors.white38 : mint,
                  ),
                  title: Text(gathering.title),
                  subtitle: Text(gathering.isArchived
                      ? 'بایگانی‌شده'
                      : '${gathering.people.length} عضو · ${gathering.costs.length} هزینه'),
                  trailing: gathering.isArchived
                      ? IconButton(
                          tooltip: 'بازگردانی',
                          icon: const Icon(Icons.unarchive_outlined, color: mint),
                          onPressed: () async {
                            await restoreGathering(gathering);
                            refreshDialog(() {});
                          },
                        )
                      : IconButton(
                          tooltip: 'بایگانی',
                          icon: const Icon(Icons.archive_outlined),
                          onPressed: () async {
                            await archiveGathering(gathering);
                            refreshDialog(() {});
                          },
                        ),
                  onTap: gathering.isArchived ? null : () async {
                    await selectGathering(gathering);
                    if (dialogContext.mounted) Navigator.pop(dialogContext);
                  },
                )),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('بستن')),
            FilledButton.icon(onPressed: () {
              Navigator.pop(dialogContext);
              createGathering();
            }, icon: const Icon(Icons.add), label: const Text('دورهمی جدید')),
          ],
        ),
      ),
    );
  }

  Future<void> addPerson() async {
    personCtrl.clear();
    await showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('عضو جدید'),
        content: TextField(
          controller: personCtrl,
          autofocus: true,
          textInputAction: TextInputAction.done,
          decoration: const InputDecoration(hintText: 'اسم عضو'),
          onSubmitted: (_) => _submitPerson(dialogContext),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('لغو'),
          ),
          FilledButton(
            onPressed: () => _submitPerson(dialogContext),
            child: const Text('افزودن'),
          ),
        ],
      ),
    );
  }

  Future<void> editPersonContact(String person) async {
    final current = memberContacts[person] ?? const <String, dynamic>{};
    final phoneCtrl = TextEditingController(text: current['phone']?.toString() ?? '');
    var smsConsent = current['smsConsent'] == true;
    try {
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => StatefulBuilder(
          builder: (dialogContext, refresh) => AlertDialog(
            title: Text('اطلاعات تماس $person'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: phoneCtrl,
                  keyboardType: TextInputType.phone,
                  textDirection: TextDirection.ltr,
                  decoration: const InputDecoration(
                    labelText: 'شماره موبایل',
                    hintText: '+98912xxxxxxx',
                  ),
                ),
                const SizedBox(height: 8),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: smsConsent,
                  onChanged: (value) => refresh(() => smsConsent = value ?? false),
                  title: const Text('رضایت برای دریافت پیامک'),
                  subtitle: const Text('فقط پیام‌های مربوط به حساب و تسویه'),
                  controlAffinity: ListTileControlAffinity.leading,
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('انصراف'),
              ),
              FilledButton(
                onPressed: () {
                  final phone = phoneCtrl.text.trim().replaceAll(' ', '').replaceAll('-', '');
                  if (phone.isNotEmpty &&
                      !RegExp(r'^\+?[0-9۰-۹٠-٩]{7,15}$').hasMatch(phone)) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('شماره موبایل معتبر وارد کن.')),
                    );
                    return;
                  }
                  setState(() {
                    memberContacts[person] = {
                      'phone': phone,
                      'smsConsent': smsConsent && phone.isNotEmpty,
                    };
                  });
                  save();
                  Navigator.pop(dialogContext);
                },
                child: const Text('ذخیره'),
              ),
            ],
          ),
        ),
      );
    } finally {
      phoneCtrl.dispose();
    }
  }

  void _submitPerson(BuildContext dialogContext) {
    final name = personCtrl.text.trim();
    if (name.isEmpty) return;
    final duplicate = people.any(
      (person) => person.toLowerCase() == name.toLowerCase(),
    );
    if (duplicate) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('این عضو قبلاً اضافه شده.')),
      );
      return;
    }
    setState(() {
      people.add(name);
      memberContacts[name] = {'phone': '', 'smsConsent': false};
    });
    save();
    Navigator.pop(dialogContext);
  }

  Future<void> voiceExpenseAssistant() async {
    final speech = SpeechToText();
    final commandController = TextEditingController();
    var initialized = false;
    var listening = false;
    var status = 'برای ثبت صوتی، دکمه میکروفون را بزن.';
    String? localeId;

    try {
      final command = await showDialog<String>(
        context: context,
        builder: (dialogContext) => StatefulBuilder(
          builder: (dialogContext, refresh) => AlertDialog(
            title: const Row(
              children: [
                Icon(Icons.graphic_eq_rounded, color: mint),
                SizedBox(width: 8),
                Text('دستیار صوتی مادر خرج'),
              ],
            ),
            content: SizedBox(
              width: double.maxFinite,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(status, style: const TextStyle(color: Colors.white70, fontSize: 14)),
                  const SizedBox(height: 12),
                  TextField(
                    controller: commandController,
                    maxLines: 4,
                    minLines: 2,
                    keyboardType: TextInputType.text,
                    autocorrect: true,
                    enableSuggestions: true,
                    textInputAction: TextInputAction.newline,
                    decoration: const InputDecoration(
                      hintText: 'مثلاً: دیشب رستوران رفتیم، سه میلیون و ششصد شد، محمد پرداخت کرد، بین چهار نفر تقسیم کن. می‌توانی از میکروفون کیبورد هم استفاده کنی.',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'تشخیص گفتار فقط در حالت روی‌دستگاه درخواست می‌شود؛ اگر زبان فارسی آفلاین روی گوشی نصب نباشد، می‌توانی متن را دستی وارد کنی. صدای خام ذخیره نمی‌شود.',
                    style: TextStyle(color: Colors.white54, fontSize: 14),
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: listening
                        ? () async {
                            await speech.stop();
                            refresh(() {
                              listening = false;
                              status = 'گفتار متوقف شد؛ متن را بررسی کن.';
                            });
                          }
                        : () async {
                            try {
                              if (!initialized) {
                                final available = await speech.initialize(
                                  onStatus: (value) {
                                    if (dialogContext.mounted) {
                                      refresh(() {
                                        listening = speech.isListening;
                                        status = listening ? 'در حال شنیدن صدای تو...' : 'آماده دریافت فرمان صوتی';
                                      });
                                    }
                                  },
                                  onError: (error) {
                                    if (dialogContext.mounted) {
                                      refresh(() {
                                        listening = false;
                                        status = 'تشخیص گفتار در دسترس نیست؛ متن را دستی وارد کن.';
                                      });
                                    }
                                  },
                                );
                                if (!available) {
                                  refresh(() => status = 'سرویس تشخیص گفتار گوشی فعال نیست؛ متن را دستی وارد کن.');
                                  return;
                                }
                                final locales = await speech.locales();
                                for (final locale in locales) {
                                  if (locale.localeId.toLowerCase().startsWith('fa')) {
                                    localeId = locale.localeId;
                                    break;
                                  }
                                }
                                if (localeId == null) {
                                  initialized = false;
                                  refresh(() => status = 'زبان فارسی روی سرویس گفتار گوشی نصب نیست؛ زبان فارسی آفلاین را نصب کن یا از میکروفون کیبورد استفاده کن.');
                                  return;
                                }
                                initialized = true;
                              }
                              await speech.listen(
                                localeId: localeId,
                                listenOptions: SpeechListenOptions(
                                  onDevice: true,
                                  partialResults: true,
                                  listenMode: ListenMode.dictation,
                                ),
                                onResult: (result) {
                                  if (dialogContext.mounted) {
                                    refresh(() {
                                      commandController.text = result.recognizedWords;
                                      commandController.selection = TextSelection.collapsed(
                                        offset: commandController.text.length,
                                      );
                                      status = result.finalResult
                                          ? 'گفتار دریافت شد؛ متن را بررسی کن.'
                                          : 'در حال تبدیل گفتار به متن...';
                                    });
                                  }
                                },
                              );
                              refresh(() {
                                listening = true;
                                status = 'در حال شنیدن صدای تو...';
                              });
                            } catch (_) {
                              refresh(() {
                                listening = false;
                                status = 'شروع میکروفون ممکن نشد؛ مجوز و سرویس گفتار گوشی را بررسی کن.';
                              });
                            }
                          },
                    icon: Icon(listening ? Icons.stop_circle_outlined : Icons.mic_rounded),
                    label: Text(listening ? 'توقف شنیدن' : 'شروع فرمان صوتی'),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () async {
                  if (speech.isListening) await speech.cancel();
                  if (dialogContext.mounted) Navigator.pop(dialogContext);
                },
                child: const Text('لغو'),
              ),
              FilledButton(
                onPressed: () async {
                  if (speech.isListening) await speech.stop();
                  if (dialogContext.mounted) {
                    Navigator.pop(dialogContext, commandController.text.trim());
                  }
                },
                child: const Text('بررسی فرمان'),
              ),
            ],
          ),
        ),
      );
      if (command == null || command.isEmpty || !mounted) return;
      final draft = VoiceCommandParser.parse(command, people);
      if (draft.amount == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('مبلغ از فرمان پیدا نشد؛ مبلغ را در فرم ثبت هزینه وارد کن.')),
        );
      }
      if (draft.participantCount != null && draft.participants == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('گفتی هزینه بین ${draft.participantCount} نفر تقسیم شود؛ اعضا را در فرم مشخص کن.')),
        );
      }
      await addCost(
        initialTitle: draft.title,
        initialAmount: draft.amount,
        initialPayer: draft.payer,
        initialParticipants: draft.participants,
        requireExplicitPayer: true,
        requireExplicitParticipants: true,
      );
    } finally {
      if (speech.isListening) await speech.cancel();
      commandController.dispose();
    }
  }

  Future<List<File>> _prepareInvoiceOcrImages(File original) async {
    final bytes = await original.readAsBytes();
    final decoded = img.decodeImage(bytes);
    if (decoded == null) return [original];

    // Respect EXIF rotation and upscale small receipts before OCR.
    final oriented = img.bakeOrientation(decoded);
    final targetWidth = oriented.width < 2200 ? 2200 : oriented.width.clamp(2200, 3000).toInt();
    final resized = img.copyResize(
      oriented,
      width: targetWidth,
      interpolation: img.Interpolation.cubic,
    );
    final gray = img.grayscale(resized);
    final enhanced = img.adjustColor(
      gray,
      contrast: 1.35,
      brightness: 0.035,
    );

    final temp = await getTemporaryDirectory();
    final stamp = DateTime.now().microsecondsSinceEpoch;
    final enhancedFile = File('${temp.path}/invoice_ocr_${stamp}_enhanced.jpg');
    await enhancedFile.writeAsBytes(img.encodeJpg(enhanced, quality: 96), flush: true);
    return [original, enhancedFile];
  }

  int _invoiceOcrTextScore(String text, InvoiceDraft draft) {
    final normalized = InvoiceParser.normalizeDigits(text);
    final persianLetters = RegExp(r'[آ-ی]').allMatches(normalized).length;
    final latinLetters = RegExp(r'[A-Za-z]').allMatches(normalized).length;
    final digits = RegExp(r'\d').allMatches(normalized).length;
    final replacementChars = RegExp(r'[�□]').allMatches(normalized).length;
    final usefulLines = normalized.split(RegExp(r'[\r\n]+'))
        .where((line) => line.trim().length >= 3).length;
    return draft.confidence +
        (draft.lineItems.length.clamp(0, 8).toInt() * 2) +
        (persianLetters.clamp(0, 80).toInt() ~/ 4) +
        (latinLetters.clamp(0, 40).toInt() ~/ 8) +
        (digits.clamp(0, 40).toInt() ~/ 4) +
        (usefulLines.clamp(0, 20).toInt()) -
        (replacementChars * 5);
  }

  Future<void> scanInvoice() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: const Color(0xFF102432),
      builder: (sheetContext) => SafeArea(
        child: Wrap(children: [
          ListTile(
            leading: const Icon(Icons.camera_alt_outlined, color: mint),
            title: const Text('عکس گرفتن با دوربین'),
            onTap: () => Navigator.pop(sheetContext, ImageSource.camera),
          ),
          ListTile(
            leading: const Icon(Icons.photo_library_outlined, color: mint),
            title: const Text('انتخاب عکس از گالری'),
            onTap: () => Navigator.pop(sheetContext, ImageSource.gallery),
          ),
        ]),
      ),
    );
    if (source == null || !mounted) return;
    try {
      final image = await ImagePicker().pickImage(source: source, imageQuality: 100, maxWidth: 3200, maxHeight: 4200);
      if (image == null || !mounted) return;
      // OCR both the original and a rotation-corrected, enlarged,
      // grayscale/high-contrast copy. Receipts vary in layout and lighting.
      final ocrCandidates = <String>[];
      final ocrImages = await _prepareInvoiceOcrImages(File(image.path));
      for (final ocrImage in ocrImages) {
        for (final pageMode in ['6', '4', '11']) {
          try {
            final text = await TesseractOcr.extractText(
              ocrImage.path,
              config: OCRConfig(
                language: 'fas+eng',
                engine: OCREngine.tesseract,
                options: {
                  'tessedit_pageseg_mode': pageMode,
                  'preserve_interword_spaces': '1',
                  'user_defined_dpi': '300',
                },
              ),
            );
            if (text.trim().isNotEmpty) ocrCandidates.add(text);
          } catch (_) {
            // A failed pass should not prevent the remaining OCR attempts.
          }
        }
      }
      // Remove generated OCR copies after all passes have completed.
      for (final file in ocrImages.skip(1)) {
        try { if (await file.exists()) await file.delete(); } catch (_) {}
      }
      String recognizedText = '';
      InvoiceDraft? bestDraft;
      var bestOcrScore = -1;
      for (final candidate in ocrCandidates) {
        final parsed = InvoiceParser.parse(candidate);
        final score = _invoiceOcrTextScore(candidate, parsed);
        if (score > bestOcrScore) {
          recognizedText = candidate;
          bestDraft = parsed;
          bestOcrScore = score;
        }
      }
      final draft = bestDraft ?? InvoiceParser.parse('');
      final titleDraft = TextEditingController(text: draft.suggestedTitle);
      final amountDraft = TextEditingController(text: draft.suggestedTotal?.toString() ?? '');
      final itemTitleDrafts = draft.lineItems.map((item) => TextEditingController(text: item.description)).toList();
      final itemAmountDrafts = draft.lineItems.map((item) => TextEditingController(text: item.amount.toString())).toList();
      try {
        final shouldImport = await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: const Text('بررسی فاکتور اسکن‌شده'),
            content: SizedBox(
              width: double.maxFinite,
              child: SingleChildScrollView(child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: Image.file(File(image.path), height: 150, width: double.infinity, fit: BoxFit.cover),
                  ),
                  const SizedBox(height: 12),
                  TextField(controller: titleDraft, decoration: const InputDecoration(labelText: 'عنوان هزینه')),
                  TextField(controller: amountDraft, keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: draft.currency == InvoiceCurrency.rial
                          ? 'جمع کل (تومان؛ تبدیل‌شده از ریال)'
                          : 'جمع کل (تومان)',
                    )),
                  if (draft.warnings.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    ...draft.warnings.map((warning) => Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text('⚠ $warning',
                        style: const TextStyle(color: Colors.orangeAccent, fontSize: 14)),
                    )),
                  ],
                  Text('اطمینان استخراج: ${draft.confidence}٪',
                    style: const TextStyle(color: Colors.white54, fontSize: 14)),
                  const SizedBox(height: 12),
                  Text('مبالغ پیدا‌شده: ${draft.amountCandidates.isEmpty ? 'موردی پیدا نشد' : draft.amountCandidates.map(money).join('، ')}',
                    style: const TextStyle(color: mint, fontSize: 14)),
                  if (draft.subtotal != null || draft.tax != null || draft.discount != null) ...[
                    const SizedBox(height: 8),
                    const Text('جزئیات مالی تشخیص‌داده‌شده', style: TextStyle(fontWeight: FontWeight.bold)),
                    if (draft.subtotal != null) Text('جمع جزء: ${money(draft.subtotal!)}', style: const TextStyle(color: Colors.white70, fontSize: 14)),
                    if (draft.tax != null) Text('مالیات: ${money(draft.tax!)}', style: const TextStyle(color: Colors.white70, fontSize: 14)),
                    if (draft.discount != null) Text('تخفیف: ${money(draft.discount!)}', style: const TextStyle(color: Colors.white70, fontSize: 14)),
                  ],
                  if (draft.lineItems.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    const Text('اقلام احتمالی شناسایی‌شده', style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 5),
                    ...List.generate(draft.lineItems.length, (index) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('قلم ${index + 1} · تعداد ${draft.lineItems[index].quantity}', style: const TextStyle(color: Colors.white54, fontSize: 14)),
                        TextField(controller: itemTitleDrafts[index], decoration: const InputDecoration(labelText: 'نام کالا یا خدمت')),
                        TextField(controller: itemAmountDrafts[index], keyboardType: TextInputType.number,
                          decoration: const InputDecoration(labelText: 'مبلغ قلم (تومان)')),
                      ]),
                    )),
                  ],
                  const SizedBox(height: 8),
                  const Text('متن خوانده‌شده از فاکتور', style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 5),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(color: Colors.black26, borderRadius: BorderRadius.circular(12)),
                    child: SelectableText(
                      recognizedText.isEmpty ? 'متنی از تصویر تشخیص داده نشد؛ مبلغ را دستی وارد کن.' : recognizedText,
                      style: const TextStyle(fontSize: 14, color: Colors.white70),
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'خواندن متن فارسی و انگلیسی روی گوشی و بدون اینترنت انجام می‌شود؛ کیفیت عکس روی دقت اثر دارد، پس مبلغ و متن را پیش از ثبت بررسی کن.',
                    style: TextStyle(color: Colors.white54, fontSize: 14),
                  ),
                ],
              )),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('لغو')),
              FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('تأیید و ادامه ثبت')),
            ],
          ),
        );
        if (shouldImport == true && mounted) {
          final normalized = InvoiceParser.normalizeDigits(amountDraft.text);
          final amount = int.tryParse(normalized.replaceAll(RegExp(r'[^0-9]'), ''));
          final invoiceSha256 = sha256.convert(await File(image.path).readAsBytes()).toString();
          final duplicate = costs.any((cost) => cost['invoiceSha256'] == invoiceSha256);
          if (duplicate) {
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('این تصویر فاکتور قبلاً در همین دورهمی ثبت شده است.')),
              );
            }
            return;
          }
          final documents = await getApplicationDocumentsDirectory();
          final invoiceDirectory = Directory('${documents.path}/invoices');
          await invoiceDirectory.create(recursive: true);
          final storedImage = await File(image.path).copy(
            '${invoiceDirectory.path}/receipt_${DateTime.now().microsecondsSinceEpoch}.jpg',
          );
          final saved = await addCost(
            initialTitle: titleDraft.text.trim().isEmpty ? 'فاکتور' : titleDraft.text.trim(),
            initialAmount: amount,
            invoiceImagePath: storedImage.path,
            invoiceOcrText: recognizedText,
            invoiceSha256: invoiceSha256,
            invoiceLineItems: List.generate(draft.lineItems.length, (index) {
              final itemAmountText = InvoiceParser.normalizeDigits(itemAmountDrafts[index].text);
              return <String, dynamic>{
                'description': itemTitleDrafts[index].text.trim(),
                'quantity': draft.lineItems[index].quantity,
                'amount': int.tryParse(itemAmountText.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0,
              };
            }).where((item) => (item['description'] as String).isNotEmpty && (item['amount'] as int) > 0).toList(),
          );
          if (!saved && await storedImage.exists()) await storedImage.delete();
        }
      } finally {
        titleDraft.dispose();
        amountDraft.dispose();
        for (final controller in itemTitleDrafts) { controller.dispose(); }
        for (final controller in itemAmountDrafts) { controller.dispose(); }
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('خواندن فاکتور انجام نشد. عکس واضح‌تری بگیر یا اطلاعات را دستی وارد کن.')),
        );
      }
    }
  }

  void _showAppMessage(String message, {bool isError = false}) {
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: isError
              ? const Color(0xFF542D38)
              : const Color(0xFF183D43),
          elevation: 14,
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 18),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          duration: const Duration(seconds: 4),
          content: Row(
            children: [
              Icon(
                isError ? Icons.error_outline_rounded : Icons.info_outline_rounded,
                color: isError ? const Color(0xFFFFA7A7) : mint,
                size: 23,
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Text(
                  message,
                  textAlign: TextAlign.right,
                  style: const TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 15,
                    height: 1.55,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
  }

  Future<void> openAddCostForm() async {
    if (!mounted) return;
    try {
      // تا وقتی دورهمی ساخته نشده، کاربر باید دلیل باز نشدن فرم را واضح ببیند.
      if (activeGathering == null) {
        final shouldCreateGathering = await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: const Row(
              children: [
                Icon(Icons.groups_rounded, color: gold),
                SizedBox(width: 9),
                Expanded(child: Text('اول یک دورهمی بساز')),
              ],
            ),
            content: const Text(
              'برای ثبت هزینه، اول باید یک دورهمی داشته باشی. اسم دورهمی‌ات رو بساز تا بعد اعضا و هزینه‌ها رو ثبت کنیم.',
              textAlign: TextAlign.right,
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 15,
                height: 1.7,
                fontWeight: FontWeight.w600,
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text('فعلاً نه'),
              ),
              FilledButton.icon(
                onPressed: () => Navigator.pop(dialogContext, true),
                icon: const Icon(Icons.add_rounded),
                label: const Text('ساخت دورهمی'),
              ),
            ],
          ),
        );
        if (shouldCreateGathering != true || !mounted) return;
        await createGathering();
        return;
      }

      // اگر دورهمی هست اما عضوی ندارد، مسیر افزودن عضو را پیشنهاد بده.
      if (people.isEmpty) {
        final addFirstMember = await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: const Text('برای ثبت هزینه یک عضو اضافه کن'),
            content: const Text('هزینه باید به نام پرداخت‌کننده و افراد حاضر ثبت شود. اول یک عضو به دورهمی اضافه کنیم؟'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text('فعلاً نه'),
              ),
              FilledButton.icon(
                onPressed: () => Navigator.pop(dialogContext, true),
                icon: const Icon(Icons.person_add_alt_1_rounded),
                label: const Text('افزودن عضو'),
              ),
            ],
          ),
        );
        if (addFirstMember != true || !mounted) return;
        await addPerson();
        if (!mounted || people.isEmpty) return;
      }
      await addCost();
    } catch (error) {
      if (!mounted) return;
      _showAppMessage('فرم ثبت هزینه باز نشد. دوباره امتحان کن.', isError: true);
      debugPrint('openAddCostForm failed: $error');
    }
  }

  Future<bool> addCost({String? initialTitle, int? initialAmount, String? initialPayer, Set<String>? initialParticipants, String? invoiceImagePath, String? invoiceOcrText, String? invoiceSha256, List<Map<String, dynamic>>? invoiceLineItems, bool requireExplicitPayer = false, bool requireExplicitParticipants = false}) async {
    if (people.isEmpty) {
      _showAppMessage('برای ثبت هزینه، اول حداقل یک عضو به این دورهمی اضافه کن.', isError: true);
      return false;
    }
    titleCtrl.text = initialTitle ?? '';
    amountCtrl.text = initialAmount?.toString() ?? '';
    final selectedPayers = <String>{if (people.contains(initialPayer)) initialPayer! else if (!requireExplicitPayer) people.first};
    final selectedParticipants = <String>{
      if (initialParticipants != null && initialParticipants.any(people.contains))
        ...initialParticipants.where(people.contains)
      else if (!requireExplicitParticipants)
        ...people,
    };
    final payerControllers = <String, TextEditingController>{
      for (final person in people) person: TextEditingController(),
    };
    final shareControllers = <String, TextEditingController>{
      for (final person in people) person: TextEditingController(),
    };
    var customShares = false;
    try {
      final saved = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => StatefulBuilder(
          builder: (dialogContext, refresh) => AlertDialog(
            title: const Text('ثبت هزینه'),
            content: SizedBox(
              width: double.maxFinite,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(controller: titleCtrl,
                      decoration: const InputDecoration(labelText: 'عنوان هزینه')),
                    TextField(
                      controller: amountCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'مبلغ کل به تومان'),
                    ),
                    const SizedBox(height: 18),
                    const Text('چه کسانی پرداخت کردند؟',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 6),
                    ...people.map((person) => Column(
                      children: [
                        CheckboxListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          value: selectedPayers.contains(person),
                          title: Text(person),
                          onChanged: (checked) => refresh(() {
                            if (checked == true) {
                              selectedPayers.add(person);
                            } else if (selectedPayers.length > 1) {
                              selectedPayers.remove(person);
                              payerControllers[person]!.clear();
                            }
                          }),
                        ),
                        if (selectedPayers.contains(person))
                          Padding(
                            padding: const EdgeInsets.only(left: 12, bottom: 8),
                            child: TextField(
                              controller: payerControllers[person],
                              keyboardType: TextInputType.number,
                              decoration: InputDecoration(
                                labelText: 'مبلغ پرداختی $person',
                                suffixText: 'تومان',
                              ),
                            ),
                          ),
                      ],
                    )),
                    const Divider(height: 24),
                    const Text('سهم چه کسانی محاسبه بشه؟',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                    ...people.map((person) => CheckboxListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      value: selectedParticipants.contains(person),
                      title: Text(person),
                      onChanged: (checked) => refresh(() {
                        if (checked == true) {
                          selectedParticipants.add(person);
                        } else {
                          selectedParticipants.remove(person);
                          shareControllers[person]!.clear();
                        }
                      }),
                    )),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('تقسیم سهم به‌صورت سفارشی'),
                      subtitle: const Text('خاموش: تقسیم مساوی بین افراد انتخاب‌شده'),
                      value: customShares,
                      onChanged: (value) => refresh(() => customShares = value),
                    ),
                    if (customShares)
                      ...people.where(selectedParticipants.contains).map((person) =>
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: TextField(
                            controller: shareControllers[person],
                            keyboardType: TextInputType.number,
                            decoration: InputDecoration(
                              labelText: 'سهم $person به تومان',
                            ),
                          ),
                        )),
                    const SizedBox(height: 8),
                    const Text(
                      'مجموع پرداخت‌ها و سهم‌ها باید دقیقاً برابر مبلغ کل باشد.',
                      style: TextStyle(color: Colors.white60, fontSize: 14),
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(dialogContext),
                child: const Text('لغو')),
              FilledButton(
                onPressed: () async {
                  final amount = int.tryParse(
                    amountCtrl.text.replaceAll(',', '').replaceAll('٬', '').trim(),
                  );
                  if (titleCtrl.text.trim().isEmpty || amount == null || amount <= 0 ||
                      selectedPayers.isEmpty || selectedParticipants.isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('عنوان، مبلغ و افراد پرداخت‌کننده و شرکت‌کننده رو کامل کن.')),
                    );
                    return;
                  }
                  final paidBy = <String, int>{};
                  if (selectedPayers.length == 1) {
                    paidBy[selectedPayers.first] = amount;
                  } else {
                    for (final person in selectedPayers) {
                      final value = int.tryParse(
                        payerControllers[person]!.text.replaceAll(',', '').trim(),
                      );
                      if (value == null || value < 0) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('مبلغ پرداختی $person رو وارد کن.')),
                        );
                        return;
                      }
                      paidBy[person] = value;
                    }
                  }
                  try {
                    final shares = customShares
                      ? <String, int>{
                          for (final person in selectedParticipants)
                            person: int.parse(
                              shareControllers[person]!.text.replaceAll(',', '').trim(),
                            ),
                        }
                      : ExpenseAllocation.equalSplit(
                          total: amount,
                          paidBy: paidBy,
                          participants: selectedParticipants.toList(),
                        ).shares;
                    final allocation = ExpenseAllocation(
                      total: amount, paidBy: paidBy, shares: shares,
                    );
                    final expense = <String, dynamic>{
                      'title': titleCtrl.text.trim(),
                      'amount': amount,
                      'createdAt': DateTime.now().toIso8601String(),
                      'payer': paidBy.keys.first,
                      'participants': selectedParticipants.toList(),
                      'allocation': allocation.toJson(),
                      if (invoiceImagePath != null) 'invoiceImagePath': invoiceImagePath,
                      if (invoiceOcrText != null) 'invoiceOcrText': invoiceOcrText,
                      if (invoiceSha256 != null) 'invoiceSha256': invoiceSha256,
                      if (invoiceLineItems != null) 'invoiceLineItems': invoiceLineItems,
                    };
                    setState(() => costs.add(expense));
                    await save();
                    Navigator.pop(dialogContext, true);
                  } on FormatException {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('سهم همه افراد رو با عدد معتبر وارد کن.')),
                    );
                  } on ArgumentError catch (error) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(error.message?.toString() ?? 'مجموع مبالغ درست نیست.')),
                    );
                  }
                },
                child: const Text('ثبت هزینه'),
              ),
            ],
          ),
        ),
      );
      return saved == true;
    } finally {
      for (final controller in payerControllers.values) {
        controller.dispose();
      }
      for (final controller in shareControllers.values) {
        controller.dispose();
      }
    }
  }
  Widget _glassNavItem({
    required int index,
    required IconData icon,
    required String label,
    required Color accent,
  }) {
    final selected = tab == index;
    return Expanded(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: () {
            if (tab != index) setState(() => tab = index);
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 260),
            curve: Curves.easeOutCubic,
            transform: Matrix4.translationValues(0, selected ? -8 : 0, 0),
            margin: EdgeInsets.fromLTRB(3, selected ? 1 : 9, 3, selected ? 0 : 2),
            padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 2),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(19),
              gradient: selected
                  ? LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Colors.white.withOpacity(.27),
                        accent.withOpacity(.20),
                        const Color(0xFF102A3B).withOpacity(.82),
                      ],
                    )
                  : LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Colors.white.withOpacity(.12),
                        const Color(0xFF173044).withOpacity(.48),
                        Colors.white.withOpacity(.025),
                      ],
                    ),
              border: Border.all(
                color: selected ? accent.withOpacity(.72) : Colors.white.withOpacity(.16),
                width: selected ? 1.25 : .8,
              ),
              boxShadow: [
                BoxShadow(
                  color: selected ? accent.withOpacity(.28) : Colors.black.withOpacity(.16),
                  blurRadius: selected ? 19 : 10,
                  offset: Offset(0, selected ? 7 : 4),
                ),
                if (selected)
                  BoxShadow(color: Colors.white.withOpacity(.10), blurRadius: 8, offset: const Offset(0, -2)),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 260),
                  width: index == 0 ? (selected ? 45 : 40) : (selected ? 39 : 35),
                  height: index == 0 ? (selected ? 42 : 37) : (selected ? 36 : 33),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(selected ? 13 : 12),
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Colors.white.withOpacity(selected ? .30 : .18),
                        accent.withOpacity(selected ? .25 : .12),
                        const Color(0xFF071724).withOpacity(.60),
                      ],
                    ),
                    border: Border.all(color: accent.withOpacity(selected ? .65 : .30)),
                    boxShadow: [
                      BoxShadow(color: accent.withOpacity(selected ? .24 : .10), blurRadius: selected ? 14 : 8, offset: const Offset(0, 3)),
                      const BoxShadow(color: Colors.black26, blurRadius: 5, offset: Offset(0, 3)),
                    ],
                  ),
                  child: Icon(
                    icon,
                    size: index == 0 ? (selected ? 26 : 23) : (selected ? 23 : 21),
                    color: selected ? Colors.white : Colors.white.withOpacity(.78),
                    shadows: [Shadow(color: accent.withOpacity(.75), blurRadius: selected ? 12 : 6)],
                  ),
                ),
                const SizedBox(height: 4),
                AnimatedDefaultTextStyle(
                  duration: const Duration(milliseconds: 220),
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    color: selected ? Colors.white : Colors.white.withOpacity(.72),
                    fontSize: selected ? 14 : 13,
                    height: 1.25,
                    fontWeight: selected ? FontWeight.w900 : FontWeight.w700,
                    shadows: selected ? [Shadow(color: accent.withOpacity(.65), blurRadius: 9)] : const [],
                  ),
                  child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override Widget build(BuildContext context) {
    // ترتیب صفحات با شناسه تب‌ها ثابت می‌ماند؛ فقط جای آیتم خانه در نوار وسط است.
    final pages = [homePage(), peoplePage(), reportPage(), costsPage(), profilePage()];
    return Scaffold(
      body: Stack(children:[
        Positioned(top:-80,right:-70,child:glow(220,mint)),
        Positioned(bottom:40,left:-90,child:glow(240,gold)),
        SafeArea(child:pages[tab]),
      ]),
      floatingActionButton: tab==3 ? FloatingActionButton.extended(
        onPressed:openAddCostForm,
        backgroundColor:mint,
        foregroundColor:bg,
        icon:const Icon(Icons.add),
        label:const Text('ثبت هزینه'),
      ) : null,
      bottomNavigationBar: ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(25)),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.white.withOpacity(.13),
                  const Color(0xFF102638).withOpacity(.91),
                  const Color(0xFF071522).withOpacity(.97),
                ],
              ),
              border: Border(
                top: BorderSide(color: Colors.white.withOpacity(.24), width: 1),
              ),
              boxShadow: [
                BoxShadow(color: mint.withOpacity(.08), blurRadius: 22, offset: const Offset(0, -7)),
              ],
            ),
            child: SafeArea(
              top: false,
              child: SizedBox(
                height: 78,
                child: Row(
                  children: [
                    _glassNavItem(index:1, icon:Icons.groups_rounded, label:'اعضا', accent:const Color(0xFF8EDFCB)),
                    _glassNavItem(index:2, icon:Icons.pie_chart_rounded, label:'گزارش', accent:const Color(0xFF71D8F4)),
                    _glassNavItem(index:0, icon:Icons.home_rounded, label:'خانه', accent:mint),
                    _glassNavItem(index:3, icon:Icons.receipt_long_rounded, label:'هزینه‌ها', accent:const Color(0xFFD39AFF)),
                    _glassNavItem(index:4, icon:Icons.person_rounded, label:'پروفایل', accent:gold),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
  Widget glow(double size,Color c)=>Container(width:size,height:size,decoration:BoxDecoration(shape:BoxShape.circle,color:c.withOpacity(.12),boxShadow:[BoxShadow(color:c.withOpacity(.24),blurRadius:90,spreadRadius:30)]));
  Widget dashboardAction({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    required Color accent,
  }) => Material(
    color: Colors.transparent,
    child: InkWell(
      borderRadius: BorderRadius.circular(24),
      onTap: onTap,
      child: Ink(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          gradient: LinearGradient(
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
            colors: [accent.withOpacity(.20), const Color(0xFF132B3A).withOpacity(.86), Colors.white.withOpacity(.035)],
          ),
          border: Border.all(color: accent.withOpacity(.30)),
          boxShadow: [
            BoxShadow(color: accent.withOpacity(.08), blurRadius: 24, offset: const Offset(0, 10)),
            const BoxShadow(color: Colors.black26, blurRadius: 18, offset: Offset(0, 8)),
          ],
        ),
        child: Row(children: [
          Container(
            width: 48, height: 48,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(colors: [accent.withOpacity(.34), accent.withOpacity(.08)]),
              border: Border.all(color: accent.withOpacity(.45)),
              boxShadow: [BoxShadow(color: accent.withOpacity(.16), blurRadius: 18)],
            ),
            child: Icon(icon, color: accent, size: 24),
          ),
          const SizedBox(width: 13),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
            const SizedBox(height: 4),
            Text(subtitle, style: const TextStyle(color: Colors.white60, fontSize: 14)),
          ])),
          Icon(Icons.arrow_back_ios_new_rounded, size: 14, color: accent.withOpacity(.85)),
        ]),
      ),
    ),
  );

  Widget categoryTile({required IconData icon, required String title, required String subtitle, required Color accent, required VoidCallback onTap}) => Material(
    color: Colors.transparent,
    child: InkWell(
      borderRadius: BorderRadius.circular(25),
      onTap: onTap,
      child: Ink(
        height: 132,
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(25),
          gradient: LinearGradient(begin: Alignment.topRight, end: Alignment.bottomLeft, colors: [accent.withOpacity(.22), const Color(0xFF132B3A).withOpacity(.92), Colors.white.withOpacity(.035)]),
          border: Border.all(color: accent.withOpacity(.30)),
          boxShadow: [BoxShadow(color: accent.withOpacity(.10), blurRadius: 22, offset: const Offset(0, 9)), const BoxShadow(color: Colors.black26, blurRadius: 16, offset: Offset(0, 8))],
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(width: 48, height: 48, decoration: BoxDecoration(shape: BoxShape.circle, gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [accent.withOpacity(.42), accent.withOpacity(.08)]), border: Border.all(color: accent.withOpacity(.48)), boxShadow: [BoxShadow(color: accent.withOpacity(.18), blurRadius: 18, offset: const Offset(0, 5))]), child: Icon(icon, color: accent, size: 25)),
          const Spacer(),
          Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900)),
          const SizedBox(height: 3),
          Text(subtitle, style: const TextStyle(fontSize: 14, color: Colors.white60)),
        ]),
      ),
    ),
  );

  Widget homePage() => ListView(
    padding: const EdgeInsets.fromLTRB(16, 10, 16, 112),
    children: [
      Row(children: [
        IconButton(tooltip: 'اعلان‌ها', onPressed: () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('فعلاً اعلان جدیدی نداری.'))), icon: const Icon(Icons.notifications_none_rounded, color: Colors.white70, size: 26)),
        const Spacer(),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          mainAxisSize: MainAxisSize.min,
          children: [
            ShaderMask(
              blendMode: BlendMode.srcIn,
              shaderCallback: (bounds) => const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFFFFF2C9), Color(0xFFFFD477), Color(0xFFC58A35)],
              ).createShader(bounds),
              child: const Text(
                'مادرخرج',
                style: TextStyle(
                  fontSize: 29,
                  height: 1.15,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -.7,
                  shadows: [Shadow(color: Color(0x88E7C98A), blurRadius: 15, offset: Offset(0, 3))],
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'تو خوش بگذرون، حسابش با مادرخرج!',
              style: TextStyle(
                color: const Color(0xFFFFDFA0),
                fontSize: 13,
                height: 1.2,
                fontWeight: FontWeight.w900,
                shadows: [Shadow(color: gold.withOpacity(.45), blurRadius: 9)],
              ),
            ),
          ],
        ),
        const SizedBox(width: 12),
        Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: manageGatherings,
            borderRadius: BorderRadius.circular(20),
            child: Container(
              width: 58,
              height: 58,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFFFFE8AD), Color(0xFFE2B85E), Color(0xFF8C571D)],
                ),
                border: Border.all(color: Colors.white.withOpacity(.82), width: 1.5),
                boxShadow: [
                  BoxShadow(color: gold.withOpacity(.38), blurRadius: 25, spreadRadius: 1, offset: const Offset(0, 5)),
                  const BoxShadow(color: Colors.black45, blurRadius: 10, offset: Offset(0, 6)),
                  BoxShadow(color: Colors.white.withOpacity(.24), blurRadius: 5, offset: const Offset(-2, -3)),
                ],
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Positioned(top: 5, right: 7, child: Icon(Icons.auto_awesome_rounded, size: 12, color: Colors.white.withOpacity(.9))),
                  const Icon(Icons.account_balance_wallet_rounded, color: Color(0xFF182B35), size: 34),
                  Positioned(bottom: 8, left: 9, child: Container(width: 8, height: 8, decoration: BoxDecoration(shape: BoxShape.circle, color: const Color(0xFFFFF4D5), boxShadow: [BoxShadow(color: Colors.white.withOpacity(.9), blurRadius: 7)]))),
                ],
              ),
            ),
          ),
        ),
      ]),
      const SizedBox(height: 17),
      glass(child: Row(children: [
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.center, children: [
          const Text('موجودی دورهمی فعلی', style: TextStyle(color: Colors.white70, fontSize: 12)),
          const SizedBox(height: 8),
          Text(money(total), textAlign: TextAlign.center, style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w900, color: Color(0xFFFFE4A9))),
          const SizedBox(height: 3),
          const Text('تومان', style: TextStyle(color: Colors.white70, fontSize: 13)),
        ])),
        Container(width: 1, height: 86, margin: const EdgeInsets.symmetric(horizontal: 10), color: Colors.white.withOpacity(.24)),
        Expanded(child: Column(children: [
          const Text('تعداد اعضا', style: TextStyle(color: Colors.white70, fontSize: 12)),
          const SizedBox(height: 9),
          SizedBox(height: 43, child: Center(child: people.isEmpty
            ? Icon(Icons.groups_rounded, color: mint.withOpacity(.8), size: 34)
            : SizedBox(height: 43, child: Stack(alignment: Alignment.center, children: [
                for (var i = 0; i < (people.length > 4 ? 4 : people.length); i++)
                  Positioned(
                    left: 7.0 + i * 23,
                    child: Container(
                      width: 39, height: 39,
                      decoration: BoxDecoration(shape: BoxShape.circle, gradient: LinearGradient(colors: [ [const Color(0xFF5B7CE2), const Color(0xFF2A9D8F), const Color(0xFFB66BD4), const Color(0xFFDA9853)][i], const Color(0xFF152B40)]), border: Border.all(color: Colors.white70, width: 1.4)),
                      alignment: Alignment.center,
                      child: Text(people[i].characters.first, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14)),
                    ),
                  ),
              ])))),
          const SizedBox(height: 5),
          Text('${people.length} نفر', style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900)),
        ])),
      ])),
      const SizedBox(height: 19),
      Row(children: [const Expanded(child: Text('دسترسی سریع', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900))), Text(activeGathering?.title ?? 'دورهمی من', style: const TextStyle(color: mint, fontSize: 13))]),
      const SizedBox(height: 11),
      SizedBox(height: 116, child: ListView(scrollDirection: Axis.horizontal, children: [
        _quickTile(Icons.add_circle_outline_rounded, 'ثبت هزینه', const Color(0xFF43E0B0), openAddCostForm),
        _quickTile(Icons.document_scanner_rounded, 'اسکن فاکتور', const Color(0xFFD58BFF), scanInvoice),
        _quickTile(Icons.calculate_rounded, 'تقسیم هزینه', const Color(0xFF39C8FF), openAddCostForm),
        _quickTile(Icons.handshake_rounded, 'تسویه حساب', const Color(0xFFFFC36F), addSettlement),
        _quickTile(Icons.bar_chart_rounded, 'گزارش‌ها', const Color(0xFF9D9BFF), () => setState(() => tab = 2)),
      ])),
      const SizedBox(height: 15),
      Material(color: Colors.transparent, child: InkWell(
        borderRadius: BorderRadius.circular(30),
        onTap: voiceExpenseAssistant,
        child: Ink(
          padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 15),
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(30), gradient: const LinearGradient(begin: Alignment.centerRight, end: Alignment.centerLeft, colors: [Color(0xD914344E), Color(0xD90A2336), Color(0xD91A3150)]), border: Border.all(color: const Color(0xFF70DFFF).withOpacity(.48), width: 1.3), boxShadow: [BoxShadow(color: const Color(0xFF29BFEF).withOpacity(.16), blurRadius: 27, spreadRadius: -3), const BoxShadow(color: Colors.black38, blurRadius: 18, offset: Offset(0, 9))]),
          child: Row(children: [
            Container(width: 57, height: 57, decoration: BoxDecoration(shape: BoxShape.circle, gradient: const LinearGradient(colors: [Color(0xFF5BE7FF), Color(0xFF294DDB)]), border: Border.all(color: Colors.white70, width: 1.4), boxShadow: [BoxShadow(color: const Color(0xFF35CFFF).withOpacity(.45), blurRadius: 24)]), child: const Icon(Icons.mic_rounded, color: Colors.white, size: 31)),
            const SizedBox(width: 13),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              const Text('دستیار صوتی هوشمند', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
              const SizedBox(height: 4),
              const Text('صحبت کن، ثبت می‌کنیم...', style: TextStyle(color: Colors.white70, fontSize: 13)),
              const SizedBox(height: 7),
              Row(mainAxisAlignment: MainAxisAlignment.end, children: List.generate(17, (i) => Container(margin: const EdgeInsets.symmetric(horizontal: 1.5), width: 3, height: [7,13,20,11,27,17,10,23,15,28,12,19,8,16,24,10,6][i].toDouble(), decoration: BoxDecoration(color: const Color(0xFF68DFFF).withOpacity(.9), borderRadius: BorderRadius.circular(5))))),
            ])),
            const Icon(Icons.chevron_right_rounded, color: Color(0xFF7EDFFF), size: 28),
          ]),
        ),
      )),
      const SizedBox(height: 17),
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(flex: 4, child: glass(padding: const EdgeInsets.all(11), child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Row(children: [
            const Expanded(child: Text('خلاصه این ماه', textAlign: TextAlign.right, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w900))),
            Icon(Icons.trending_up_rounded, color: mint, size: 19),
          ]),
          const SizedBox(height: 12),
          Center(child: SizedBox(width: 82, height: 82, child: Stack(alignment: Alignment.center, children: [
            SizedBox(width: 82, height: 82, child: CircularProgressIndicator(
              value: monthExpenseRatio,
              strokeWidth: 10,
              strokeCap: StrokeCap.round,
              backgroundColor: Colors.white12,
              valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF41D7A5)),
            )),
            Container(width: 58, height: 58, decoration: const BoxDecoration(shape: BoxShape.circle, color: Color(0xFF102A3A))),
            Text('${(monthExpenseRatio * 100).round()}%', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: Colors.white)),
          ]))),
          const SizedBox(height: 12),
          const Text('هزینه‌های این ماه', style: TextStyle(color: Colors.white70, fontSize: 12)),
          const SizedBox(height: 3),
          FittedBox(fit: BoxFit.scaleDown, child: Text(money(thisMonthTotal), style: const TextStyle(color: Color(0xFF78E6D1), fontSize: 16, fontWeight: FontWeight.w900))),
          const SizedBox(height: 9),
          const Divider(height: 10),
          Row(children: [Icon(Icons.receipt_long_rounded, color: gold, size: 15), const SizedBox(width: 4), Expanded(child: Text('${costs.length} هزینه ثبت‌شده', style: const TextStyle(fontSize: 13, color: Colors.white70), textAlign: TextAlign.right))]),
          const SizedBox(height: 5),
          Row(children: [Icon(Icons.groups_rounded, color: mint, size: 15), const SizedBox(width: 4), Expanded(child: Text('${people.length} عضو', style: const TextStyle(fontSize: 13, color: Colors.white70), textAlign: TextAlign.right))]),
        ]))),
        const SizedBox(width: 9),
        Expanded(flex: 6, child: glass(padding: const EdgeInsets.all(10), child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Row(children: [
            const Expanded(child: Text('هزینه‌های اخیر', textAlign: TextAlign.right, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900))),
            Icon(Icons.access_time_rounded, color: Colors.white70, size: 18),
          ]),
          const SizedBox(height: 9),
          if (costs.isEmpty)
            const Padding(padding: EdgeInsets.symmetric(vertical: 24), child: Text('هنوز هزینه‌ای ثبت نشده', style: TextStyle(color: Colors.white60, fontSize: 12)))
          else
            ...costs.reversed.take(3).map((e) => _compactCostTile(e)),
          const SizedBox(height: 3),
          Align(alignment: Alignment.centerRight, child: TextButton(
            onPressed: () => setState(() => tab = 3),
            style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2), minimumSize: Size.zero, tapTargetSize: MaterialTapTargetSize.shrinkWrap),
            child: const Text('مشاهده همه', style: TextStyle(fontSize: 12)),
          )),
        ]))),
      ]),
    ],
  );

  Widget _compactCostTile(Map<String, dynamic> e) => Material(color: Colors.transparent, child: InkWell(onTap: () => setState(() => tab = 3), borderRadius: BorderRadius.circular(15), child: Container(
    margin: const EdgeInsets.only(bottom: 6),
    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 8),
    decoration: BoxDecoration(
      color: Colors.white.withOpacity(.045),
      borderRadius: BorderRadius.circular(15),
      border: Border.all(color: Colors.white.withOpacity(.12)),
    ),
    child: Row(children: [
      const Icon(Icons.chevron_left_rounded, color: Colors.white54, size: 16),
      const SizedBox(width: 3),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
        Text(e['title']?.toString() ?? 'هزینه', maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.right, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
        Text('توسط ${e['payer'] ?? '—'}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, color: Colors.white60)),
        Text(money((e['amount'] as num?)?.toInt() ?? 0), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, color: Color(0xFF76E5C5), fontWeight: FontWeight.w900)),
      ])),
    ]),
  )));

  Widget _quickTile(IconData icon, String title, Color accent, VoidCallback onTap) => Padding(
    padding: const EdgeInsets.only(left: 9),
    child: Material(color: Colors.transparent, child: InkWell(
      borderRadius: BorderRadius.circular(23), onTap: onTap,
      child: Ink(width: 105, padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 12), decoration: BoxDecoration(borderRadius: BorderRadius.circular(23), gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [accent.withOpacity(.30), const Color(0xFF142A3C).withOpacity(.96), Colors.white.withOpacity(.035)]), border: Border.all(color: accent.withOpacity(.55), width: 1.2), boxShadow: [BoxShadow(color: accent.withOpacity(.19), blurRadius: 19, offset: const Offset(0, 7)), const BoxShadow(color: Colors.black38, blurRadius: 12, offset: Offset(0, 6))]), child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Icon(icon, size: 33, color: accent, shadows: [Shadow(color: accent.withOpacity(.65), blurRadius: 15)]),
        const SizedBox(height: 8),
        Text(title, maxLines: 1, textAlign: TextAlign.center, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900)),
      ])),
    )),
  );

  Widget _heroMetric(IconData icon, String value, String label) => Row(children: [
    Icon(icon, color: const Color(0xFFC2F4E3), size: 17),
    const SizedBox(width: 7),
    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Colors.white)),
      Text(label, style: const TextStyle(fontSize: 13, color: Colors.white60)),
    ])),
  ]);

  Widget _innerPageHeader(String title, String subtitle, Color accent) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Row(children: [
        const Spacer(),
        Column(crossAxisAlignment: CrossAxisAlignment.end, mainAxisSize: MainAxisSize.min, children: [
          ShaderMask(
            blendMode: BlendMode.srcIn,
            shaderCallback: (bounds) => const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFFFFF2C9), Color(0xFFFFD477), Color(0xFFC58A35)],
            ).createShader(bounds),
            child: const Text('مادرخرج', style: TextStyle(fontSize: 29, height: 1.15, fontWeight: FontWeight.w900, letterSpacing: -.7)),
          ),
          const SizedBox(height: 4),
          const Text('تو خوش بگذرون، حسابش با مادرخرج!', style: TextStyle(
            color: Color(0xFFFFDFA0), fontSize: 13, height: 1.2, fontWeight: FontWeight.w900,
          )),
        ]),
        const SizedBox(width: 12),
        Container(
          width: 58, height: 58,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
              colors: [Color(0xFFFFE8AD), Color(0xFFE2B85E), Color(0xFF8C571D)]),
            border: Border.all(color: Colors.white70, width: 1.5),
            boxShadow: [BoxShadow(color: gold.withOpacity(.32), blurRadius: 22, offset: const Offset(0, 5)),
              const BoxShadow(color: Colors.black38, blurRadius: 9, offset: Offset(0, 5))],
          ),
          child: const Icon(Icons.account_balance_wallet_rounded, color: Color(0xFF182B35), size: 34),
        ),
      ]),
      const SizedBox(height: 18),
      glass(padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 15), child: Row(children: [
        Container(width: 42, height: 42, decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          gradient: LinearGradient(colors: [accent.withOpacity(.30), accent.withOpacity(.08)]),
          border: Border.all(color: accent.withOpacity(.45)),
          boxShadow: [BoxShadow(color: accent.withOpacity(.13), blurRadius: 15)],
        ), child: Icon(
          title == 'اعضای دورهمی' ? Icons.groups_rounded :
          title == 'هزینه‌ها' ? Icons.receipt_long_rounded :
          Icons.analytics_rounded, color: accent, size: 23,
        )),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text(title, textAlign: TextAlign.right, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, height: 1.3)),
          const SizedBox(height: 3),
          Text(subtitle, textAlign: TextAlign.right, style: const TextStyle(fontSize: 14, height: 1.5, color: Colors.white70)),
        ])),
      ])),
      const SizedBox(height: 15),
    ],
  );

  Widget peoplePage() => ListView(
    padding: const EdgeInsets.fromLTRB(16, 10, 16, 112),
    children: [
      _innerPageHeader('اعضای دورهمی', 'مدیریت افراد و اعضای دورهمی فعال', mint),
      Row(children: [
        const Spacer(),
        FilledButton.icon(
          onPressed: addPerson,
          icon: const Icon(Icons.add),
          label: const Text('افزودن عضو'),
        ),
      ]),
      const SizedBox(height: 12),
      if (people.isEmpty) glass(child: const Text('هنوز کسی اضافه نشده.')),
      ...people.map((person) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: glass(child: Row(children: [
          CircleAvatar(
            backgroundColor: mint.withOpacity(.18),
            child: Text(person.characters.first,
              style: const TextStyle(color: mint)),
          ),
          const SizedBox(width: 12),
          Expanded(child: Text(person)),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                (memberContacts[person]?['phone']?.toString().isNotEmpty ?? false)
                    ? memberContacts[person]!['phone'].toString()
                    : 'شماره ثبت نشده',
                style: const TextStyle(color: Colors.white60, fontSize: 12),
              ),
              if (memberContacts[person]?['smsConsent'] == true)
                const Text('دریافت پیامک فعال', style: TextStyle(color: mint, fontSize: 11)),
            ],
          ),
          if (memberContacts[person]?['smsConsent'] == true &&
              (memberContacts[person]?['phone']?.toString().isNotEmpty ?? false))
            IconButton(
              tooltip: 'ارسال صورت‌حساب اختصاصی پیامکی',
              onPressed: () => sendPersonStatement(person),
              icon: const Icon(Icons.sms_outlined, color: mint),
            ),
          IconButton(
            tooltip: 'ویرایش شماره و رضایت پیامک',
            onPressed: () => editPersonContact(person),
            icon: const Icon(Icons.edit_outlined, color: Colors.white70),
          ),
          IconButton(
            tooltip: _hasFinancialHistory(person)
                ? 'به دلیل وجود سابقه مالی قابل حذف نیست'
                : 'حذف عضو',
            onPressed: () => removePerson(person),
            icon: Icon(
              Icons.delete_outline,
              color: _hasFinancialHistory(person)
                  ? Colors.white30
                  : Colors.white70,
            ),
          ),
        ])),
      )),
    ],
  );
  Widget costsPage()=>ListView(padding:const EdgeInsets.fromLTRB(16,10,16,112),children:[
    _innerPageHeader('هزینه‌ها','همه پرداخت‌ها و فاکتورهای دورهمی',const Color(0xFFD39AFF)),
    Row(children:[const Spacer(),FilledButton.icon(onPressed:scanInvoice,icon:const Icon(Icons.document_scanner_outlined),label:const Text('اسکن فاکتور'))]),
    const SizedBox(height:12),
    if(costs.isEmpty)glass(child:const Text('هنوز هزینه‌ای وجود ندارد.')),
    ...costs.reversed.map(costTile)
  ]);
  Widget costTile(Map<String,dynamic> e)=>Padding(padding:const EdgeInsets.only(bottom:8),child:glass(child:Row(children:[Icon(e['invoiceImagePath'] is String ? Icons.document_scanner_outlined : Icons.receipt_long,color:mint,size:25),const SizedBox(width:12),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(e['title'],style:const TextStyle(fontWeight:FontWeight.bold)),Text('پرداخت‌کننده: ${e['payer']}',style:const TextStyle(color:Colors.white60,fontSize: 14))])),Text(money(e['amount']),style:const TextStyle(color:mint,fontWeight:FontWeight.bold))])));
  Map<String, int> _calculateBalances() {
    final paid = <String, int>{for (final p in people) p: 0};
    final shares = <String, int>{for (final p in people) p: 0};
    for (final cost in costs) {
      final allocationData = cost['allocation'];
      if (allocationData is Map) {
        final allocation = ExpenseAllocation.fromJson(
          Map<String, dynamic>.from(allocationData),
        );
        for (final entry in allocation.paidBy.entries) {
          paid[entry.key] = (paid[entry.key] ?? 0) + entry.value;
        }
        for (final entry in allocation.shares.entries) {
          shares[entry.key] = (shares[entry.key] ?? 0) + entry.value;
        }
        continue;
      }

      // Backward compatibility for expenses saved before custom allocations.
      final amount = cost['amount'] as int;
      final payer = cost['payer'] as String;
      paid[payer] = (paid[payer] ?? 0) + amount;
      final savedParticipants = cost['participants'];
      final participants = savedParticipants is List
          ? savedParticipants.cast<String>().where(people.contains).toList()
          : List<String>.from(people);
      if (participants.isEmpty) continue;
      final base = amount ~/ participants.length;
      var remainder = amount % participants.length;
      for (final person in participants) {
        final share = base + (remainder > 0 ? 1 : 0);
        if (remainder > 0) remainder--;
        shares[person] = (shares[person] ?? 0) + share;
      }
    }
    final balances = SettlementEngine.balances(paidByPerson: paid, shareByPerson: shares);
    for (final raw in settlements) {
      final record = SettlementRecord.fromJson(raw);
      if (!people.contains(record.fromPerson) || !people.contains(record.toPerson)) {
        throw ArgumentError('تسویه به عضوی خارج از این دورهمی اشاره می‌کند.');
      }
      balances[record.fromPerson] = (balances[record.fromPerson] ?? 0) + record.amount;
      balances[record.toPerson] = (balances[record.toPerson] ?? 0) - record.amount;
    }
    final net = balances.values.fold<int>(0, (sum, value) => sum + value);
    if (net != 0) throw ArgumentError('تاریخچه تسویه‌ها با دفتر مالی هم‌خوانی ندارد.');
    return balances;
  }
  String _normalizePhone(String raw) {
    const persian = '۰۱۲۳۴۵۶۷۸۹';
    const arabic = '٠١٢٣٤٥٦٧٨٩';
    var value = raw.trim();
    for (var i = 0; i < 10; i++) {
      value = value.replaceAll(persian[i], '$i').replaceAll(arabic[i], '$i');
    }
    return value.replaceAll(RegExp(r'[\s()-]'), '');
  }

  Map<String, dynamic> _personStatement(String person) {
    var paid = 0;
    var share = 0;
    for (final cost in costs) {
      final allocationData = cost['allocation'];
      if (allocationData is Map) {
        final allocation = ExpenseAllocation.fromJson(
          Map<String, dynamic>.from(allocationData),
        );
        paid += allocation.paidBy[person] ?? 0;
        share += allocation.shares[person] ?? 0;
        continue;
      }
      final amount = (cost['amount'] as num?)?.toInt() ?? 0;
      if (cost['payer'] == person) paid += amount;
      final rawParticipants = cost['participants'];
      final participants = rawParticipants is List
          ? rawParticipants.cast<String>().where(people.contains).toList()
          : List<String>.from(people);
      if (participants.isEmpty || !participants.contains(person)) continue;
      final base = amount ~/ participants.length;
      var remainder = amount % participants.length;
      for (final participant in participants) {
        final part = base + (remainder > 0 ? 1 : 0);
        if (remainder > 0) remainder--;
        if (participant == person) share += part;
      }
    }

    var net = paid - share;
    for (final raw in settlements) {
      final record = SettlementRecord.fromJson(raw);
      if (record.fromPerson == person) net += record.amount;
      if (record.toPerson == person) net -= record.amount;
    }
    final transfers = SettlementEngine.suggestTransfers(_calculateBalances());
    final instructions = <String>[];
    for (final transfer in transfers) {
      if (transfer.from == person) {
        instructions.add('به ${transfer.to}: ${money(transfer.amount)} پرداخت کن');
      } else if (transfer.to == person) {
        instructions.add('از ${transfer.from}: ${money(transfer.amount)} دریافت کن');
      }
    }
    return {
      'paid': paid,
      'share': share,
      'net': net,
      'instructions': instructions,
    };
  }

  Future<void> sendPersonStatement(String person) async {
    final contact = memberContacts[person];
    final rawPhone = contact?['phone']?.toString() ?? '';
    if (contact?['smsConsent'] != true || rawPhone.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('برای $person شماره موبایل و رضایت دریافت پیامک ثبت نشده.')),
      );
      return;
    }
    try {
      final statement = _personStatement(person);
      final net = statement['net'] as int;
      final status = net > 0
          ? 'بستانکار به مبلغ ${money(net)}'
          : net < 0
              ? 'بدهکار به مبلغ ${money(-net)}'
              : 'حساب تسویه است';
      final instructions = (statement['instructions'] as List<String>);
      final message = [
        'صورت‌حساب اختصاصی $person',
        'دورهمی: ${activeGathering?.title ?? 'مادرخرج'}',
        'سهم هزینه‌ها: ${money(statement['share'] as int)}',
        'مبلغ پرداخت‌شده: ${money(statement['paid'] as int)}',
        'وضعیت حساب: $status',
        if (instructions.isNotEmpty) ...instructions,
        'این پیام از برنامه مادرخرج تهیه شده است.',
      ].join('\n');
      final phone = _normalizePhone(rawPhone);
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('پیش‌نمایش صورت‌حساب پیامکی'),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('گیرنده: $person'),
                Text('شماره: $phone', textDirection: TextDirection.ltr),
                const Divider(),
                SelectableText(message, textAlign: TextAlign.right),
                const SizedBox(height: 8),
                const Text(
                  'در برنامه پیامک هم می‌تونی متن را ویرایش کنی. ارسال فقط با تأیید خودت انجام می‌شود.',
                  style: TextStyle(color: Colors.white60, fontSize: 12),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('بازگشت'),
            ),
            FilledButton.icon(
              onPressed: () => Navigator.pop(dialogContext, true),
              icon: const Icon(Icons.sms_outlined),
              label: const Text('ادامه به پیامک'),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;
      final uri = Uri(
        scheme: 'sms',
        path: phone,
        queryParameters: {'body': message},
      );
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(opened
              ? 'متن صورت‌حساب آماده شد؛ ارسال نهایی را در برنامه پیامک تأیید کن.'
              : 'برنامه پیامک باز نشد. شماره و برنامه پیامک گوشی را بررسی کن.'),
        ),
      );
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('ساخت صورت‌حساب ممکن نشد؛ اطلاعات مالی را بررسی کن.')),
        );
      }
    }
  }

  Future<void> addSettlement() async {
    late Map<String, int> balances;
    late List<SettlementTransfer> suggestions;
    try {
      balances = _calculateBalances();
      suggestions = SettlementEngine.suggestTransfers(balances);
    } catch (error) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('اول باید اطلاعات هزینه‌ها و سهم‌ها درست و کامل باشه.')),
      );
      return;
    }
    if (suggestions.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('در حال حاضر بدهی باز برای تسویه وجود نداره.')),
      );
      return;
    }
    var from = suggestions.first.from;
    var to = suggestions.first.to;
    final amountCtrl = TextEditingController(text: suggestions.first.amount.toString());
    final noteCtrl = TextEditingController();
    try {
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => StatefulBuilder(
          builder: (dialogContext, refresh) => AlertDialog(
            title: const Text('ثبت پرداخت واقعی'),
            content: SingleChildScrollView(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                DropdownButtonFormField<String>(
                  value: from,
                  decoration: const InputDecoration(labelText: 'پرداخت‌کننده'),
                  items: balances.entries.where((e) => e.value < 0).map((e) =>
                    DropdownMenuItem(value: e.key, child: Text(e.key))).toList(),
                  onChanged: (value) => refresh(() { if (value != null) from = value; }),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  value: to,
                  decoration: const InputDecoration(labelText: 'دریافت‌کننده'),
                  items: balances.entries.where((e) => e.value > 0).map((e) =>
                    DropdownMenuItem(value: e.key, child: Text(e.key))).toList(),
                  onChanged: (value) => refresh(() { if (value != null) to = value; }),
                ),
                TextField(
                  controller: amountCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'مبلغ پرداخت‌شده (تومان)'),
                ),
                TextField(controller: noteCtrl, decoration: const InputDecoration(labelText: 'یادداشت (اختیاری)')),
                const SizedBox(height: 8),
                const Text('پرداخت جزئی هم قابل ثبت است؛ مبلغ نباید از بدهی باز بیشتر باشد.',
                  style: TextStyle(color: Colors.white60, fontSize: 14)),
              ]),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('لغو')),
              FilledButton(
                onPressed: () async {
                  final amount = int.tryParse(amountCtrl.text.replaceAll(',', '').replaceAll('٬', '').trim());
                  final debtorBalance = balances[from] ?? 0;
                  final creditorBalance = balances[to] ?? 0;
                  final maxAllowed = (-debtorBalance) < creditorBalance ? -debtorBalance : creditorBalance;
                  if (from == to || debtorBalance >= 0 || creditorBalance <= 0 ||
                      amount == null || amount <= 0 || amount > maxAllowed) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('مبلغ باید بیشتر از صفر و حداکثر ${money(maxAllowed > 0 ? maxAllowed : 0)} باشد.')),
                    );
                    return;
                  }
                  final record = SettlementRecord(
                    id: DateTime.now().microsecondsSinceEpoch.toString(),
                    fromPerson: from,
                    toPerson: to,
                    amount: amount,
                    createdAt: DateTime.now(),
                    note: noteCtrl.text.trim(),
                  );
                  setState(() => settlements.add(record.toJson()));
                  await save();
                  if (dialogContext.mounted) Navigator.pop(dialogContext);
                },
                child: const Text('ثبت پرداخت'),
              ),
            ],
          ),
        ),
      );
    } finally {
      amountCtrl.dispose();
      noteCtrl.dispose();
    }
  }

  Widget settlementHistory() {
    if (settlements.isEmpty) return const SizedBox.shrink();
    return glass(child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('تاریخچه پرداخت‌های ثبت‌شده', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        ...settlements.reversed.map((raw) {
          final item = SettlementRecord.fromJson(raw);
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(children: [
              const Icon(Icons.check_circle_outline, color: mint, size: 20),
              const SizedBox(width: 8),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${item.fromPerson} ← ${item.toPerson}'),
                if (item.note.isNotEmpty) Text(item.note, style: const TextStyle(color: Colors.white54, fontSize: 14)),
                Text('${item.createdAt.toLocal()}'.split('.').first, style: const TextStyle(color: Colors.white38, fontSize: 14)),
              ])),
              Text(money(item.amount), style: const TextStyle(color: mint, fontWeight: FontWeight.bold)),
            ]),
          );
        }),
      ],
    ));
  }

  Widget settlementCard() {
    if (people.isEmpty || costs.isEmpty) {
      return glass(child: const Text('برای محاسبه تسویه، اول اعضا و هزینه‌ها رو ثبت کن.'));
    }
    try {
      final balances = _calculateBalances();
      final transfers = SettlementEngine.suggestTransfers(balances);
      final active = balances.entries.where((e) => e.value != 0).toList()
        ..sort((a, b) => b.value.compareTo(a.value));
      return glass(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('تسویه پیشنهادی', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        const SizedBox(height: 6),
        const Text('محاسبه بر اساس تقسیم مساوی بین اعضای ثبت‌شده برای هر هزینه',
          style: TextStyle(color: Colors.white60, fontSize: 14)),
        const Divider(height: 22),
        if (active.isEmpty)
          const Text('همه حساب‌ها صافه؛ هیچ بدهی‌ای باقی نمونده!', style: TextStyle(color: mint))
        else ...active.map((entry) => Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(children: [
            Expanded(child: Text(entry.key)),
            Text(entry.value > 0 ? 'طلبکار' : 'بدهکار',
              style: TextStyle(color: entry.value > 0 ? mint : gold)),
            const SizedBox(width: 10),
            Text(money(entry.value.abs()), style: const TextStyle(fontWeight: FontWeight.bold)),
          ]),
        )),
        if (transfers.isNotEmpty) ...[
          const Divider(height: 22),
          const Text('چه کسی به چه کسی پرداخت کند؟', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          ...transfers.map((t) => Padding(
            padding: const EdgeInsets.only(bottom: 7),
            child: Row(children: [
              Expanded(child: Text('${t.from}  ←  ${t.to}')),
              Text(money(t.amount), style: const TextStyle(color: mint, fontWeight: FontWeight.bold)),
            ]),
          )),
          const SizedBox(height: 8),
          Align(alignment: Alignment.centerRight, child: FilledButton.icon(
            onPressed: addSettlement,
            icon: const Icon(Icons.payments_outlined),
            label: const Text('ثبت پرداخت انجام‌شده'),
          )),
        ],
      ]));
    } catch (e) {
      return glass(child: Text('برای محاسبه تسویه، اطلاعات پرداخت و سهم‌ها باید با هم برابر باشند.\n$e'));
    }
  }

  Widget profilePage() => ListView(
    padding: const EdgeInsets.fromLTRB(16, 10, 16, 112),
    children: [
      // هدر پروفایل با همان هویت بصری صفحه خانه
      Row(children: [
        const Spacer(),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          mainAxisSize: MainAxisSize.min,
          children: [
            ShaderMask(
              blendMode: BlendMode.srcIn,
              shaderCallback: (bounds) => const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFFFFF2C9), Color(0xFFFFD477), Color(0xFFC58A35)],
              ).createShader(bounds),
              child: const Text(
                'مادرخرج',
                style: TextStyle(
                  fontSize: 29,
                  height: 1.15,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -.7,
                  shadows: [Shadow(color: Color(0x88E7C98A), blurRadius: 15, offset: Offset(0, 3))],
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'تو خوش بگذرون، حسابش با مادرخرج!',
              style: TextStyle(
                color: const Color(0xFFFFDFA0),
                fontSize: 13,
                height: 1.2,
                fontWeight: FontWeight.w900,
                shadows: [Shadow(color: gold.withOpacity(.45), blurRadius: 9)],
              ),
            ),
          ],
        ),
        const SizedBox(width: 12),
        Container(
          width: 58,
          height: 58,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFFFFE8AD), Color(0xFFE2B85E), Color(0xFF8C571D)],
            ),
            border: Border.all(color: Colors.white70, width: 1.5),
            boxShadow: [
              BoxShadow(color: gold.withOpacity(.38), blurRadius: 25, spreadRadius: 1, offset: Offset(0, 5)),
              const BoxShadow(color: Colors.black45, blurRadius: 10, offset: Offset(0, 6)),
            ],
          ),
          child: const Icon(Icons.account_balance_wallet_rounded, color: Color(0xFF182B35), size: 34),
        ),
      ]),
      const SizedBox(height: 17),
      glass(child: Column(children: [
        Container(width: 78, height: 78, decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: const LinearGradient(colors: [Color(0xFFFFD98B), Color(0xFF9C641E)]),
          border: Border.all(color: Colors.white70, width: 1.5),
          boxShadow: [BoxShadow(color: gold.withOpacity(.25), blurRadius: 24)],
        ), child: const Icon(Icons.account_balance_wallet_rounded, color: Color(0xFF17202B), size: 38)),
        const SizedBox(height: 12),
        const Text('مادرخرج', style: TextStyle(fontSize: 23, height: 1.2, fontWeight: FontWeight.w900)),
        const SizedBox(height: 4),
        const Text('مدیریت دورهمی‌ها و حساب‌وکتاب', style: TextStyle(color: Colors.white70, fontSize: 15, height: 1.5)),
        const SizedBox(height: 12),
        Text(activeGathering?.title ?? 'دورهمی من', style: const TextStyle(color: mint, fontWeight: FontWeight.w800, fontSize: 16)),
      ])),
      const SizedBox(height: 18),
      const Text('مدیریت برنامه', textAlign: TextAlign.right, style: TextStyle(fontSize: 21, height: 1.3, fontWeight: FontWeight.w900)),
      const SizedBox(height: 9),
      _profileAction(Icons.groups_rounded, 'مدیریت دورهمی‌ها', 'ساخت، جابه‌جایی و بایگانی دورهمی‌ها', manageGatherings, mint),
      _profileAction(Icons.document_scanner_rounded, 'اسکن فاکتور', 'ثبت از دوربین یا گالری با تشخیص متن', scanInvoice, const Color(0xFFD58BFF)),
      _profileAction(Icons.mic_rounded, 'دستیار صوتی', 'ثبت هزینه با گفتار و تأیید نهایی', voiceExpenseAssistant, const Color(0xFF62DFFF)),
      _profileAction(Icons.person_add_alt_1_rounded, 'افزودن عضو', 'اضافه‌کردن افراد به دورهمی فعال', addPerson, gold),
      const SizedBox(height: 18),
      const Text('حریم خصوصی و ذخیره‌سازی', textAlign: TextAlign.right, style: TextStyle(fontSize: 21, height: 1.3, fontWeight: FontWeight.w900)),
      const SizedBox(height: 9),
      glass(child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Icon(Icons.phonelink_lock_rounded, color: mint, size: 24),
        const SizedBox(width: 10),
        const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text('ذخیره‌سازی محلی و آفلاین', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
          SizedBox(height: 5),
          Text('اطلاعات دورهمی‌ها روی همین دستگاه ذخیره می‌شوند. ساخت حساب و واردکردن شماره تلفن برای استفاده از امکانات اصلی لازم نیست.', textAlign: TextAlign.right, style: TextStyle(color: Colors.white70, fontSize: 14, height: 1.7)),
        ])),
      ])),
      const SizedBox(height: 18),
      Center(child: Text('مادرخرج · نسخه آزمایشی', style: TextStyle(color: Colors.white.withOpacity(.5), fontSize: 14))),
    ],
  );

  Widget _profileAction(IconData icon, String title, String subtitle, VoidCallback action, Color accent) =>
    Padding(padding: const EdgeInsets.only(bottom: 8), child: Material(
      color: Colors.transparent,
      child: InkWell(borderRadius: BorderRadius.circular(22), onTap: action, child: glass(padding: const EdgeInsets.all(15), child: Row(children: [
        const Icon(Icons.chevron_left_rounded, color: Colors.white54),
        const Spacer(),
        Expanded(flex: 5, child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 17, height: 1.35)),
          const SizedBox(height: 3),
          Text(subtitle, textAlign: TextAlign.right, style: const TextStyle(color: Colors.white70, fontSize: 15, height: 1.55)),
        ])),
        const SizedBox(width: 11),
        Container(width: 40, height: 40, decoration: BoxDecoration(color: accent.withOpacity(.13), borderRadius: BorderRadius.circular(14), border: Border.all(color: accent.withOpacity(.35))), child: Icon(icon, color: accent, size: 21)),
      ]))),
    ));

  Widget reportPage()=>ListView(padding:const EdgeInsets.fromLTRB(16,10,16,112),children:[
    _innerPageHeader('گزارش و تسویه','خلاصه پرداخت‌ها و وضعیت حساب اعضا',const Color(0xFF71D8F4)),
    glass(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13), child: Text(
      activeGathering?.title ?? 'دورهمی من',
      textAlign: TextAlign.right,
      style: const TextStyle(color: mint, fontSize: 15, fontWeight: FontWeight.w800),
    )),
    const SizedBox(height:14),
    glass(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      const Text('جمع کل پرداخت‌ها'),const SizedBox(height:8),
      Text(money(total),style:const TextStyle(color:mint,fontSize:26,fontWeight:FontWeight.bold)),
      const Divider(height:24),Text('تعداد اعضا: ${people.length}'),Text('تعداد هزینه‌ها: ${costs.length}')
    ])),
    const SizedBox(height:14),
    settlementCard(),
    const SizedBox(height: 12),
    settlementHistory(),
  ]);
}
).hasMatch(phone)) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('شماره موبایل معتبر وارد کن.')),
                    );
                    return;
                  }
                  setState(() {
                    memberContacts[person] = {
                      'phone': phone,
                      'smsConsent': smsConsent && phone.isNotEmpty,
                    };
                  });
                  save();
                  Navigator.pop(dialogContext);
                },
                child: const Text('ذخیره'),
              ),
            ],
          ),
        ),
      );
    } finally {
      phoneCtrl.dispose();
    }
  }

  void _submitPerson(BuildContext dialogContext) {
    final name = personCtrl.text.trim();
    if (name.isEmpty) return;
    final duplicate = people.any(
      (person) => person.toLowerCase() == name.toLowerCase(),
    );
    if (duplicate) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('این عضو قبلاً اضافه شده.')),
      );
      return;
    }
    setState(() { people.add(name); memberContacts[name] = {'phone': '', 'smsConsent': false}; });
    save();
    Navigator.pop(dialogContext);
  }
  Future<void> voiceExpenseAssistant() async {
    final speech = SpeechToText();
    final commandController = TextEditingController();
    var initialized = false;
    var listening = false;
    var status = 'برای ثبت صوتی، دکمه میکروفون را بزن.';
    String? localeId;

    try {
      final command = await showDialog<String>(
        context: context,
        builder: (dialogContext) => StatefulBuilder(
          builder: (dialogContext, refresh) => AlertDialog(
            title: const Row(
              children: [
                Icon(Icons.graphic_eq_rounded, color: mint),
                SizedBox(width: 8),
                Text('دستیار صوتی مادر خرج'),
              ],
            ),
            content: SizedBox(
              width: double.maxFinite,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(status, style: const TextStyle(color: Colors.white70, fontSize: 14)),
                  const SizedBox(height: 12),
                  TextField(
                    controller: commandController,
                    maxLines: 4,
                    minLines: 2,
                    keyboardType: TextInputType.text,
                    autocorrect: true,
                    enableSuggestions: true,
                    textInputAction: TextInputAction.newline,
                    decoration: const InputDecoration(
                      hintText: 'مثلاً: دیشب رستوران رفتیم، سه میلیون و ششصد شد، محمد پرداخت کرد، بین چهار نفر تقسیم کن. می‌توانی از میکروفون کیبورد هم استفاده کنی.',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'تشخیص گفتار فقط در حالت روی‌دستگاه درخواست می‌شود؛ اگر زبان فارسی آفلاین روی گوشی نصب نباشد، می‌توانی متن را دستی وارد کنی. صدای خام ذخیره نمی‌شود.',
                    style: TextStyle(color: Colors.white54, fontSize: 14),
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: listening
                        ? () async {
                            await speech.stop();
                            refresh(() {
                              listening = false;
                              status = 'گفتار متوقف شد؛ متن را بررسی کن.';
                            });
                          }
                        : () async {
                            try {
                              if (!initialized) {
                                final available = await speech.initialize(
                                  onStatus: (value) {
                                    if (dialogContext.mounted) {
                                      refresh(() {
                                        listening = speech.isListening;
                                        status = listening ? 'در حال شنیدن صدای تو...' : 'آماده دریافت فرمان صوتی';
                                      });
                                    }
                                  },
                                  onError: (error) {
                                    if (dialogContext.mounted) {
                                      refresh(() {
                                        listening = false;
                                        status = 'تشخیص گفتار در دسترس نیست؛ متن را دستی وارد کن.';
                                      });
                                    }
                                  },
                                );
                                if (!available) {
                                  refresh(() => status = 'سرویس تشخیص گفتار گوشی فعال نیست؛ متن را دستی وارد کن.');
                                  return;
                                }
                                final locales = await speech.locales();
                                for (final locale in locales) {
                                  if (locale.localeId.toLowerCase().startsWith('fa')) {
                                    localeId = locale.localeId;
                                    break;
                                  }
                                }
                                if (localeId == null) {
                                  initialized = false;
                                  refresh(() => status = 'زبان فارسی روی سرویس گفتار گوشی نصب نیست؛ زبان فارسی آفلاین را نصب کن یا از میکروفون کیبورد استفاده کن.');
                                  return;
                                }
                                initialized = true;
                              }
                              await speech.listen(
                                localeId: localeId,
                                listenOptions: SpeechListenOptions(
                                  onDevice: true,
                                  partialResults: true,
                                  listenMode: ListenMode.dictation,
                                ),
                                onResult: (result) {
                                  if (dialogContext.mounted) {
                                    refresh(() {
                                      commandController.text = result.recognizedWords;
                                      commandController.selection = TextSelection.collapsed(
                                        offset: commandController.text.length,
                                      );
                                      status = result.finalResult
                                          ? 'گفتار دریافت شد؛ متن را بررسی کن.'
                                          : 'در حال تبدیل گفتار به متن...';
                                    });
                                  }
                                },
                              );
                              refresh(() {
                                listening = true;
                                status = 'در حال شنیدن صدای تو...';
                              });
                            } catch (_) {
                              refresh(() {
                                listening = false;
                                status = 'شروع میکروفون ممکن نشد؛ مجوز و سرویس گفتار گوشی را بررسی کن.';
                              });
                            }
                          },
                    icon: Icon(listening ? Icons.stop_circle_outlined : Icons.mic_rounded),
                    label: Text(listening ? 'توقف شنیدن' : 'شروع فرمان صوتی'),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () async {
                  if (speech.isListening) await speech.cancel();
                  if (dialogContext.mounted) Navigator.pop(dialogContext);
                },
                child: const Text('لغو'),
              ),
              FilledButton(
                onPressed: () async {
                  if (speech.isListening) await speech.stop();
                  if (dialogContext.mounted) {
                    Navigator.pop(dialogContext, commandController.text.trim());
                  }
                },
                child: const Text('بررسی فرمان'),
              ),
            ],
          ),
        ),
      );
      if (command == null || command.isEmpty || !mounted) return;
      final draft = VoiceCommandParser.parse(command, people);
      if (draft.amount == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('مبلغ از فرمان پیدا نشد؛ مبلغ را در فرم ثبت هزینه وارد کن.')),
        );
      }
      if (draft.participantCount != null && draft.participants == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('گفتی هزینه بین ${draft.participantCount} نفر تقسیم شود؛ اعضا را در فرم مشخص کن.')),
        );
      }
      await addCost(
        initialTitle: draft.title,
        initialAmount: draft.amount,
        initialPayer: draft.payer,
        initialParticipants: draft.participants,
        requireExplicitPayer: true,
        requireExplicitParticipants: true,
      );
    } finally {
      if (speech.isListening) await speech.cancel();
      commandController.dispose();
    }
  }

  Future<List<File>> _prepareInvoiceOcrImages(File original) async {
    final bytes = await original.readAsBytes();
    final decoded = img.decodeImage(bytes);
    if (decoded == null) return [original];

    // Respect EXIF rotation and upscale small receipts before OCR.
    final oriented = img.bakeOrientation(decoded);
    final targetWidth = oriented.width < 2200 ? 2200 : oriented.width.clamp(2200, 3000).toInt();
    final resized = img.copyResize(
      oriented,
      width: targetWidth,
      interpolation: img.Interpolation.cubic,
    );
    final gray = img.grayscale(resized);
    final enhanced = img.adjustColor(
      gray,
      contrast: 1.35,
      brightness: 0.035,
    );

    final temp = await getTemporaryDirectory();
    final stamp = DateTime.now().microsecondsSinceEpoch;
    final enhancedFile = File('${temp.path}/invoice_ocr_${stamp}_enhanced.jpg');
    await enhancedFile.writeAsBytes(img.encodeJpg(enhanced, quality: 96), flush: true);
    return [original, enhancedFile];
  }

  int _invoiceOcrTextScore(String text, InvoiceDraft draft) {
    final normalized = InvoiceParser.normalizeDigits(text);
    final persianLetters = RegExp(r'[آ-ی]').allMatches(normalized).length;
    final latinLetters = RegExp(r'[A-Za-z]').allMatches(normalized).length;
    final digits = RegExp(r'\d').allMatches(normalized).length;
    final replacementChars = RegExp(r'[�□]').allMatches(normalized).length;
    final usefulLines = normalized.split(RegExp(r'[\r\n]+'))
        .where((line) => line.trim().length >= 3).length;
    return draft.confidence +
        (draft.lineItems.length.clamp(0, 8).toInt() * 2) +
        (persianLetters.clamp(0, 80).toInt() ~/ 4) +
        (latinLetters.clamp(0, 40).toInt() ~/ 8) +
        (digits.clamp(0, 40).toInt() ~/ 4) +
        (usefulLines.clamp(0, 20).toInt()) -
        (replacementChars * 5);
  }

  Future<void> scanInvoice() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: const Color(0xFF102432),
      builder: (sheetContext) => SafeArea(
        child: Wrap(children: [
          ListTile(
            leading: const Icon(Icons.camera_alt_outlined, color: mint),
            title: const Text('عکس گرفتن با دوربین'),
            onTap: () => Navigator.pop(sheetContext, ImageSource.camera),
          ),
          ListTile(
            leading: const Icon(Icons.photo_library_outlined, color: mint),
            title: const Text('انتخاب عکس از گالری'),
            onTap: () => Navigator.pop(sheetContext, ImageSource.gallery),
          ),
        ]),
      ),
    );
    if (source == null || !mounted) return;
    try {
      final image = await ImagePicker().pickImage(source: source, imageQuality: 100, maxWidth: 3200, maxHeight: 4200);
      if (image == null || !mounted) return;
      // OCR both the original and a rotation-corrected, enlarged,
      // grayscale/high-contrast copy. Receipts vary in layout and lighting.
      final ocrCandidates = <String>[];
      final ocrImages = await _prepareInvoiceOcrImages(File(image.path));
      for (final ocrImage in ocrImages) {
        for (final pageMode in ['6', '4', '11']) {
          try {
            final text = await TesseractOcr.extractText(
              ocrImage.path,
              config: OCRConfig(
                language: 'fas+eng',
                engine: OCREngine.tesseract,
                options: {
                  'tessedit_pageseg_mode': pageMode,
                  'preserve_interword_spaces': '1',
                  'user_defined_dpi': '300',
                },
              ),
            );
            if (text.trim().isNotEmpty) ocrCandidates.add(text);
          } catch (_) {
            // A failed pass should not prevent the remaining OCR attempts.
          }
        }
      }
      // Remove generated OCR copies after all passes have completed.
      for (final file in ocrImages.skip(1)) {
        try { if (await file.exists()) await file.delete(); } catch (_) {}
      }
      String recognizedText = '';
      InvoiceDraft? bestDraft;
      var bestOcrScore = -1;
      for (final candidate in ocrCandidates) {
        final parsed = InvoiceParser.parse(candidate);
        final score = _invoiceOcrTextScore(candidate, parsed);
        if (score > bestOcrScore) {
          recognizedText = candidate;
          bestDraft = parsed;
          bestOcrScore = score;
        }
      }
      final draft = bestDraft ?? InvoiceParser.parse('');
      final titleDraft = TextEditingController(text: draft.suggestedTitle);
      final amountDraft = TextEditingController(text: draft.suggestedTotal?.toString() ?? '');
      final itemTitleDrafts = draft.lineItems.map((item) => TextEditingController(text: item.description)).toList();
      final itemAmountDrafts = draft.lineItems.map((item) => TextEditingController(text: item.amount.toString())).toList();
      try {
        final shouldImport = await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: const Text('بررسی فاکتور اسکن‌شده'),
            content: SizedBox(
              width: double.maxFinite,
              child: SingleChildScrollView(child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: Image.file(File(image.path), height: 150, width: double.infinity, fit: BoxFit.cover),
                  ),
                  const SizedBox(height: 12),
                  TextField(controller: titleDraft, decoration: const InputDecoration(labelText: 'عنوان هزینه')),
                  TextField(controller: amountDraft, keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: draft.currency == InvoiceCurrency.rial
                          ? 'جمع کل (تومان؛ تبدیل‌شده از ریال)'
                          : 'جمع کل (تومان)',
                    )),
                  if (draft.warnings.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    ...draft.warnings.map((warning) => Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text('⚠ $warning',
                        style: const TextStyle(color: Colors.orangeAccent, fontSize: 14)),
                    )),
                  ],
                  Text('اطمینان استخراج: ${draft.confidence}٪',
                    style: const TextStyle(color: Colors.white54, fontSize: 14)),
                  const SizedBox(height: 12),
                  Text('مبالغ پیدا‌شده: ${draft.amountCandidates.isEmpty ? 'موردی پیدا نشد' : draft.amountCandidates.map(money).join('، ')}',
                    style: const TextStyle(color: mint, fontSize: 14)),
                  if (draft.subtotal != null || draft.tax != null || draft.discount != null) ...[
                    const SizedBox(height: 8),
                    const Text('جزئیات مالی تشخیص‌داده‌شده', style: TextStyle(fontWeight: FontWeight.bold)),
                    if (draft.subtotal != null) Text('جمع جزء: ${money(draft.subtotal!)}', style: const TextStyle(color: Colors.white70, fontSize: 14)),
                    if (draft.tax != null) Text('مالیات: ${money(draft.tax!)}', style: const TextStyle(color: Colors.white70, fontSize: 14)),
                    if (draft.discount != null) Text('تخفیف: ${money(draft.discount!)}', style: const TextStyle(color: Colors.white70, fontSize: 14)),
                  ],
                  if (draft.lineItems.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    const Text('اقلام احتمالی شناسایی‌شده', style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 5),
                    ...List.generate(draft.lineItems.length, (index) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('قلم ${index + 1} · تعداد ${draft.lineItems[index].quantity}', style: const TextStyle(color: Colors.white54, fontSize: 14)),
                        TextField(controller: itemTitleDrafts[index], decoration: const InputDecoration(labelText: 'نام کالا یا خدمت')),
                        TextField(controller: itemAmountDrafts[index], keyboardType: TextInputType.number,
                          decoration: const InputDecoration(labelText: 'مبلغ قلم (تومان)')),
                      ]),
                    )),
                  ],
                  const SizedBox(height: 8),
                  const Text('متن خوانده‌شده از فاکتور', style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 5),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(color: Colors.black26, borderRadius: BorderRadius.circular(12)),
                    child: SelectableText(
                      recognizedText.isEmpty ? 'متنی از تصویر تشخیص داده نشد؛ مبلغ را دستی وارد کن.' : recognizedText,
                      style: const TextStyle(fontSize: 14, color: Colors.white70),
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'خواندن متن فارسی و انگلیسی روی گوشی و بدون اینترنت انجام می‌شود؛ کیفیت عکس روی دقت اثر دارد، پس مبلغ و متن را پیش از ثبت بررسی کن.',
                    style: TextStyle(color: Colors.white54, fontSize: 14),
                  ),
                ],
              )),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('لغو')),
              FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('تأیید و ادامه ثبت')),
            ],
          ),
        );
        if (shouldImport == true && mounted) {
          final normalized = InvoiceParser.normalizeDigits(amountDraft.text);
          final amount = int.tryParse(normalized.replaceAll(RegExp(r'[^0-9]'), ''));
          final invoiceSha256 = sha256.convert(await File(image.path).readAsBytes()).toString();
          final duplicate = costs.any((cost) => cost['invoiceSha256'] == invoiceSha256);
          if (duplicate) {
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('این تصویر فاکتور قبلاً در همین دورهمی ثبت شده است.')),
              );
            }
            return;
          }
          final documents = await getApplicationDocumentsDirectory();
          final invoiceDirectory = Directory('${documents.path}/invoices');
          await invoiceDirectory.create(recursive: true);
          final storedImage = await File(image.path).copy(
            '${invoiceDirectory.path}/receipt_${DateTime.now().microsecondsSinceEpoch}.jpg',
          );
          final saved = await addCost(
            initialTitle: titleDraft.text.trim().isEmpty ? 'فاکتور' : titleDraft.text.trim(),
            initialAmount: amount,
            invoiceImagePath: storedImage.path,
            invoiceOcrText: recognizedText,
            invoiceSha256: invoiceSha256,
            invoiceLineItems: List.generate(draft.lineItems.length, (index) {
              final itemAmountText = InvoiceParser.normalizeDigits(itemAmountDrafts[index].text);
              return <String, dynamic>{
                'description': itemTitleDrafts[index].text.trim(),
                'quantity': draft.lineItems[index].quantity,
                'amount': int.tryParse(itemAmountText.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0,
              };
            }).where((item) => (item['description'] as String).isNotEmpty && (item['amount'] as int) > 0).toList(),
          );
          if (!saved && await storedImage.exists()) await storedImage.delete();
        }
      } finally {
        titleDraft.dispose();
        amountDraft.dispose();
        for (final controller in itemTitleDrafts) { controller.dispose(); }
        for (final controller in itemAmountDrafts) { controller.dispose(); }
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('خواندن فاکتور انجام نشد. عکس واضح‌تری بگیر یا اطلاعات را دستی وارد کن.')),
        );
      }
    }
  }

  void _showAppMessage(String message, {bool isError = false}) {
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: isError
              ? const Color(0xFF542D38)
              : const Color(0xFF183D43),
          elevation: 14,
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 18),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          duration: const Duration(seconds: 4),
          content: Row(
            children: [
              Icon(
                isError ? Icons.error_outline_rounded : Icons.info_outline_rounded,
                color: isError ? const Color(0xFFFFA7A7) : mint,
                size: 23,
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Text(
                  message,
                  textAlign: TextAlign.right,
                  style: const TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 15,
                    height: 1.55,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
  }

  Future<void> openAddCostForm() async {
    if (!mounted) return;
    try {
      // تا وقتی دورهمی ساخته نشده، کاربر باید دلیل باز نشدن فرم را واضح ببیند.
      if (activeGathering == null) {
        final shouldCreateGathering = await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: const Row(
              children: [
                Icon(Icons.groups_rounded, color: gold),
                SizedBox(width: 9),
                Expanded(child: Text('اول یک دورهمی بساز')),
              ],
            ),
            content: const Text(
              'برای ثبت هزینه، اول باید یک دورهمی داشته باشی. اسم دورهمی‌ات رو بساز تا بعد اعضا و هزینه‌ها رو ثبت کنیم.',
              textAlign: TextAlign.right,
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 15,
                height: 1.7,
                fontWeight: FontWeight.w600,
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text('فعلاً نه'),
              ),
              FilledButton.icon(
                onPressed: () => Navigator.pop(dialogContext, true),
                icon: const Icon(Icons.add_rounded),
                label: const Text('ساخت دورهمی'),
              ),
            ],
          ),
        );
        if (shouldCreateGathering != true || !mounted) return;
        await createGathering();
        return;
      }

      // اگر دورهمی هست اما عضوی ندارد، مسیر افزودن عضو را پیشنهاد بده.
      if (people.isEmpty) {
        final addFirstMember = await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: const Text('برای ثبت هزینه یک عضو اضافه کن'),
            content: const Text('هزینه باید به نام پرداخت‌کننده و افراد حاضر ثبت شود. اول یک عضو به دورهمی اضافه کنیم؟'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text('فعلاً نه'),
              ),
              FilledButton.icon(
                onPressed: () => Navigator.pop(dialogContext, true),
                icon: const Icon(Icons.person_add_alt_1_rounded),
                label: const Text('افزودن عضو'),
              ),
            ],
          ),
        );
        if (addFirstMember != true || !mounted) return;
        await addPerson();
        if (!mounted || people.isEmpty) return;
      }
      await addCost();
    } catch (error) {
      if (!mounted) return;
      _showAppMessage('فرم ثبت هزینه باز نشد. دوباره امتحان کن.', isError: true);
      debugPrint('openAddCostForm failed: $error');
    }
  }

  Future<bool> addCost({String? initialTitle, int? initialAmount, String? initialPayer, Set<String>? initialParticipants, String? invoiceImagePath, String? invoiceOcrText, String? invoiceSha256, List<Map<String, dynamic>>? invoiceLineItems, bool requireExplicitPayer = false, bool requireExplicitParticipants = false}) async {
    if (people.isEmpty) {
      _showAppMessage('برای ثبت هزینه، اول حداقل یک عضو به این دورهمی اضافه کن.', isError: true);
      return false;
    }
    titleCtrl.text = initialTitle ?? '';
    amountCtrl.text = initialAmount?.toString() ?? '';
    final selectedPayers = <String>{if (people.contains(initialPayer)) initialPayer! else if (!requireExplicitPayer) people.first};
    final selectedParticipants = <String>{
      if (initialParticipants != null && initialParticipants.any(people.contains))
        ...initialParticipants.where(people.contains)
      else if (!requireExplicitParticipants)
        ...people,
    };
    final payerControllers = <String, TextEditingController>{
      for (final person in people) person: TextEditingController(),
    };
    final shareControllers = <String, TextEditingController>{
      for (final person in people) person: TextEditingController(),
    };
    var customShares = false;
    try {
      final saved = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => StatefulBuilder(
          builder: (dialogContext, refresh) => AlertDialog(
            title: const Text('ثبت هزینه'),
            content: SizedBox(
              width: double.maxFinite,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(controller: titleCtrl,
                      decoration: const InputDecoration(labelText: 'عنوان هزینه')),
                    TextField(
                      controller: amountCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'مبلغ کل به تومان'),
                    ),
                    const SizedBox(height: 18),
                    const Text('چه کسانی پرداخت کردند؟',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 6),
                    ...people.map((person) => Column(
                      children: [
                        CheckboxListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          value: selectedPayers.contains(person),
                          title: Text(person),
                          onChanged: (checked) => refresh(() {
                            if (checked == true) {
                              selectedPayers.add(person);
                            } else if (selectedPayers.length > 1) {
                              selectedPayers.remove(person);
                              payerControllers[person]!.clear();
                            }
                          }),
                        ),
                        if (selectedPayers.contains(person))
                          Padding(
                            padding: const EdgeInsets.only(left: 12, bottom: 8),
                            child: TextField(
                              controller: payerControllers[person],
                              keyboardType: TextInputType.number,
                              decoration: InputDecoration(
                                labelText: 'مبلغ پرداختی $person',
                                suffixText: 'تومان',
                              ),
                            ),
                          ),
                      ],
                    )),
                    const Divider(height: 24),
                    const Text('سهم چه کسانی محاسبه بشه؟',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                    ...people.map((person) => CheckboxListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      value: selectedParticipants.contains(person),
                      title: Text(person),
                      onChanged: (checked) => refresh(() {
                        if (checked == true) {
                          selectedParticipants.add(person);
                        } else {
                          selectedParticipants.remove(person);
                          shareControllers[person]!.clear();
                        }
                      }),
                    )),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('تقسیم سهم به‌صورت سفارشی'),
                      subtitle: const Text('خاموش: تقسیم مساوی بین افراد انتخاب‌شده'),
                      value: customShares,
                      onChanged: (value) => refresh(() => customShares = value),
                    ),
                    if (customShares)
                      ...people.where(selectedParticipants.contains).map((person) =>
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: TextField(
                            controller: shareControllers[person],
                            keyboardType: TextInputType.number,
                            decoration: InputDecoration(
                              labelText: 'سهم $person به تومان',
                            ),
                          ),
                        )),
                    const SizedBox(height: 8),
                    const Text(
                      'مجموع پرداخت‌ها و سهم‌ها باید دقیقاً برابر مبلغ کل باشد.',
                      style: TextStyle(color: Colors.white60, fontSize: 14),
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(dialogContext),
                child: const Text('لغو')),
              FilledButton(
                onPressed: () async {
                  final amount = int.tryParse(
                    amountCtrl.text.replaceAll(',', '').replaceAll('٬', '').trim(),
                  );
                  if (titleCtrl.text.trim().isEmpty || amount == null || amount <= 0 ||
                      selectedPayers.isEmpty || selectedParticipants.isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('عنوان، مبلغ و افراد پرداخت‌کننده و شرکت‌کننده رو کامل کن.')),
                    );
                    return;
                  }
                  final paidBy = <String, int>{};
                  if (selectedPayers.length == 1) {
                    paidBy[selectedPayers.first] = amount;
                  } else {
                    for (final person in selectedPayers) {
                      final value = int.tryParse(
                        payerControllers[person]!.text.replaceAll(',', '').trim(),
                      );
                      if (value == null || value < 0) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('مبلغ پرداختی $person رو وارد کن.')),
                        );
                        return;
                      }
                      paidBy[person] = value;
                    }
                  }
                  try {
                    final shares = customShares
                      ? <String, int>{
                          for (final person in selectedParticipants)
                            person: int.parse(
                              shareControllers[person]!.text.replaceAll(',', '').trim(),
                            ),
                        }
                      : ExpenseAllocation.equalSplit(
                          total: amount,
                          paidBy: paidBy,
                          participants: selectedParticipants.toList(),
                        ).shares;
                    final allocation = ExpenseAllocation(
                      total: amount, paidBy: paidBy, shares: shares,
                    );
                    final expense = <String, dynamic>{
                      'title': titleCtrl.text.trim(),
                      'amount': amount,
                      'createdAt': DateTime.now().toIso8601String(),
                      'payer': paidBy.keys.first,
                      'participants': selectedParticipants.toList(),
                      'allocation': allocation.toJson(),
                      if (invoiceImagePath != null) 'invoiceImagePath': invoiceImagePath,
                      if (invoiceOcrText != null) 'invoiceOcrText': invoiceOcrText,
                      if (invoiceSha256 != null) 'invoiceSha256': invoiceSha256,
                      if (invoiceLineItems != null) 'invoiceLineItems': invoiceLineItems,
                    };
                    setState(() => costs.add(expense));
                    await save();
                    Navigator.pop(dialogContext, true);
                  } on FormatException {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('سهم همه افراد رو با عدد معتبر وارد کن.')),
                    );
                  } on ArgumentError catch (error) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(error.message?.toString() ?? 'مجموع مبالغ درست نیست.')),
                    );
                  }
                },
                child: const Text('ثبت هزینه'),
              ),
            ],
          ),
        ),
      );
      return saved == true;
    } finally {
      for (final controller in payerControllers.values) {
        controller.dispose();
      }
      for (final controller in shareControllers.values) {
        controller.dispose();
      }
    }
  }
  Widget _glassNavItem({
    required int index,
    required IconData icon,
    required String label,
    required Color accent,
  }) {
    final selected = tab == index;
    return Expanded(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: () {
            if (tab != index) setState(() => tab = index);
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 260),
            curve: Curves.easeOutCubic,
            transform: Matrix4.translationValues(0, selected ? -8 : 0, 0),
            margin: EdgeInsets.fromLTRB(3, selected ? 1 : 9, 3, selected ? 0 : 2),
            padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 2),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(19),
              gradient: selected
                  ? LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Colors.white.withOpacity(.27),
                        accent.withOpacity(.20),
                        const Color(0xFF102A3B).withOpacity(.82),
                      ],
                    )
                  : LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Colors.white.withOpacity(.12),
                        const Color(0xFF173044).withOpacity(.48),
                        Colors.white.withOpacity(.025),
                      ],
                    ),
              border: Border.all(
                color: selected ? accent.withOpacity(.72) : Colors.white.withOpacity(.16),
                width: selected ? 1.25 : .8,
              ),
              boxShadow: [
                BoxShadow(
                  color: selected ? accent.withOpacity(.28) : Colors.black.withOpacity(.16),
                  blurRadius: selected ? 19 : 10,
                  offset: Offset(0, selected ? 7 : 4),
                ),
                if (selected)
                  BoxShadow(color: Colors.white.withOpacity(.10), blurRadius: 8, offset: const Offset(0, -2)),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 260),
                  width: index == 0 ? (selected ? 45 : 40) : (selected ? 39 : 35),
                  height: index == 0 ? (selected ? 42 : 37) : (selected ? 36 : 33),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(selected ? 13 : 12),
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Colors.white.withOpacity(selected ? .30 : .18),
                        accent.withOpacity(selected ? .25 : .12),
                        const Color(0xFF071724).withOpacity(.60),
                      ],
                    ),
                    border: Border.all(color: accent.withOpacity(selected ? .65 : .30)),
                    boxShadow: [
                      BoxShadow(color: accent.withOpacity(selected ? .24 : .10), blurRadius: selected ? 14 : 8, offset: const Offset(0, 3)),
                      const BoxShadow(color: Colors.black26, blurRadius: 5, offset: Offset(0, 3)),
                    ],
                  ),
                  child: Icon(
                    icon,
                    size: index == 0 ? (selected ? 26 : 23) : (selected ? 23 : 21),
                    color: selected ? Colors.white : Colors.white.withOpacity(.78),
                    shadows: [Shadow(color: accent.withOpacity(.75), blurRadius: selected ? 12 : 6)],
                  ),
                ),
                const SizedBox(height: 4),
                AnimatedDefaultTextStyle(
                  duration: const Duration(milliseconds: 220),
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    color: selected ? Colors.white : Colors.white.withOpacity(.72),
                    fontSize: selected ? 14 : 13,
                    height: 1.25,
                    fontWeight: selected ? FontWeight.w900 : FontWeight.w700,
                    shadows: selected ? [Shadow(color: accent.withOpacity(.65), blurRadius: 9)] : const [],
                  ),
                  child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override Widget build(BuildContext context) {
    // ترتیب صفحات با شناسه تب‌ها ثابت می‌ماند؛ فقط جای آیتم خانه در نوار وسط است.
    final pages = [homePage(), peoplePage(), reportPage(), costsPage(), profilePage()];
    return Scaffold(
      body: Stack(children:[
        Positioned(top:-80,right:-70,child:glow(220,mint)),
        Positioned(bottom:40,left:-90,child:glow(240,gold)),
        SafeArea(child:pages[tab]),
      ]),
      floatingActionButton: tab==3 ? FloatingActionButton.extended(
        onPressed:openAddCostForm,
        backgroundColor:mint,
        foregroundColor:bg,
        icon:const Icon(Icons.add),
        label:const Text('ثبت هزینه'),
      ) : null,
      bottomNavigationBar: ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(25)),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.white.withOpacity(.13),
                  const Color(0xFF102638).withOpacity(.91),
                  const Color(0xFF071522).withOpacity(.97),
                ],
              ),
              border: Border(
                top: BorderSide(color: Colors.white.withOpacity(.24), width: 1),
              ),
              boxShadow: [
                BoxShadow(color: mint.withOpacity(.08), blurRadius: 22, offset: const Offset(0, -7)),
              ],
            ),
            child: SafeArea(
              top: false,
              child: SizedBox(
                height: 78,
                child: Row(
                  children: [
                    _glassNavItem(index:1, icon:Icons.groups_rounded, label:'اعضا', accent:const Color(0xFF8EDFCB)),
                    _glassNavItem(index:2, icon:Icons.pie_chart_rounded, label:'گزارش', accent:const Color(0xFF71D8F4)),
                    _glassNavItem(index:0, icon:Icons.home_rounded, label:'خانه', accent:mint),
                    _glassNavItem(index:3, icon:Icons.receipt_long_rounded, label:'هزینه‌ها', accent:const Color(0xFFD39AFF)),
                    _glassNavItem(index:4, icon:Icons.person_rounded, label:'پروفایل', accent:gold),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
  Widget glow(double size,Color c)=>Container(width:size,height:size,decoration:BoxDecoration(shape:BoxShape.circle,color:c.withOpacity(.12),boxShadow:[BoxShadow(color:c.withOpacity(.24),blurRadius:90,spreadRadius:30)]));
  Widget dashboardAction({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    required Color accent,
  }) => Material(
    color: Colors.transparent,
    child: InkWell(
      borderRadius: BorderRadius.circular(24),
      onTap: onTap,
      child: Ink(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          gradient: LinearGradient(
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
            colors: [accent.withOpacity(.20), const Color(0xFF132B3A).withOpacity(.86), Colors.white.withOpacity(.035)],
          ),
          border: Border.all(color: accent.withOpacity(.30)),
          boxShadow: [
            BoxShadow(color: accent.withOpacity(.08), blurRadius: 24, offset: const Offset(0, 10)),
            const BoxShadow(color: Colors.black26, blurRadius: 18, offset: Offset(0, 8)),
          ],
        ),
        child: Row(children: [
          Container(
            width: 48, height: 48,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(colors: [accent.withOpacity(.34), accent.withOpacity(.08)]),
              border: Border.all(color: accent.withOpacity(.45)),
              boxShadow: [BoxShadow(color: accent.withOpacity(.16), blurRadius: 18)],
            ),
            child: Icon(icon, color: accent, size: 24),
          ),
          const SizedBox(width: 13),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
            const SizedBox(height: 4),
            Text(subtitle, style: const TextStyle(color: Colors.white60, fontSize: 14)),
          ])),
          Icon(Icons.arrow_back_ios_new_rounded, size: 14, color: accent.withOpacity(.85)),
        ]),
      ),
    ),
  );

  Widget categoryTile({required IconData icon, required String title, required String subtitle, required Color accent, required VoidCallback onTap}) => Material(
    color: Colors.transparent,
    child: InkWell(
      borderRadius: BorderRadius.circular(25),
      onTap: onTap,
      child: Ink(
        height: 132,
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(25),
          gradient: LinearGradient(begin: Alignment.topRight, end: Alignment.bottomLeft, colors: [accent.withOpacity(.22), const Color(0xFF132B3A).withOpacity(.92), Colors.white.withOpacity(.035)]),
          border: Border.all(color: accent.withOpacity(.30)),
          boxShadow: [BoxShadow(color: accent.withOpacity(.10), blurRadius: 22, offset: const Offset(0, 9)), const BoxShadow(color: Colors.black26, blurRadius: 16, offset: Offset(0, 8))],
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(width: 48, height: 48, decoration: BoxDecoration(shape: BoxShape.circle, gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [accent.withOpacity(.42), accent.withOpacity(.08)]), border: Border.all(color: accent.withOpacity(.48)), boxShadow: [BoxShadow(color: accent.withOpacity(.18), blurRadius: 18, offset: const Offset(0, 5))]), child: Icon(icon, color: accent, size: 25)),
          const Spacer(),
          Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900)),
          const SizedBox(height: 3),
          Text(subtitle, style: const TextStyle(fontSize: 14, color: Colors.white60)),
        ]),
      ),
    ),
  );

  Widget homePage() => ListView(
    padding: const EdgeInsets.fromLTRB(16, 10, 16, 112),
    children: [
      Row(children: [
        IconButton(tooltip: 'اعلان‌ها', onPressed: () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('فعلاً اعلان جدیدی نداری.'))), icon: const Icon(Icons.notifications_none_rounded, color: Colors.white70, size: 26)),
        const Spacer(),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          mainAxisSize: MainAxisSize.min,
          children: [
            ShaderMask(
              blendMode: BlendMode.srcIn,
              shaderCallback: (bounds) => const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFFFFF2C9), Color(0xFFFFD477), Color(0xFFC58A35)],
              ).createShader(bounds),
              child: const Text(
                'مادرخرج',
                style: TextStyle(
                  fontSize: 29,
                  height: 1.15,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -.7,
                  shadows: [Shadow(color: Color(0x88E7C98A), blurRadius: 15, offset: Offset(0, 3))],
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'تو خوش بگذرون، حسابش با مادرخرج!',
              style: TextStyle(
                color: const Color(0xFFFFDFA0),
                fontSize: 13,
                height: 1.2,
                fontWeight: FontWeight.w900,
                shadows: [Shadow(color: gold.withOpacity(.45), blurRadius: 9)],
              ),
            ),
          ],
        ),
        const SizedBox(width: 12),
        Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: manageGatherings,
            borderRadius: BorderRadius.circular(20),
            child: Container(
              width: 58,
              height: 58,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFFFFE8AD), Color(0xFFE2B85E), Color(0xFF8C571D)],
                ),
                border: Border.all(color: Colors.white.withOpacity(.82), width: 1.5),
                boxShadow: [
                  BoxShadow(color: gold.withOpacity(.38), blurRadius: 25, spreadRadius: 1, offset: const Offset(0, 5)),
                  const BoxShadow(color: Colors.black45, blurRadius: 10, offset: Offset(0, 6)),
                  BoxShadow(color: Colors.white.withOpacity(.24), blurRadius: 5, offset: const Offset(-2, -3)),
                ],
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Positioned(top: 5, right: 7, child: Icon(Icons.auto_awesome_rounded, size: 12, color: Colors.white.withOpacity(.9))),
                  const Icon(Icons.account_balance_wallet_rounded, color: Color(0xFF182B35), size: 34),
                  Positioned(bottom: 8, left: 9, child: Container(width: 8, height: 8, decoration: BoxDecoration(shape: BoxShape.circle, color: const Color(0xFFFFF4D5), boxShadow: [BoxShadow(color: Colors.white.withOpacity(.9), blurRadius: 7)]))),
                ],
              ),
            ),
          ),
        ),
      ]),
      const SizedBox(height: 17),
      glass(child: Row(children: [
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.center, children: [
          const Text('موجودی دورهمی فعلی', style: TextStyle(color: Colors.white70, fontSize: 12)),
          const SizedBox(height: 8),
          Text(money(total), textAlign: TextAlign.center, style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w900, color: Color(0xFFFFE4A9))),
          const SizedBox(height: 3),
          const Text('تومان', style: TextStyle(color: Colors.white70, fontSize: 13)),
        ])),
        Container(width: 1, height: 86, margin: const EdgeInsets.symmetric(horizontal: 10), color: Colors.white.withOpacity(.24)),
        Expanded(child: Column(children: [
          const Text('تعداد اعضا', style: TextStyle(color: Colors.white70, fontSize: 12)),
          const SizedBox(height: 9),
          SizedBox(height: 43, child: Center(child: people.isEmpty
            ? Icon(Icons.groups_rounded, color: mint.withOpacity(.8), size: 34)
            : SizedBox(height: 43, child: Stack(alignment: Alignment.center, children: [
                for (var i = 0; i < (people.length > 4 ? 4 : people.length); i++)
                  Positioned(
                    left: 7.0 + i * 23,
                    child: Container(
                      width: 39, height: 39,
                      decoration: BoxDecoration(shape: BoxShape.circle, gradient: LinearGradient(colors: [ [const Color(0xFF5B7CE2), const Color(0xFF2A9D8F), const Color(0xFFB66BD4), const Color(0xFFDA9853)][i], const Color(0xFF152B40)]), border: Border.all(color: Colors.white70, width: 1.4)),
                      alignment: Alignment.center,
                      child: Text(people[i].characters.first, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14)),
                    ),
                  ),
              ])))),
          const SizedBox(height: 5),
          Text('${people.length} نفر', style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900)),
        ])),
      ])),
      const SizedBox(height: 19),
      Row(children: [const Expanded(child: Text('دسترسی سریع', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900))), Text(activeGathering?.title ?? 'دورهمی من', style: const TextStyle(color: mint, fontSize: 13))]),
      const SizedBox(height: 11),
      SizedBox(height: 116, child: ListView(scrollDirection: Axis.horizontal, children: [
        _quickTile(Icons.add_circle_outline_rounded, 'ثبت هزینه', const Color(0xFF43E0B0), openAddCostForm),
        _quickTile(Icons.document_scanner_rounded, 'اسکن فاکتور', const Color(0xFFD58BFF), scanInvoice),
        _quickTile(Icons.calculate_rounded, 'تقسیم هزینه', const Color(0xFF39C8FF), openAddCostForm),
        _quickTile(Icons.handshake_rounded, 'تسویه حساب', const Color(0xFFFFC36F), addSettlement),
        _quickTile(Icons.bar_chart_rounded, 'گزارش‌ها', const Color(0xFF9D9BFF), () => setState(() => tab = 2)),
      ])),
      const SizedBox(height: 15),
      Material(color: Colors.transparent, child: InkWell(
        borderRadius: BorderRadius.circular(30),
        onTap: voiceExpenseAssistant,
        child: Ink(
          padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 15),
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(30), gradient: const LinearGradient(begin: Alignment.centerRight, end: Alignment.centerLeft, colors: [Color(0xD914344E), Color(0xD90A2336), Color(0xD91A3150)]), border: Border.all(color: const Color(0xFF70DFFF).withOpacity(.48), width: 1.3), boxShadow: [BoxShadow(color: const Color(0xFF29BFEF).withOpacity(.16), blurRadius: 27, spreadRadius: -3), const BoxShadow(color: Colors.black38, blurRadius: 18, offset: Offset(0, 9))]),
          child: Row(children: [
            Container(width: 57, height: 57, decoration: BoxDecoration(shape: BoxShape.circle, gradient: const LinearGradient(colors: [Color(0xFF5BE7FF), Color(0xFF294DDB)]), border: Border.all(color: Colors.white70, width: 1.4), boxShadow: [BoxShadow(color: const Color(0xFF35CFFF).withOpacity(.45), blurRadius: 24)]), child: const Icon(Icons.mic_rounded, color: Colors.white, size: 31)),
            const SizedBox(width: 13),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              const Text('دستیار صوتی هوشمند', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
              const SizedBox(height: 4),
              const Text('صحبت کن، ثبت می‌کنیم...', style: TextStyle(color: Colors.white70, fontSize: 13)),
              const SizedBox(height: 7),
              Row(mainAxisAlignment: MainAxisAlignment.end, children: List.generate(17, (i) => Container(margin: const EdgeInsets.symmetric(horizontal: 1.5), width: 3, height: [7,13,20,11,27,17,10,23,15,28,12,19,8,16,24,10,6][i].toDouble(), decoration: BoxDecoration(color: const Color(0xFF68DFFF).withOpacity(.9), borderRadius: BorderRadius.circular(5))))),
            ])),
            const Icon(Icons.chevron_right_rounded, color: Color(0xFF7EDFFF), size: 28),
          ]),
        ),
      )),
      const SizedBox(height: 17),
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(flex: 4, child: glass(padding: const EdgeInsets.all(11), child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Row(children: [
            const Expanded(child: Text('خلاصه این ماه', textAlign: TextAlign.right, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w900))),
            Icon(Icons.trending_up_rounded, color: mint, size: 19),
          ]),
          const SizedBox(height: 12),
          Center(child: SizedBox(width: 82, height: 82, child: Stack(alignment: Alignment.center, children: [
            SizedBox(width: 82, height: 82, child: CircularProgressIndicator(
              value: monthExpenseRatio,
              strokeWidth: 10,
              strokeCap: StrokeCap.round,
              backgroundColor: Colors.white12,
              valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF41D7A5)),
            )),
            Container(width: 58, height: 58, decoration: const BoxDecoration(shape: BoxShape.circle, color: Color(0xFF102A3A))),
            Text('${(monthExpenseRatio * 100).round()}%', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: Colors.white)),
          ]))),
          const SizedBox(height: 12),
          const Text('هزینه‌های این ماه', style: TextStyle(color: Colors.white70, fontSize: 12)),
          const SizedBox(height: 3),
          FittedBox(fit: BoxFit.scaleDown, child: Text(money(thisMonthTotal), style: const TextStyle(color: Color(0xFF78E6D1), fontSize: 16, fontWeight: FontWeight.w900))),
          const SizedBox(height: 9),
          const Divider(height: 10),
          Row(children: [Icon(Icons.receipt_long_rounded, color: gold, size: 15), const SizedBox(width: 4), Expanded(child: Text('${costs.length} هزینه ثبت‌شده', style: const TextStyle(fontSize: 13, color: Colors.white70), textAlign: TextAlign.right))]),
          const SizedBox(height: 5),
          Row(children: [Icon(Icons.groups_rounded, color: mint, size: 15), const SizedBox(width: 4), Expanded(child: Text('${people.length} عضو', style: const TextStyle(fontSize: 13, color: Colors.white70), textAlign: TextAlign.right))]),
        ]))),
        const SizedBox(width: 9),
        Expanded(flex: 6, child: glass(padding: const EdgeInsets.all(10), child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Row(children: [
            const Expanded(child: Text('هزینه‌های اخیر', textAlign: TextAlign.right, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900))),
            Icon(Icons.access_time_rounded, color: Colors.white70, size: 18),
          ]),
          const SizedBox(height: 9),
          if (costs.isEmpty)
            const Padding(padding: EdgeInsets.symmetric(vertical: 24), child: Text('هنوز هزینه‌ای ثبت نشده', style: TextStyle(color: Colors.white60, fontSize: 12)))
          else
            ...costs.reversed.take(3).map((e) => _compactCostTile(e)),
          const SizedBox(height: 3),
          Align(alignment: Alignment.centerRight, child: TextButton(
            onPressed: () => setState(() => tab = 3),
            style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2), minimumSize: Size.zero, tapTargetSize: MaterialTapTargetSize.shrinkWrap),
            child: const Text('مشاهده همه', style: TextStyle(fontSize: 12)),
          )),
        ]))),
      ]),
    ],
  );

  Widget _compactCostTile(Map<String, dynamic> e) => Material(color: Colors.transparent, child: InkWell(onTap: () => setState(() => tab = 3), borderRadius: BorderRadius.circular(15), child: Container(
    margin: const EdgeInsets.only(bottom: 6),
    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 8),
    decoration: BoxDecoration(
      color: Colors.white.withOpacity(.045),
      borderRadius: BorderRadius.circular(15),
      border: Border.all(color: Colors.white.withOpacity(.12)),
    ),
    child: Row(children: [
      const Icon(Icons.chevron_left_rounded, color: Colors.white54, size: 16),
      const SizedBox(width: 3),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
        Text(e['title']?.toString() ?? 'هزینه', maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.right, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
        Text('توسط ${e['payer'] ?? '—'}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, color: Colors.white60)),
        Text(money((e['amount'] as num?)?.toInt() ?? 0), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, color: Color(0xFF76E5C5), fontWeight: FontWeight.w900)),
      ])),
    ]),
  )));

  Widget _quickTile(IconData icon, String title, Color accent, VoidCallback onTap) => Padding(
    padding: const EdgeInsets.only(left: 9),
    child: Material(color: Colors.transparent, child: InkWell(
      borderRadius: BorderRadius.circular(23), onTap: onTap,
      child: Ink(width: 105, padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 12), decoration: BoxDecoration(borderRadius: BorderRadius.circular(23), gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [accent.withOpacity(.30), const Color(0xFF142A3C).withOpacity(.96), Colors.white.withOpacity(.035)]), border: Border.all(color: accent.withOpacity(.55), width: 1.2), boxShadow: [BoxShadow(color: accent.withOpacity(.19), blurRadius: 19, offset: const Offset(0, 7)), const BoxShadow(color: Colors.black38, blurRadius: 12, offset: Offset(0, 6))]), child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Icon(icon, size: 33, color: accent, shadows: [Shadow(color: accent.withOpacity(.65), blurRadius: 15)]),
        const SizedBox(height: 8),
        Text(title, maxLines: 1, textAlign: TextAlign.center, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900)),
      ])),
    )),
  );

  Widget _heroMetric(IconData icon, String value, String label) => Row(children: [
    Icon(icon, color: const Color(0xFFC2F4E3), size: 17),
    const SizedBox(width: 7),
    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Colors.white)),
      Text(label, style: const TextStyle(fontSize: 13, color: Colors.white60)),
    ])),
  ]);

  Widget _innerPageHeader(String title, String subtitle, Color accent) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Row(children: [
        const Spacer(),
        Column(crossAxisAlignment: CrossAxisAlignment.end, mainAxisSize: MainAxisSize.min, children: [
          ShaderMask(
            blendMode: BlendMode.srcIn,
            shaderCallback: (bounds) => const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFFFFF2C9), Color(0xFFFFD477), Color(0xFFC58A35)],
            ).createShader(bounds),
            child: const Text('مادرخرج', style: TextStyle(fontSize: 29, height: 1.15, fontWeight: FontWeight.w900, letterSpacing: -.7)),
          ),
          const SizedBox(height: 4),
          const Text('تو خوش بگذرون، حسابش با مادرخرج!', style: TextStyle(
            color: Color(0xFFFFDFA0), fontSize: 13, height: 1.2, fontWeight: FontWeight.w900,
          )),
        ]),
        const SizedBox(width: 12),
        Container(
          width: 58, height: 58,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
              colors: [Color(0xFFFFE8AD), Color(0xFFE2B85E), Color(0xFF8C571D)]),
            border: Border.all(color: Colors.white70, width: 1.5),
            boxShadow: [BoxShadow(color: gold.withOpacity(.32), blurRadius: 22, offset: const Offset(0, 5)),
              const BoxShadow(color: Colors.black38, blurRadius: 9, offset: Offset(0, 5))],
          ),
          child: const Icon(Icons.account_balance_wallet_rounded, color: Color(0xFF182B35), size: 34),
        ),
      ]),
      const SizedBox(height: 18),
      glass(padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 15), child: Row(children: [
        Container(width: 42, height: 42, decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          gradient: LinearGradient(colors: [accent.withOpacity(.30), accent.withOpacity(.08)]),
          border: Border.all(color: accent.withOpacity(.45)),
          boxShadow: [BoxShadow(color: accent.withOpacity(.13), blurRadius: 15)],
        ), child: Icon(
          title == 'اعضای دورهمی' ? Icons.groups_rounded :
          title == 'هزینه‌ها' ? Icons.receipt_long_rounded :
          Icons.analytics_rounded, color: accent, size: 23,
        )),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text(title, textAlign: TextAlign.right, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, height: 1.3)),
          const SizedBox(height: 3),
          Text(subtitle, textAlign: TextAlign.right, style: const TextStyle(fontSize: 14, height: 1.5, color: Colors.white70)),
        ])),
      ])),
      const SizedBox(height: 15),
    ],
  );

  Widget peoplePage() => ListView(
    padding: const EdgeInsets.fromLTRB(16, 10, 16, 112),
    children: [
      _innerPageHeader('اعضای دورهمی', 'مدیریت افراد و اعضای دورهمی فعال', mint),
      Row(children: [
        const Spacer(),
        FilledButton.icon(
          onPressed: addPerson,
          icon: const Icon(Icons.add),
          label: const Text('افزودن عضو'),
        ),
      ]),
      const SizedBox(height: 12),
      if (people.isEmpty) glass(child: const Text('هنوز کسی اضافه نشده.')),
      ...people.map((person) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: glass(child: Row(children: [
          CircleAvatar(
            backgroundColor: mint.withOpacity(.18),
            child: Text(person.characters.first,
              style: const TextStyle(color: mint)),
          ),
          const SizedBox(width: 12),
          Expanded(child: Text(person)),
          IconButton(
            tooltip: _hasFinancialHistory(person)
                ? 'به دلیل وجود سابقه مالی قابل حذف نیست'
                : 'حذف عضو',
            onPressed: () => removePerson(person),
            icon: Icon(
              Icons.delete_outline,
              color: _hasFinancialHistory(person)
                  ? Colors.white30
                  : Colors.white70,
            ),
          ),
        ])),
      )),
    ],
  );
  Widget costsPage()=>ListView(padding:const EdgeInsets.fromLTRB(16,10,16,112),children:[
    _innerPageHeader('هزینه‌ها','همه پرداخت‌ها و فاکتورهای دورهمی',const Color(0xFFD39AFF)),
    Row(children:[const Spacer(),FilledButton.icon(onPressed:scanInvoice,icon:const Icon(Icons.document_scanner_outlined),label:const Text('اسکن فاکتور'))]),
    const SizedBox(height:12),
    if(costs.isEmpty)glass(child:const Text('هنوز هزینه‌ای وجود ندارد.')),
    ...costs.reversed.map(costTile)
  ]);
  Widget costTile(Map<String,dynamic> e)=>Padding(padding:const EdgeInsets.only(bottom:8),child:glass(child:Row(children:[Icon(e['invoiceImagePath'] is String ? Icons.document_scanner_outlined : Icons.receipt_long,color:mint,size:25),const SizedBox(width:12),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(e['title'],style:const TextStyle(fontWeight:FontWeight.bold)),Text('پرداخت‌کننده: ${e['payer']}',style:const TextStyle(color:Colors.white60,fontSize: 14))])),Text(money(e['amount']),style:const TextStyle(color:mint,fontWeight:FontWeight.bold))])));
  Map<String, int> _calculateBalances() {
    final paid = <String, int>{for (final p in people) p: 0};
    final shares = <String, int>{for (final p in people) p: 0};
    for (final cost in costs) {
      final allocationData = cost['allocation'];
      if (allocationData is Map) {
        final allocation = ExpenseAllocation.fromJson(
          Map<String, dynamic>.from(allocationData),
        );
        for (final entry in allocation.paidBy.entries) {
          paid[entry.key] = (paid[entry.key] ?? 0) + entry.value;
        }
        for (final entry in allocation.shares.entries) {
          shares[entry.key] = (shares[entry.key] ?? 0) + entry.value;
        }
        continue;
      }

      // Backward compatibility for expenses saved before custom allocations.
      final amount = cost['amount'] as int;
      final payer = cost['payer'] as String;
      paid[payer] = (paid[payer] ?? 0) + amount;
      final savedParticipants = cost['participants'];
      final participants = savedParticipants is List
          ? savedParticipants.cast<String>().where(people.contains).toList()
          : List<String>.from(people);
      if (participants.isEmpty) continue;
      final base = amount ~/ participants.length;
      var remainder = amount % participants.length;
      for (final person in participants) {
        final share = base + (remainder > 0 ? 1 : 0);
        if (remainder > 0) remainder--;
        shares[person] = (shares[person] ?? 0) + share;
      }
    }
    final balances = SettlementEngine.balances(paidByPerson: paid, shareByPerson: shares);
    for (final raw in settlements) {
      final record = SettlementRecord.fromJson(raw);
      if (!people.contains(record.fromPerson) || !people.contains(record.toPerson)) {
        throw ArgumentError('تسویه به عضوی خارج از این دورهمی اشاره می‌کند.');
      }
      balances[record.fromPerson] = (balances[record.fromPerson] ?? 0) + record.amount;
      balances[record.toPerson] = (balances[record.toPerson] ?? 0) - record.amount;
    }
    final net = balances.values.fold<int>(0, (sum, value) => sum + value);
    if (net != 0) throw ArgumentError('تاریخچه تسویه‌ها با دفتر مالی هم‌خوانی ندارد.');
    return balances;
  }
  Future<void> addSettlement() async {
    late Map<String, int> balances;
    late List<SettlementTransfer> suggestions;
    try {
      balances = _calculateBalances();
      suggestions = SettlementEngine.suggestTransfers(balances);
    } catch (error) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('اول باید اطلاعات هزینه‌ها و سهم‌ها درست و کامل باشه.')),
      );
      return;
    }
    if (suggestions.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('در حال حاضر بدهی باز برای تسویه وجود نداره.')),
      );
      return;
    }
    var from = suggestions.first.from;
    var to = suggestions.first.to;
    final amountCtrl = TextEditingController(text: suggestions.first.amount.toString());
    final noteCtrl = TextEditingController();
    try {
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => StatefulBuilder(
          builder: (dialogContext, refresh) => AlertDialog(
            title: const Text('ثبت پرداخت واقعی'),
            content: SingleChildScrollView(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                DropdownButtonFormField<String>(
                  value: from,
                  decoration: const InputDecoration(labelText: 'پرداخت‌کننده'),
                  items: balances.entries.where((e) => e.value < 0).map((e) =>
                    DropdownMenuItem(value: e.key, child: Text(e.key))).toList(),
                  onChanged: (value) => refresh(() { if (value != null) from = value; }),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  value: to,
                  decoration: const InputDecoration(labelText: 'دریافت‌کننده'),
                  items: balances.entries.where((e) => e.value > 0).map((e) =>
                    DropdownMenuItem(value: e.key, child: Text(e.key))).toList(),
                  onChanged: (value) => refresh(() { if (value != null) to = value; }),
                ),
                TextField(
                  controller: amountCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'مبلغ پرداخت‌شده (تومان)'),
                ),
                TextField(controller: noteCtrl, decoration: const InputDecoration(labelText: 'یادداشت (اختیاری)')),
                const SizedBox(height: 8),
                const Text('پرداخت جزئی هم قابل ثبت است؛ مبلغ نباید از بدهی باز بیشتر باشد.',
                  style: TextStyle(color: Colors.white60, fontSize: 14)),
              ]),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('لغو')),
              FilledButton(
                onPressed: () async {
                  final amount = int.tryParse(amountCtrl.text.replaceAll(',', '').replaceAll('٬', '').trim());
                  final debtorBalance = balances[from] ?? 0;
                  final creditorBalance = balances[to] ?? 0;
                  final maxAllowed = (-debtorBalance) < creditorBalance ? -debtorBalance : creditorBalance;
                  if (from == to || debtorBalance >= 0 || creditorBalance <= 0 ||
                      amount == null || amount <= 0 || amount > maxAllowed) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('مبلغ باید بیشتر از صفر و حداکثر ${money(maxAllowed > 0 ? maxAllowed : 0)} باشد.')),
                    );
                    return;
                  }
                  final record = SettlementRecord(
                    id: DateTime.now().microsecondsSinceEpoch.toString(),
                    fromPerson: from,
                    toPerson: to,
                    amount: amount,
                    createdAt: DateTime.now(),
                    note: noteCtrl.text.trim(),
                  );
                  setState(() => settlements.add(record.toJson()));
                  await save();
                  if (dialogContext.mounted) Navigator.pop(dialogContext);
                },
                child: const Text('ثبت پرداخت'),
              ),
            ],
          ),
        ),
      );
    } finally {
      amountCtrl.dispose();
      noteCtrl.dispose();
    }
  }

  Widget settlementHistory() {
    if (settlements.isEmpty) return const SizedBox.shrink();
    return glass(child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('تاریخچه پرداخت‌های ثبت‌شده', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        ...settlements.reversed.map((raw) {
          final item = SettlementRecord.fromJson(raw);
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(children: [
              const Icon(Icons.check_circle_outline, color: mint, size: 20),
              const SizedBox(width: 8),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${item.fromPerson} ← ${item.toPerson}'),
                if (item.note.isNotEmpty) Text(item.note, style: const TextStyle(color: Colors.white54, fontSize: 14)),
                Text('${item.createdAt.toLocal()}'.split('.').first, style: const TextStyle(color: Colors.white38, fontSize: 14)),
              ])),
              Text(money(item.amount), style: const TextStyle(color: mint, fontWeight: FontWeight.bold)),
            ]),
          );
        }),
      ],
    ));
  }

  Widget settlementCard() {
    if (people.isEmpty || costs.isEmpty) {
      return glass(child: const Text('برای محاسبه تسویه، اول اعضا و هزینه‌ها رو ثبت کن.'));
    }
    try {
      final balances = _calculateBalances();
      final transfers = SettlementEngine.suggestTransfers(balances);
      final active = balances.entries.where((e) => e.value != 0).toList()
        ..sort((a, b) => b.value.compareTo(a.value));
      return glass(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('تسویه پیشنهادی', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        const SizedBox(height: 6),
        const Text('محاسبه بر اساس تقسیم مساوی بین اعضای ثبت‌شده برای هر هزینه',
          style: TextStyle(color: Colors.white60, fontSize: 14)),
        const Divider(height: 22),
        if (active.isEmpty)
          const Text('همه حساب‌ها صافه؛ هیچ بدهی‌ای باقی نمونده!', style: TextStyle(color: mint))
        else ...active.map((entry) => Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(children: [
            Expanded(child: Text(entry.key)),
            Text(entry.value > 0 ? 'طلبکار' : 'بدهکار',
              style: TextStyle(color: entry.value > 0 ? mint : gold)),
            const SizedBox(width: 10),
            Text(money(entry.value.abs()), style: const TextStyle(fontWeight: FontWeight.bold)),
          ]),
        )),
        if (transfers.isNotEmpty) ...[
          const Divider(height: 22),
          const Text('چه کسی به چه کسی پرداخت کند؟', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          ...transfers.map((t) => Padding(
            padding: const EdgeInsets.only(bottom: 7),
            child: Row(children: [
              Expanded(child: Text('${t.from}  ←  ${t.to}')),
              Text(money(t.amount), style: const TextStyle(color: mint, fontWeight: FontWeight.bold)),
            ]),
          )),
          const SizedBox(height: 8),
          Align(alignment: Alignment.centerRight, child: FilledButton.icon(
            onPressed: addSettlement,
            icon: const Icon(Icons.payments_outlined),
            label: const Text('ثبت پرداخت انجام‌شده'),
          )),
        ],
      ]));
    } catch (e) {
      return glass(child: Text('برای محاسبه تسویه، اطلاعات پرداخت و سهم‌ها باید با هم برابر باشند.\n$e'));
    }
  }

  Widget profilePage() => ListView(
    padding: const EdgeInsets.fromLTRB(16, 10, 16, 112),
    children: [
      // هدر پروفایل با همان هویت بصری صفحه خانه
      Row(children: [
        const Spacer(),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          mainAxisSize: MainAxisSize.min,
          children: [
            ShaderMask(
              blendMode: BlendMode.srcIn,
              shaderCallback: (bounds) => const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFFFFF2C9), Color(0xFFFFD477), Color(0xFFC58A35)],
              ).createShader(bounds),
              child: const Text(
                'مادرخرج',
                style: TextStyle(
                  fontSize: 29,
                  height: 1.15,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -.7,
                  shadows: [Shadow(color: Color(0x88E7C98A), blurRadius: 15, offset: Offset(0, 3))],
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'تو خوش بگذرون، حسابش با مادرخرج!',
              style: TextStyle(
                color: const Color(0xFFFFDFA0),
                fontSize: 13,
                height: 1.2,
                fontWeight: FontWeight.w900,
                shadows: [Shadow(color: gold.withOpacity(.45), blurRadius: 9)],
              ),
            ),
          ],
        ),
        const SizedBox(width: 12),
        Container(
          width: 58,
          height: 58,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFFFFE8AD), Color(0xFFE2B85E), Color(0xFF8C571D)],
            ),
            border: Border.all(color: Colors.white70, width: 1.5),
            boxShadow: [
              BoxShadow(color: gold.withOpacity(.38), blurRadius: 25, spreadRadius: 1, offset: Offset(0, 5)),
              const BoxShadow(color: Colors.black45, blurRadius: 10, offset: Offset(0, 6)),
            ],
          ),
          child: const Icon(Icons.account_balance_wallet_rounded, color: Color(0xFF182B35), size: 34),
        ),
      ]),
      const SizedBox(height: 17),
      glass(child: Column(children: [
        Container(width: 78, height: 78, decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: const LinearGradient(colors: [Color(0xFFFFD98B), Color(0xFF9C641E)]),
          border: Border.all(color: Colors.white70, width: 1.5),
          boxShadow: [BoxShadow(color: gold.withOpacity(.25), blurRadius: 24)],
        ), child: const Icon(Icons.account_balance_wallet_rounded, color: Color(0xFF17202B), size: 38)),
        const SizedBox(height: 12),
        const Text('مادرخرج', style: TextStyle(fontSize: 23, height: 1.2, fontWeight: FontWeight.w900)),
        const SizedBox(height: 4),
        const Text('مدیریت دورهمی‌ها و حساب‌وکتاب', style: TextStyle(color: Colors.white70, fontSize: 15, height: 1.5)),
        const SizedBox(height: 12),
        Text(activeGathering?.title ?? 'دورهمی من', style: const TextStyle(color: mint, fontWeight: FontWeight.w800, fontSize: 16)),
      ])),
      const SizedBox(height: 18),
      const Text('مدیریت برنامه', textAlign: TextAlign.right, style: TextStyle(fontSize: 21, height: 1.3, fontWeight: FontWeight.w900)),
      const SizedBox(height: 9),
      _profileAction(Icons.groups_rounded, 'مدیریت دورهمی‌ها', 'ساخت، جابه‌جایی و بایگانی دورهمی‌ها', manageGatherings, mint),
      _profileAction(Icons.document_scanner_rounded, 'اسکن فاکتور', 'ثبت از دوربین یا گالری با تشخیص متن', scanInvoice, const Color(0xFFD58BFF)),
      _profileAction(Icons.mic_rounded, 'دستیار صوتی', 'ثبت هزینه با گفتار و تأیید نهایی', voiceExpenseAssistant, const Color(0xFF62DFFF)),
      _profileAction(Icons.person_add_alt_1_rounded, 'افزودن عضو', 'اضافه‌کردن افراد به دورهمی فعال', addPerson, gold),
      const SizedBox(height: 18),
      const Text('حریم خصوصی و ذخیره‌سازی', textAlign: TextAlign.right, style: TextStyle(fontSize: 21, height: 1.3, fontWeight: FontWeight.w900)),
      const SizedBox(height: 9),
      glass(child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Icon(Icons.phonelink_lock_rounded, color: mint, size: 24),
        const SizedBox(width: 10),
        const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text('ذخیره‌سازی محلی و آفلاین', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
          SizedBox(height: 5),
          Text('اطلاعات دورهمی‌ها روی همین دستگاه ذخیره می‌شوند. ساخت حساب و واردکردن شماره تلفن برای استفاده از امکانات اصلی لازم نیست.', textAlign: TextAlign.right, style: TextStyle(color: Colors.white70, fontSize: 14, height: 1.7)),
        ])),
      ])),
      const SizedBox(height: 18),
      Center(child: Text('مادرخرج · نسخه آزمایشی', style: TextStyle(color: Colors.white.withOpacity(.5), fontSize: 14))),
    ],
  );

  Widget _profileAction(IconData icon, String title, String subtitle, VoidCallback action, Color accent) =>
    Padding(padding: const EdgeInsets.only(bottom: 8), child: Material(
      color: Colors.transparent,
      child: InkWell(borderRadius: BorderRadius.circular(22), onTap: action, child: glass(padding: const EdgeInsets.all(15), child: Row(children: [
        const Icon(Icons.chevron_left_rounded, color: Colors.white54),
        const Spacer(),
        Expanded(flex: 5, child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 17, height: 1.35)),
          const SizedBox(height: 3),
          Text(subtitle, textAlign: TextAlign.right, style: const TextStyle(color: Colors.white70, fontSize: 15, height: 1.55)),
        ])),
        const SizedBox(width: 11),
        Container(width: 40, height: 40, decoration: BoxDecoration(color: accent.withOpacity(.13), borderRadius: BorderRadius.circular(14), border: Border.all(color: accent.withOpacity(.35))), child: Icon(icon, color: accent, size: 21)),
      ]))),
    ));

  Widget reportPage()=>ListView(padding:const EdgeInsets.fromLTRB(16,10,16,112),children:[
    _innerPageHeader('گزارش و تسویه','خلاصه پرداخت‌ها و وضعیت حساب اعضا',const Color(0xFF71D8F4)),
    glass(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13), child: Text(
      activeGathering?.title ?? 'دورهمی من',
      textAlign: TextAlign.right,
      style: const TextStyle(color: mint, fontSize: 15, fontWeight: FontWeight.w800),
    )),
    const SizedBox(height:14),
    glass(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      const Text('جمع کل پرداخت‌ها'),const SizedBox(height:8),
      Text(money(total),style:const TextStyle(color:mint,fontSize:26,fontWeight:FontWeight.bold)),
      const Divider(height:24),Text('تعداد اعضا: ${people.length}'),Text('تعداد هزینه‌ها: ${costs.length}')
    ])),
    const SizedBox(height:14),
    settlementCard(),
    const SizedBox(height: 12),
    settlementHistory(),
  ]);
}
