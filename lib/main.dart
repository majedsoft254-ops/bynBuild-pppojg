import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:audioplayers/audioplayers.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

void main() => runApp(const QuranApp());

const gold = Color(0xFFC6A15B);
const api = 'https://api.alquran.cloud/v1';

class QuranApp extends StatefulWidget {
  const QuranApp({super.key});
  @override
  State<QuranApp> createState() => _QuranAppState();
}
class _QuranAppState extends State<QuranApp> {
  ThemeMode mode = ThemeMode.system;
  double brightness = 1;
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'القرآن الكريم',
    themeMode: mode,
    theme: ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: gold, brightness: Brightness.light), useMaterial3: true, scaffoldBackgroundColor: const Color(0xFFF8F6F0), fontFamily: 'Roboto'),
    darkTheme: ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: gold, brightness: Brightness.dark), useMaterial3: true),
    builder: (context, child) => ColorFiltered(
      colorFilter: ColorFilter.matrix(<double>[
        brightness, 0, 0, 0, 0,
        0, brightness, 0, 0, 0,
        0, 0, brightness, 0, 0,
        0, 0, 0, 1, 0,
      ]),
      child: child ?? const SizedBox.shrink(),
    ),
    home: HomePage(
      mode: mode, brightness: brightness,
      onMode: (v) => setState(() => mode = v),
      onBrightness: (v) => setState(() => brightness = v),
    ),
  );
}

class HomePage extends StatefulWidget {
  final ThemeMode mode;
  final double brightness;
  final ValueChanged<ThemeMode> onMode;
  final ValueChanged<double> onBrightness;
  const HomePage({super.key, required this.mode, required this.brightness, required this.onMode, required this.onBrightness});
  @override
  State<HomePage> createState() => _HomePageState();
}
class _HomePageState extends State<HomePage> {
  int tab = 0;
  final pages = const ['القرآن الكريم', 'الأذكار', 'الرقية الشرعية', 'الختمة', 'الإعدادات'];
  @override
  Widget build(BuildContext context) {
    final widgets = [
      QuranPage(),
      const AdhkarPage(),
      const RuqyahPage(),
      const KhatmahPage(),
      SettingsPage(mode: widget.mode, brightness: widget.brightness, onMode: widget.onMode, onBrightness: widget.onBrightness),
    ];
    return Directionality(textDirection: TextDirection.rtl, child: Scaffold(
      appBar: AppBar(title: Text(pages[tab], style: const TextStyle(fontWeight: FontWeight.bold)), centerTitle: true, actions: [IconButton(tooltip: 'الإعدادات', onPressed: () => setState(() => tab = 4), icon: const Icon(Icons.settings))]),
      body: widgets[tab],
      bottomNavigationBar: NavigationBar(selectedIndex: tab, onDestinationSelected: (v) => setState(() => tab = v), destinations: const [
        NavigationDestination(icon: Icon(Icons.menu_book), label: 'القرآن'),
        NavigationDestination(icon: Icon(Icons.wb_sunny_outlined), label: 'الأذكار'),
        NavigationDestination(icon: Icon(Icons.spa_outlined), label: 'الرقية'),
        NavigationDestination(icon: Icon(Icons.bookmark_outline), label: 'الختمة'),
        NavigationDestination(icon: Icon(Icons.tune), label: 'الإعدادات'),
      ]),
    ));
  }
}

