import 'dart:ui';
import 'package:flutter/material.dart';
import 'data/local_store.dart';
import 'domain/settlement_engine.dart';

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
    theme: ThemeData(useMaterial3: true, brightness: Brightness.dark,
      scaffoldBackgroundColor: bg,
      colorScheme: ColorScheme.fromSeed(seedColor: mint, brightness: Brightness.dark)),
    home: const Home(),
  );
}

class Home extends StatefulWidget {
  const Home({super.key});
  @override State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  final people = <String>[];
  final costs = <Map<String,dynamic>>[];
  final localStore = LocalStore();
  final personCtrl = TextEditingController();
  final titleCtrl = TextEditingController();
  final amountCtrl = TextEditingController();
  int tab = 0;
  int get total => costs.fold(0, (s,e) => s + (e['amount'] as int));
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
    return costs.any((cost) {
      if (cost['payer'] == person) return true;
      final participants = cost['participants'];
      return participants is List && participants.contains(person);
    });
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
    setState(() => people.remove(person));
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
      await localStore.save(people: people, costs: costs);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('ذخیره اطلاعات انجام نشد؛ فضای گوشی را بررسی کن.')),
        );
      }
    }
  }
  Widget glass({required Widget child, EdgeInsets padding = const EdgeInsets.all(16)}) =>
    ClipRRect(borderRadius: BorderRadius.circular(24), child: BackdropFilter(
      filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
      child: Container(padding:padding, decoration: BoxDecoration(
        color: Colors.white.withOpacity(.075),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withOpacity(.15))), child: child)));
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
    setState(() => people.add(name));
    save();
    Navigator.pop(dialogContext);
  }
  Future<void> addCost() async {
    titleCtrl.clear(); amountCtrl.clear();
    String? payer = people.isEmpty ? null : people.first;
    await showDialog(context:context,builder:(c)=>StatefulBuilder(builder:(c,refresh)=>AlertDialog(title:const Text('ثبت هزینه'),content:Column(mainAxisSize:MainAxisSize.min,children:[TextField(controller:titleCtrl,decoration:const InputDecoration(labelText:'عنوان هزینه')),TextField(controller:amountCtrl,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'مبلغ به تومان')),const SizedBox(height:8),DropdownButtonFormField<String>(value:payer,items:people.map((p)=>DropdownMenuItem(value:p,child:Text(p))).toList(),onChanged:(v)=>refresh(()=>payer=v),decoration:const InputDecoration(labelText:'پرداخت‌کننده'))]),actions:[TextButton(onPressed:()=>Navigator.pop(c),child:const Text('لغو')),FilledButton(onPressed:(){final a=int.tryParse(amountCtrl.text.replaceAll(',',''));if(titleCtrl.text.trim().isNotEmpty&&a!=null&&a>0&&payer!=null){setState(()=>costs.add({'title':titleCtrl.text.trim(),'amount':a,'payer':payer,'participants':List<String>.from(people)}));save();}Navigator.pop(c);},child:const Text('ثبت'))])));
  }
  @override Widget build(BuildContext context) {
    final pages = [homePage(), peoplePage(), costsPage(), reportPage()];
    return Scaffold(
      appBar: AppBar(title:const Text('مادر خرج',style:TextStyle(fontWeight:FontWeight.w800)),centerTitle:false,actions:[IconButton(onPressed:addPerson,icon:const Icon(Icons.person_add_alt_1))]),
      body: Stack(children:[Positioned(top:-80,right:-70,child:glow(220,mint)),Positioned(bottom:40,left:-90,child:glow(240,gold)),SafeArea(child:pages[tab])]),
      floatingActionButton: tab==0||tab==2 ? FloatingActionButton.extended(onPressed:tab==0?addCost:addCost,backgroundColor:mint,foregroundColor:bg,icon:const Icon(Icons.add),label:const Text('ثبت هزینه')) : null,
      bottomNavigationBar: NavigationBar(backgroundColor:const Color(0xFF0C1C28),selectedIndex:tab,onDestinationSelected:(v)=>setState(()=>tab=v),destinations:const [
        NavigationDestination(icon:Icon(Icons.grid_view_rounded),label:'خانه'),
        NavigationDestination(icon:Icon(Icons.groups_rounded),label:'اعضا'),
        NavigationDestination(icon:Icon(Icons.receipt_long_rounded),label:'هزینه‌ها'),
        NavigationDestination(icon:Icon(Icons.pie_chart_rounded),label:'گزارش')]),
    );
  }
  Widget glow(double size,Color c)=>Container(width:size,height:size,decoration:BoxDecoration(shape:BoxShape.circle,color:c.withOpacity(.12),boxShadow:[BoxShadow(color:c.withOpacity(.24),blurRadius:90,spreadRadius:30)]));
  Widget homePage()=>ListView(padding:const EdgeInsets.all(18),children:[
    const SizedBox(height:12),Text('تو خوش بگذرون،',style:TextStyle(fontSize:26,fontWeight:FontWeight.w800)),const Text('حسابش با مادر خرج!',style:TextStyle(fontSize:22,color:mint,fontWeight:FontWeight.w800)),
    const SizedBox(height:20),glass(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[const Text('مجموع هزینه‌ها',style:TextStyle(color:Colors.white70)),const SizedBox(height:8),Text(money(total),style:const TextStyle(fontSize:27,fontWeight:FontWeight.bold,color:mint)),const SizedBox(height:12),Row(children:[Expanded(child:Text('${people.length} نفر',style:const TextStyle(color:Colors.white70))),Expanded(child:Text('${costs.length} هزینه',style:const TextStyle(color:Colors.white70)))])])),
    const SizedBox(height:16),glass(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[const Text('شروع سریع',style:TextStyle(fontWeight:FontWeight.bold,fontSize:17)),const SizedBox(height:12),Row(children:[Expanded(child:FilledButton.icon(onPressed:addPerson,icon:const Icon(Icons.person_add),label:const Text('افزودن عضو'))),const SizedBox(width:8),Expanded(child:FilledButton.icon(onPressed:addCost,icon:const Icon(Icons.add_card),label:const Text('ثبت هزینه')))])])),
    const SizedBox(height:18),const Text('آخرین هزینه‌ها',style:TextStyle(fontSize:18,fontWeight:FontWeight.bold)),const SizedBox(height:8),
    if(costs.isEmpty) glass(child:const Text('هنوز هزینه‌ای ثبت نشده. اولین هزینه رو اضافه کن.')) else ...costs.reversed.take(4).map(costTile)
  ]);
  Widget peoplePage() => ListView(
    padding: const EdgeInsets.all(18),
    children: [
      Row(children: [
        const Expanded(child: Text('اعضای دورهمی',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold))),
        FilledButton.icon(
          onPressed: addPerson,
          icon: const Icon(Icons.add),
          label: const Text('افزودن'),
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
  Widget costsPage()=>ListView(padding:const EdgeInsets.all(18),children:[Row(children:[const Expanded(child:Text('هزینه‌ها',style:TextStyle(fontSize:20,fontWeight:FontWeight.bold))),FilledButton.icon(onPressed:addCost,icon:const Icon(Icons.add),label:const Text('ثبت'))]),const SizedBox(height:12),if(costs.isEmpty)glass(child:const Text('هنوز هزینه‌ای وجود ندارد.')),...costs.reversed.map(costTile)]);
  Widget costTile(Map<String,dynamic> e)=>Padding(padding:const EdgeInsets.only(bottom:8),child:glass(child:Row(children:[const Icon(Icons.receipt_long,color:mint,size:25),const SizedBox(width:12),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(e['title'],style:const TextStyle(fontWeight:FontWeight.bold)),Text('پرداخت‌کننده: ${e['payer']}',style:const TextStyle(color:Colors.white60,fontSize:12))])),Text(money(e['amount']),style:const TextStyle(color:mint,fontWeight:FontWeight.bold))])));
  Map<String, int> _calculateBalances() {
    final paid = <String, int>{for (final p in people) p: 0};
    final shares = <String, int>{for (final p in people) p: 0};
    for (final cost in costs) {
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
    return SettlementEngine.balances(paidByPerson: paid, shareByPerson: shares);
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
        const Text('تسویه پیشنهادی', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 6),
        const Text('محاسبه بر اساس تقسیم مساوی بین اعضای ثبت‌شده برای هر هزینه',
          style: TextStyle(color: Colors.white60, fontSize: 12)),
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
        ],
      ]));
    } catch (e) {
      return glass(child: Text('برای محاسبه تسویه، اطلاعات پرداخت و سهم‌ها باید با هم برابر باشند.\n$e'));
    }
  }

  Widget reportPage()=>ListView(padding:const EdgeInsets.all(18),children:[
    const Text('گزارش و تسویه دورهمی',style:TextStyle(fontSize:20,fontWeight:FontWeight.bold)),
    const SizedBox(height:14),
    glass(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      const Text('جمع کل پرداخت‌ها'),const SizedBox(height:8),
      Text(money(total),style:const TextStyle(color:mint,fontSize:26,fontWeight:FontWeight.bold)),
      const Divider(height:24),Text('تعداد اعضا: ${people.length}'),Text('تعداد هزینه‌ها: ${costs.length}')
    ])),
    const SizedBox(height:14),
    settlementCard(),
  ]);
}