class QuranPage extends StatefulWidget {
  @override
  State<QuranPage> createState() => _QuranPageState();
}
class _QuranPageState extends State<QuranPage> {
  List<dynamic> surahs = [];
  bool loading = true;
  String? error;
  @override
  void initState() { super.initState(); load(); }
  Future<void> load() async {
    try {
      final r = await http.get(Uri.parse('$api/surah')).timeout(const Duration(seconds: 20));
      if (r.statusCode != 200) throw Exception('تعذر تحميل قائمة السور');
      final d = jsonDecode(r.body);
      if (d['code'] != 200) throw Exception('تعذر تحميل البيانات');
      setState(() { surahs = d['data']; loading = false; });
    } catch (_) { setState(() { loading = false; error = 'تعذر الاتصال بالإنترنت. تحقق من الاتصال ثم أعد المحاولة.'; }); }
  }
  @override
  Widget build(BuildContext context) {
    if (loading) return const Center(child: CircularProgressIndicator());
    if (error != null) return Center(child: Column(mainAxisSize: MainAxisSize.min, children: [Text(error!), const SizedBox(height: 12), FilledButton(onPressed: () { setState(() {loading=true; error=null;}); load(); }, child: const Text('إعادة المحاولة'))]));
    return ListView(padding: const EdgeInsets.all(14), children: [
      Container(padding: const EdgeInsets.all(18), decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFF174C3C), Color(0xFF28745A)]), borderRadius: BorderRadius.circular(20)), child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ', style: TextStyle(color: Colors.white, fontSize: 23, fontWeight: FontWeight.bold)), SizedBox(height: 8), Text('اقرأ، وتدبّر، واجعل القرآن ربيع قلبك', style: TextStyle(color: Colors.white70))]),
      const SizedBox(height: 14),
      ...surahs.map((s) => Card(child: ListTile(leading: CircleAvatar(backgroundColor: gold.withOpacity(.18), child: Text('${s['number']}', style: const TextStyle(color: gold))), title: Text('${s['name']}', style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w600)), subtitle: Text('${s['englishName']} • ${s['revelationType'] == 'Meccan' ? 'مكية' : 'مدنية'} • ${s['numberOfAyahs']} آية'), trailing: const Icon(Icons.chevron_left), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => SurahPage(number: s['number'], name: s['name'])))))),
    ]);
  }
}

class SurahPage extends StatefulWidget {
  final int number; final String name;
  const SurahPage({super.key, required this.number, required this.name});
  @override
  State<SurahPage> createState() => _SurahPageState();
}
class _SurahPageState extends State<SurahPage> {
  final player = AudioPlayer();
  List<dynamic> ayahs = [];
  List<dynamic> editions = [];
  String edition = 'ar.alafasy';
  bool loading = true, playing = false;
  int? playingIndex;
  String? error;
  @override
  void initState() { super.initState(); load(); }
  Future<void> load() async {
    try {
      final results = await Future.wait([
        http.get(Uri.parse('$api/surah/${widget.number}/$edition')),
        http.get(Uri.parse('$api/edition?format=audio&language=ar&type=versebyverse')),
      ]).timeout(const Duration(seconds: 25));
      final q = jsonDecode(results[0].body), e = jsonDecode(results[1].body);
      if (q['code'] != 200) throw Exception();
      setState(() { ayahs = q['data']['ayahs']; editions = (e['data'] as List).where((x) => x['format'] == 'audio').toList(); loading = false; });
    } catch (_) { setState(() { loading = false; error = 'تعذر تحميل السورة. تحقق من الإنترنت.'; }); }
  }
  Future<void> changeEdition(String? v) async {
    if (v == null) return;
    setState(() { edition = v; loading = true; error = null; });
    try {
      final r = await http.get(Uri.parse('$api/surah/${widget.number}/$edition')).timeout(const Duration(seconds: 20));
      final d = jsonDecode(r.body);
      if (d['code'] != 200) throw Exception();
      setState(() { ayahs = d['data']['ayahs']; loading = false; });
    } catch (_) { setState(() {loading=false; error='تعذر تغيير القارئ. حاول مجدداً.';}); }
  }
  Future<void> play(int i) async {
    final url = ayahs[i]['audio'];
    if (url == null) return;
    try {
      await player.stop();
      await player.play(UrlSource(url));
      setState(() { playingIndex = i; playing = true; });
      player.onPlayerComplete.listen((_) { if (mounted) setState(() {playing=false;}); });
    } catch (_) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تعذر تشغيل التلاوة'))); }
  }
  @override
  void dispose() { player.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) {
    return Directionality(textDirection: TextDirection.rtl, child: Scaffold(appBar: AppBar(title: Text(widget.name)), body: loading ? const Center(child: CircularProgressIndicator()) : error != null ? Center(child: Text(error!)) : Column(children: [
      Padding(padding: const EdgeInsets.all(10), child: Row(children: [const Text('القارئ: '), Expanded(child: DropdownButton<String>(isExpanded: true, value: editions.any((e) => e['identifier'] == edition) ? edition : null, hint: const Text('اختر القارئ'), items: editions.map<DropdownMenuItem<String>>((e) => DropdownMenuItem(value: e['identifier'] as String, child: Text(e['name'] ?? e['identifier'], overflow: TextOverflow.ellipsis))).toList(), onChanged: changeEdition))])),
      Expanded(child: ListView(padding: const EdgeInsets.all(12), children: [
        if (widget.number != 1 && widget.number != 9) const Center(child: Padding(padding: EdgeInsets.all(18), child: Text('بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ', style: TextStyle(fontSize: 25, fontWeight: FontWeight.bold)))),
        ...List.generate(ayahs.length, (i) => Card(child: Padding(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('${ayahs[i]['text']}', textAlign: TextAlign.center, style: const TextStyle(fontSize: 25, height: 1.9)),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text('﴿ ${ayahs[i]['numberInSurah']} ﴾', style: const TextStyle(color: gold)), IconButton(onPressed: () => play(i), icon: Icon(playing && playingIndex == i ? Icons.pause_circle : Icons.play_circle, color: gold, size: 30))])
        ])))),
      ]))
    ])));
  }
}

class KhatmahPage extends StatefulWidget {
  const KhatmahPage({super.key});
  @override
  State<KhatmahPage> createState() => _KhatmahPageState();
}
class _KhatmahPageState extends State<KhatmahPage> {
  int pages = 0;
  @override
  void initState() { super.initState(); load(); }
  Future<void> load() async { final p = await SharedPreferences.getInstance(); setState(() => pages = p.getInt('khatmah_pages') ?? 0); }
  Future<void> update(int v) async { final p = await SharedPreferences.getInstance(); await p.setInt('khatmah_pages', v.clamp(0, 604).toInt()); setState(() => pages = v.clamp(0, 604).toInt()); }
  @override
  Widget build(BuildContext context) {
    final percent = pages / 604;
    return ListView(padding: const EdgeInsets.all(20), children: [
      const Icon(Icons.auto_stories, size: 70, color: gold), const SizedBox(height: 12),
      const Text('متابعة ختمة القرآن الكريم', textAlign: TextAlign.center, style: TextStyle(fontSize: 23, fontWeight: FontWeight.bold)),
      const SizedBox(height: 22), LinearProgressIndicator(value: percent, minHeight: 12, borderRadius: BorderRadius.circular(8)),
      const SizedBox(height: 12), Text('$pages من 604 صفحة • ${(percent * 100).toStringAsFixed(1)}%', textAlign: TextAlign.center, style: const TextStyle(fontSize: 18)),
      const SizedBox(height: 20), Row(mainAxisAlignment: MainAxisAlignment.center, children: [OutlinedButton(onPressed: pages > 0 ? () => update(pages - 1) : null, child: const Text('صفحة للخلف')), const SizedBox(width: 12), FilledButton(onPressed: pages < 604 ? () => update(pages + 1) : null, child: const Text('أتممت صفحة'))]),
      TextButton(onPressed: () => showDialog(context: context, builder: (_) => AlertDialog(title: const Text('إعادة الختمة'), content: const Text('هل تريد تصفير تقدم الختمة؟'), actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')), FilledButton(onPressed: () { update(0); Navigator.pop(context); }, child: const Text('تأكيد'))])), child: const Text('بدء ختمة جديدة')),
      const Card(child: Padding(padding: EdgeInsets.all(14), child: Text('يُحفظ تقدمك على هذا الجهاز تلقائياً. عدد صفحات المصحف الشائع 604 صفحة، وقد يختلف حسب طبعة المصحف.', textAlign: TextAlign.center))),
    ]);
  }
}

class AdhkarPage extends StatelessWidget {
  const AdhkarPage({super.key});
  static const morning = [
    ['أصبحنا وأصبح الملك لله، والحمد لله، لا إله إلا الله وحده لا شريك له، له الملك وله الحمد وهو على كل شيء قدير.', '1'],
    ['اللهم بك أصبحنا وبك أمسينا وبك نحيا وبك نموت وإليك النشور.', '1'],
    ['رضيت بالله رباً، وبالإسلام ديناً، وبمحمد ﷺ نبياً.', '3'],
    ['سبحان الله وبحمده.', '100'],
    ['أستغفر الله وأتوب إليه.', '100'],
    ['اللهم إني أسألك العفو والعافية في الدنيا والآخرة.', '1'],
    ['آية الكرسي: اللَّهُ لَا إِلَٰهَ إِلَّا هُوَ الْحَيُّ الْقَيُّومُ... (البقرة: 255).', '1'],
    ['قل هو الله أحد، وقل أعوذ برب الفلق، وقل أعوذ برب الناس.', '3'],
  ];
  static const evening = [
    ['أمسينا وأمسى الملك لله، والحمد لله، لا إله إلا الله وحده لا شريك له، له الملك وله الحمد وهو على كل شيء قدير.', '1'],
    ['اللهم بك أمسينا وبك أصبحنا وبك نحيا وبك نموت وإليك المصير.', '1'],
    ['رضيت بالله رباً، وبالإسلام ديناً، وبمحمد ﷺ نبياً.', '3'],
    ['سبحان الله وبحمده.', '100'],
    ['أستغفر الله وأتوب إليه.', '100'],
    ['اللهم إني أسألك العفو والعافية في الدنيا والآخرة.', '1'],
    ['آية الكرسي: اللَّهُ لَا إِلَٰهَ إِلَّا هُوَ الْحَيُّ الْقَيُّومُ... (البقرة: 255).', '1'],
    ['قل هو الله أحد، وقل أعوذ برب الفلق، وقل أعوذ برب الناس.', '3'],
  ];
  @override
  Widget build(BuildContext context) => DefaultTabController(length: 2, child: Column(children: [const TabBar(tabs: [Tab(text: 'أذكار الصباح'), Tab(text: 'أذكار المساء')]), Expanded(child: TabBarView(children: [_list(morning), _list(evening)]))]));
  Widget _list(List<List<String>> items) => ListView(padding: const EdgeInsets.all(12), children: items.map((x) => _DhikrCard(text: x[0], count: int.parse(x[1]))).toList());
}
class _DhikrCard extends StatefulWidget {
  final String text; final int count;
  const _DhikrCard({required this.text, required this.count});
  @override
  State<_DhikrCard> createState() => _DhikrCardState();
}
class _DhikrCardState extends State<_DhikrCard> {
  int done = 0;
  @override
  Widget build(BuildContext context) => Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
    Text(widget.text, style: const TextStyle(fontSize: 19, height: 1.8), textAlign: TextAlign.center),
    const SizedBox(height: 12), Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text('التكرار: $done / ${widget.count}'), FilledButton.tonal(onPressed: () => setState(() => done = done >= widget.count ? 0 : done + 1), child: Text(done >= widget.count ? 'إعادة' : 'تسبيح +1'))])
  ])));
}

class RuqyahPage extends StatelessWidget {
  const RuqyahPage({super.key});
  static const items = [
    ['سورة الفاتحة', 'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ ۝ الْحَمْدُ لِلَّهِ رَبِّ الْعَالَمِينَ ۝ الرَّحْمَٰنِ الرَّحِيمِ ۝ مَالِكِ يَوْمِ الدِّينِ ۝ إِيَّاكَ نَعْبُدُ وَإِيَّاكَ نَسْتَعِينُ ۝ اهْدِنَا الصِّرَاطَ الْمُسْتَقِيمَ ۝ صِرَاطَ الَّذِينَ أَنْعَمْتَ عَلَيْهِمْ غَيْرِ الْمَغْضُوبِ عَلَيْهِمْ وَلَا الضَّالِّينَ'],
    ['آية الكرسي – البقرة: 255', 'اللَّهُ لَا إِلَٰهَ إِلَّا هُوَ الْحَيُّ الْقَيُّومُ لَا تَأْخُذُهُ سِنَةٌ وَلَا نَوْمٌ لَهُ مَا فِي السَّمَاوَاتِ وَمَا فِي الْأَرْضِ مَنْ ذَا الَّذِي يَشْفَعُ عِنْدَهُ إِلَّا بِإِذْنِهِ يَعْلَمُ مَا بَيْنَ أَيْدِيهِمْ وَمَا خَلْفَهُمْ وَلَا يُحِيطُونَ بِشَيْءٍ مِنْ عِلْمِهِ إِلَّا بِمَا شَاءَ وَسِعَ كُرْسِيُّهُ السَّمَاوَاتِ وَالْأَرْضَ وَلَا يَئُودُهُ حِفْظُهُمَا وَهُوَ الْعَلِيُّ الْعَظِيمُ'],
    ['آخر آيتين من سورة البقرة', 'آمَنَ الرَّسُولُ بِمَا أُنْزِلَ إِلَيْهِ مِنْ رَبِّهِ وَالْمُؤْمِنُونَ... لَا يُكَلِّفُ اللَّهُ نَفْسًا إِلَّا وُسْعَهَا.'],
    ['الإخلاص والفلق والناس', 'اقرأ سور الإخلاص والفلق والناس كاملة.'],
    ['دعاء الرقية', 'بِسْمِ اللَّهِ أَرْقِيكَ، مِنْ كُلِّ شَيْءٍ يُؤْذِيكَ، مِنْ شَرِّ كُلِّ نَفْسٍ أَوْ عَيْنِ حَاسِدٍ، اللَّهُ يَشْفِيكَ، بِسْمِ اللَّهِ أَرْقِيكَ.'],
    ['دعاء الشفاء', 'اللَّهُمَّ رَبَّ النَّاسِ، أَذْهِبِ الْبَأْسَ، اشْفِ أَنْتَ الشَّافِي، لَا شِفَاءَ إِلَّا شِفَاؤُكَ، شِفَاءً لَا يُغَادِرُ سَقَمًا.'],
  ];
  @override
  Widget build(BuildContext context) => ListView(padding: const EdgeInsets.all(12), children: [
    const Card(child: Padding(padding: EdgeInsets.all(14), child: Text('اقرأ الآيات والأدعية الواردة في الرقية الشرعية مع الاعتقاد بأن الشفاء من الله، ولا تجعل التطبيق بديلاً عن الرعاية الطبية عند الحاجة.', textAlign: TextAlign.center))),
    ...items.map((e) => Card(child: ExpansionTile(title: Text(e[0], style: const TextStyle(fontWeight: FontWeight.bold)), children: [Padding(padding: const EdgeInsets.all(16), child: SelectableText(e[1], style: const TextStyle(fontSize: 21, height: 1.9), textAlign: TextAlign.center))])))
  ]);
}

class SettingsPage extends StatelessWidget {
  final ThemeMode mode; final double brightness;
  final ValueChanged<ThemeMode> onMode; final ValueChanged<double> onBrightness;
  const SettingsPage({super.key, required this.mode, required this.brightness, required this.onMode, required this.onBrightness});
  Future<void> contact(String number, {bool telegram = false}) async {
    final uri = telegram ? Uri.parse('https://t.me/') : Uri.parse('https://wa.me/${number.replaceAll(RegExp(r'[^0-9]'), '')}');
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }
  @override
  Widget build(BuildContext context) => ListView(padding: const EdgeInsets.all(16), children: [
    const Center(child: Icon(Icons.mosque, size: 66, color: gold)),
    const Center(child: Text('القرآن الكريم', style: TextStyle(fontSize: 23, fontWeight: FontWeight.bold))),
    const Center(child: Text('تطوير: ماجد برهوت')),
    const SizedBox(height: 20),
    Card(child: Column(children: [
      SwitchListTile(title: const Text('الوضع الداكن'), secondary: const Icon(Icons.dark_mode), value: mode == ThemeMode.dark, onChanged: (v) => onMode(v ? ThemeMode.dark : ThemeMode.light)),
      ListTile(title: const Text('سطوع الواجهة'), leading: const Icon(Icons.brightness_6), subtitle: Slider(value: brightness, onChanged: onBrightness)),
      ListTile(title: const Text('مظهر النظام'), leading: const Icon(Icons.phone_android), trailing: DropdownButton<ThemeMode>(value: mode, items: const [DropdownMenuItem(value: ThemeMode.system, child: Text('تلقائي')), DropdownMenuItem(value: ThemeMode.light, child: Text('فاتح')), DropdownMenuItem(value: ThemeMode.dark, child: Text('داكن'))], onChanged: (v) { if (v != null) onMode(v); })),
    ])),
    const SizedBox(height: 12),
    const Text('فريق الدعم', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
    Card(child: Column(children: [
      ListTile(leading: const Icon(Icons.support_agent, color: gold), title: const Text('ماجد برهوت'), subtitle: const Text('967783857897'), onTap: () => contact('967783857897')),
      ListTile(leading: const Icon(Icons.support_agent, color: gold), title: const Text('تركي الشرعبي'), subtitle: const Text('967730952611'), onTap: () => contact('967730952611')),
      const Divider(),
      ListTile(leading: const Icon(Icons.send, color: Colors.lightBlue), title: const Text('تواصل عبر تيليجرام'), subtitle: const Text('فتح تطبيق تيليجرام'), onTap: () => contact('967783857897', telegram: true)),
    ])),
    const SizedBox(height: 18),
    const Center(child: Text('المحتوى القرآني يُحمّل عبر الإنترنت من خدمة AlQuran Cloud', textAlign: TextAlign.center, style: TextStyle(color: Colors.grey))),
    const Center(child: Text('© ماجد برهوت', style: TextStyle(color: gold, fontWeight: FontWeight.bold))),
  ]);
}
