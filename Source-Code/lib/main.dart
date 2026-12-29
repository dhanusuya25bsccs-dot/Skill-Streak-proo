import 'dart:async';
import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_theme.dart';
import 'auth_service.dart';
import 'validation.dart';

void main() => runApp(const SkillStreakApp());

class SkillStreakApp extends StatelessWidget {
  const SkillStreakApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SkillStreak',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: ThemeMode.system,
      home: const AuthGate(),
    );
  }
}

class Store {
  SharedPreferences? _prefs;
  Future<void> init() async => _prefs = await SharedPreferences.getInstance();
  SharedPreferences get prefs => _prefs!;

  List<Map<String, dynamic>> list(String key) {
    final raw = prefs.getString(key);
    if (raw == null || raw.isEmpty) return [];
    return (jsonDecode(raw) as List).cast<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
  }

  Future<void> save(String key, List<Map<String, dynamic>> value) =>
      prefs.setString(key, jsonEncode(value));
}

class AuthGate extends StatefulWidget {
  const AuthGate({super.key});
  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  final Store store = Store();
  bool loading = true;
  bool signedIn = false;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    await store.init();
    if (store.list('skills').isEmpty) {
      await store.save('skills', [
        {'id': 'demo-drawing', 'name': 'Drawing', 'category': 'Visual Art', 'goal': 'Improve line control', 'favorite': true},
        {'id': 'demo-guitar', 'name': 'Guitar', 'category': 'Music', 'goal': 'Practice chord transitions', 'favorite': false},
      ]);
    }
    if (store.list('sessions').isEmpty) {
      await store.save('sessions', [
        {'id': 'demo-session', 'skill': 'Drawing', 'minutes': 25, 'seconds': 1500, 'note': 'Practiced contour and light studies.', 'date': DateFormat('yyyy-MM-dd').format(DateTime.now())},
      ]);
    }
    setState(() {
      signedIn = store.prefs.getBool('signedIn') ?? false;
      loading = false;
    });
  }

  Future<void> setSignedIn(bool value) async {
    await store.prefs.setBool('signedIn', value);
    setState(() => signedIn = value);
  }

  @override
  Widget build(BuildContext context) {
    if (loading) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    return signedIn
        ? MainShell(store: store, onLogout: () => setSignedIn(false))
        : AuthScreen(store: store, onSignedIn: () => setSignedIn(true));
  }
}

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key, required this.store, required this.onSignedIn});
  final Store store;
  final VoidCallback onSignedIn;
  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  bool signup = false;
  bool obscure = true;
  final name = TextEditingController();
  final email = TextEditingController();
  final password = TextEditingController();

  Future<void> submit() async {
    final emailError = FormValidation.email(email.text);
    final passwordError = FormValidation.password(password.text);
    if (emailError != null || passwordError != null) {
      _message(emailError ?? passwordError!);
      return;
    }
    final auth = AuthService(widget.store.prefs);
    final result = signup
        ? await auth.signup(name: name.text, email: email.text, password: password.text)
        : await auth.login(email: email.text, password: password.text);
    _message(result.message);
    if (result.success) widget.onSignedIn();
  }

  Future<void> forgotPassword() async {
    final resetEmail = TextEditingController(text: email.text);
    final resetPassword = TextEditingController();
    final shouldReset = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reset password'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: resetEmail, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'Email')),
          const SizedBox(height: 10),
          TextField(controller: resetPassword, obscureText: true, decoration: const InputDecoration(labelText: 'New password')),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Reset')),
        ],
      ),
    );
    if (shouldReset != true) return;
    final emailError = FormValidation.email(resetEmail.text);
    final passwordError = FormValidation.password(resetPassword.text);
    if (emailError != null || passwordError != null) {
      _message(emailError ?? passwordError!);
      return;
    }
    final result = await AuthService(widget.store.prefs).resetPassword(email: resetEmail.text, newPassword: resetPassword.text);
    _message(result.message);
  }

  void _message(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width > 800;
    return Scaffold(
      body: Row(children: [
        if (wide)
          Expanded(
            child: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(colors: [Color(0xFF6C63FF), Color(0xFF8B83FF)], begin: Alignment.topLeft, end: Alignment.bottomRight),
              ),
              child: const Padding(
                padding: EdgeInsets.all(56),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.auto_awesome_rounded, color: Colors.white, size: 52),
                    SizedBox(height: 24),
                    Text('Build a streak.\nShow your growth.', style: TextStyle(color: Colors.white, fontSize: 42, fontWeight: FontWeight.w900, height: 1.05)),
                    SizedBox(height: 16),
                    Text('Track every focused hour and every creative milestone.', style: TextStyle(color: Colors.white70, fontSize: 18)),
                  ],
                ),
              ),
            ),
          ),
        Expanded(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 430),
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  const Text('SkillStreak', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 8),
                  Text(signup ? 'Create your creative account' : 'Welcome back', style: Theme.of(context).textTheme.headlineMedium),
                  const SizedBox(height: 28),
                  if (signup) ...[
                    TextField(key: const Key('signup_name'), controller: name, decoration: const InputDecoration(prefixIcon: Icon(Icons.person_outline), labelText: 'Full name')),
                    const SizedBox(height: 12),
                  ],
                  TextField(
                    key: const Key('auth_email'),
                    controller: email,
                    keyboardType: TextInputType.emailAddress,
                    autofillHints: const [AutofillHints.email],
                    decoration: const InputDecoration(prefixIcon: Icon(Icons.email_outlined), labelText: 'Email'),
                  ),
                  const SizedBox(height: 12),
                  TextField(key: const Key('auth_password'), controller: password, obscureText: obscure, decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.lock_outline),
                    labelText: 'Password',
                    suffixIcon: IconButton(onPressed: () => setState(() => obscure = !obscure), icon: Icon(obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined)),
                  )),
                  if (!signup)
                    Align(alignment: Alignment.centerRight, child: TextButton(onPressed: forgotPassword, child: const Text('Forgot password?'))),
                  const SizedBox(height: 10),
                  FilledButton(onPressed: submit, style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 16)), child: Text(signup ? 'Create account' : 'Log in')),
                  TextButton(onPressed: () => setState(() => signup = !signup), child: Text(signup ? 'Already have an account? Log in' : 'New here? Create account')),
                ]),
              ),
            ),
          ),
        ),
      ]),
    );
  }
}

class MainShell extends StatefulWidget {
  const MainShell({super.key, required this.store, required this.onLogout});
  final Store store;
  final VoidCallback onLogout;
  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int index = 0;

  @override
  Widget build(BuildContext context) {
    final pages = [
      DashboardPage(store: widget.store),
      SkillsPage(store: widget.store),
      PracticePage(store: widget.store),
      ProgressPage(store: widget.store),
      ProfilePage(store: widget.store, onLogout: widget.onLogout),
    ];
    return Scaffold(
      body: SafeArea(child: pages[index]),
      bottomNavigationBar: NavigationBar(
        selectedIndex: index,
        onDestinationSelected: (value) => setState(() => index = value),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.grid_view_outlined), selectedIcon: Icon(Icons.grid_view_rounded), label: 'Today'),
          NavigationDestination(icon: Icon(Icons.category_outlined), selectedIcon: Icon(Icons.category_rounded), label: 'Skills'),
          NavigationDestination(icon: Icon(Icons.timer_outlined), selectedIcon: Icon(Icons.timer_rounded), label: 'Practice'),
          NavigationDestination(icon: Icon(Icons.insights_outlined), selectedIcon: Icon(Icons.insights_rounded), label: 'Progress'),
          NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person_rounded), label: 'Profile'),
        ],
      ),
    );
  }
}

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key, required this.store});
  final Store store;
  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  Map<String, dynamic> get dashboard {
    final skills = widget.store.list('skills');
    final sessions = widget.store.list('sessions');
    final today = DateFormat('yyyy-MM-dd').format(DateTime.now());
    final todayMinutes = sessions.where((s) => s['date'] == today).fold<int>(0, (sum, s) => sum + (s['minutes'] as int));
    final totalMinutes = sessions.fold<int>(0, (sum, s) => sum + (s['minutes'] as int));
    return {'skills': skills.length, 'today': todayMinutes, 'total': totalMinutes, 'sessions': sessions.length};
  }

  @override
  Widget build(BuildContext context) {
    final d = dashboard;
    final name = widget.store.prefs.getString('profile_name') ?? 'Creative Learner';
    return RefreshIndicator(
      onRefresh: () async => setState(() {}),
      child: ListView(padding: const EdgeInsets.fromLTRB(20, 18, 20, 24), children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Good ${DateTime.now().hour < 12 ? 'morning' : 'evening'}', style: Theme.of(context).textTheme.bodyMedium),
            Text(name, style: Theme.of(context).textTheme.headlineMedium),
          ]),
          const CircleAvatar(child: Icon(Icons.person_outline)),
        ]),
        const SizedBox(height: 20),
        Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [Color(0xFF6C63FF), Color(0xFF918AFF)]),
            borderRadius: BorderRadius.circular(24),
          ),
          child: Row(children: [
            const Icon(Icons.local_fire_department_rounded, color: Colors.orangeAccent, size: 44),
            const SizedBox(width: 14),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Your practice streak', style: TextStyle(color: Colors.white70)),
              Text('${d['sessions'] == 0 ? 0 : 7} days', style: const TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w900)),
            ])),
            const Icon(Icons.arrow_forward_ios_rounded, color: Colors.white70),
          ]),
        ),
        const SizedBox(height: 18),
        GridView.count(
          crossAxisCount: MediaQuery.sizeOf(context).width > 700 ? 4 : 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 1.35,
          children: [
            _StatCard(icon: Icons.today_rounded, label: 'Today', value: '${d['today']} min', color: Colors.indigo),
            _StatCard(icon: Icons.timer_rounded, label: 'All time', value: '${d['total']} min', color: Colors.teal),
            _StatCard(icon: Icons.category_rounded, label: 'Skills', value: '${d['skills']}', color: Colors.deepOrange),
            _StatCard(icon: Icons.verified_rounded, label: 'Sessions', value: '${d['sessions']}', color: Colors.purple),
          ],
        ),
        const SizedBox(height: 18),
        Text('This week', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 10),
        Container(
          height: 150,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: Theme.of(context).colorScheme.surface, borderRadius: BorderRadius.circular(20)),
          child: Row(mainAxisAlignment: MainAxisAlignment.spaceAround, crossAxisAlignment: CrossAxisAlignment.end, children: [
            for (final item in [35, 55, 42, 70, 48, 82, 64])
              Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                Container(width: 18, height: item.toDouble(), decoration: BoxDecoration(color: const Color(0xFF6C63FF), borderRadius: BorderRadius.circular(8))),
              ]),
          ]),
        ),
      ]),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.icon, required this.label, required this.value, required this.color});
  final IconData icon;
  final String label;
  final String value;
  final Color color;
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: Theme.of(context).colorScheme.surface, borderRadius: BorderRadius.circular(18)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        CircleAvatar(backgroundColor: color.withValues(alpha: .12), foregroundColor: color, child: Icon(icon)),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
        Text(value, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900)),
      ]),
    );
  }
}

class SkillsPage extends StatefulWidget {
  const SkillsPage({super.key, required this.store});
  final Store store;
  @override
  State<SkillsPage> createState() => _SkillsPageState();
}

class _SkillsPageState extends State<SkillsPage> {
  String query = '';
  String filter = 'All';

  Future<void> _save(List<Map<String, dynamic>> list) async {
    await widget.store.save('skills', list);
    setState(() {});
  }

  Future<void> _edit([Map<String, dynamic>? skill]) async {
    final name = TextEditingController(text: skill?['name'] ?? '');
    final category = TextEditingController(text: skill?['category'] ?? 'Creative');
    final goal = TextEditingController(text: skill?['goal'] ?? '');
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(skill == null ? 'Add a creative skill' : 'Edit skill'),
        content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: name, decoration: const InputDecoration(labelText: 'Skill name')),
          const SizedBox(height: 10),
          TextField(controller: category, decoration: const InputDecoration(labelText: 'Category')),
          const SizedBox(height: 10),
          TextField(controller: goal, decoration: const InputDecoration(labelText: 'Practice goal'), maxLines: 2),
        ])),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Save')),
        ],
      ),
    );
    if (ok != true || name.text.trim().isEmpty) return;
    final list = widget.store.list('skills');
    final value = {
      'id': skill?['id'] ?? DateTime.now().millisecondsSinceEpoch.toString(),
      'name': name.text.trim(),
      'category': category.text.trim().isEmpty ? 'Creative' : category.text.trim(),
      'goal': goal.text.trim(),
      'favorite': skill?['favorite'] ?? false,
    };
    if (skill == null) {
      list.add(value);
    } else {
      final i = list.indexWhere((e) => e['id'] == skill['id']);
      if (i >= 0) list[i] = value;
    }
    await _save(list);
  }

  @override
  Widget build(BuildContext context) {
    var skills = widget.store.list('skills');
    if (filter == 'Favorites') skills = skills.where((e) => e['favorite'] == true).toList();
    if (query.isNotEmpty) skills = skills.where((e) => '${e['name']} ${e['category']}'.toLowerCase().contains(query.toLowerCase())).toList();
    return Column(children: [
      Padding(padding: const EdgeInsets.fromLTRB(20, 18, 20, 8), child: Row(children: [
        Expanded(child: Text('My Skills', style: Theme.of(context).textTheme.headlineMedium)),
        FilledButton.icon(onPressed: () => _edit(), icon: const Icon(Icons.add), label: const Text('Add')),
      ])),
      Padding(padding: const EdgeInsets.symmetric(horizontal: 20), child: TextField(
        onChanged: (v) => setState(() => query = v),
        decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Search skills'),
      )),
      Padding(padding: const EdgeInsets.fromLTRB(20, 10, 20, 4), child: SegmentedButton<String>(
        segments: const [ButtonSegment(value: 'All', label: Text('All')), ButtonSegment(value: 'Favorites', label: Text('Favorites'))],
        selected: {filter},
        onSelectionChanged: (v) => setState(() => filter = v.first),
      )),
      Expanded(child: skills.isEmpty
          ? const Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.palette_outlined, size: 52, color: Colors.grey),
              SizedBox(height: 10),
              Text('No skills yet'),
            ]))
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
              itemCount: skills.length,
              itemBuilder: (context, i) {
                final s = skills[i];
                return Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: ListTile(
                    leading: CircleAvatar(backgroundColor: const Color(0xFF6C63FF).withValues(alpha: .12), child: const Icon(Icons.brush_outlined, color: Color(0xFF6C63FF))),
                    title: Text(s['name'], style: const TextStyle(fontWeight: FontWeight.w800)),
                    subtitle: Text('${s['category']} • ${s['goal'].isEmpty ? 'Build consistency' : s['goal']}'),
                    trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                      IconButton(onPressed: () async {
                        s['favorite'] = !(s['favorite'] as bool);
                        await _save(skills);
                      }, icon: Icon(s['favorite'] == true ? Icons.favorite_rounded : Icons.favorite_border, color: s['favorite'] == true ? Colors.red : null)),
                      PopupMenuButton<String>(onSelected: (v) async {
                        if (v == 'edit') await _edit(s);
                        if (v == 'delete') {
                          final list = widget.store.list('skills');
                          list.removeWhere((e) => e['id'] == s['id']);
                          await _save(list);
                        }
                      }, itemBuilder: (_) => const [
                        PopupMenuItem(value: 'edit', child: Text('Edit')),
                        PopupMenuItem(value: 'delete', child: Text('Delete')),
                      ]),
                    ]),
                  ),
                );
              })),
    ]);
  }
}

class PracticePage extends StatefulWidget {
  const PracticePage({super.key, required this.store});
  final Store store;
  @override
  State<PracticePage> createState() => _PracticePageState();
}

class _PracticePageState extends State<PracticePage> {
  Timer? timer;
  int seconds = 0;
  bool running = false;
  String? selectedSkill;
  final note = TextEditingController();

  @override
  void dispose() {
    timer?.cancel();
    note.dispose();
    super.dispose();
  }

  void toggleTimer() {
    if (running) {
      timer?.cancel();
    } else {
      timer = Timer.periodic(const Duration(seconds: 1), (_) => setState(() => seconds++));
    }
    setState(() => running = !running);
  }

  Future<void> finish() async {
    if (seconds < 1) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Start the timer before saving a session.')));
      return;
    }
    timer?.cancel();
    final sessions = widget.store.list('sessions');
    sessions.add({
      'id': DateTime.now().millisecondsSinceEpoch.toString(),
      'skill': selectedSkill ?? 'Creative practice',
      'minutes': (seconds / 60).ceil(),
      'seconds': seconds,
      'note': note.text.trim(),
      'date': DateFormat('yyyy-MM-dd').format(DateTime.now()),
    });
    await widget.store.save('sessions', sessions);
    setState(() {
      seconds = 0;
      running = false;
      note.clear();
    });
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Practice session saved')));
  }

  @override
  Widget build(BuildContext context) {
    final skills = widget.store.list('skills');
    return ListView(padding: const EdgeInsets.fromLTRB(20, 18, 20, 24), children: [
      Text('Practice Timer', style: Theme.of(context).textTheme.headlineMedium),
      const SizedBox(height: 18),
      DropdownButtonFormField<String>(
        initialValue: selectedSkill,
        hint: const Text('Choose a skill'),
        items: skills.map((s) => DropdownMenuItem(value: s['name'] as String, child: Text(s['name']))).toList(),
        onChanged: (v) => setState(() => selectedSkill = v),
      ),
      const SizedBox(height: 24),
      Center(child: Container(
        width: 230,
        height: 230,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(colors: running ? const [Color(0xFFEF5DA8), Color(0xFF6C63FF)] : const [Color(0xFFB9B5FF), Color(0xFF6C63FF)]),
          boxShadow: [BoxShadow(color: const Color(0xFF6C63FF).withValues(alpha: .25), blurRadius: 24)],
        ),
        child: Text('${(seconds ~/ 3600).toString().padLeft(2, '0')}:${((seconds % 3600) ~/ 60).toString().padLeft(2, '0')}:${(seconds % 60).toString().padLeft(2, '0')}', style: const TextStyle(color: Colors.white, fontSize: 36, fontWeight: FontWeight.w900)),
      )),
      const SizedBox(height: 20),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        FilledButton.icon(onPressed: toggleTimer, icon: Icon(running ? Icons.pause_rounded : Icons.play_arrow_rounded), label: Text(running ? 'Pause' : 'Start')),
        const SizedBox(width: 12),
        OutlinedButton.icon(onPressed: finish, icon: const Icon(Icons.check_rounded), label: const Text('Save')),
      ]),
      const SizedBox(height: 20),
      TextField(controller: note, maxLines: 4, decoration: const InputDecoration(labelText: 'Journal note', hintText: 'What did you focus on?')),
      const SizedBox(height: 16),
      OutlinedButton.icon(onPressed: () => _addMedia('Photo'), icon: const Icon(Icons.photo_camera_outlined), label: const Text('Add photo')),
      const SizedBox(height: 8),
      OutlinedButton.icon(onPressed: () => _addMedia('Audio or video'), icon: const Icon(Icons.upload_file_outlined), label: const Text('Add audio / video')),
    ]);
  }

  Future<void> _addMedia(String label) async {
    String? path;
    if (label == 'Photo') {
      final file = await ImagePicker().pickImage(source: ImageSource.gallery);
      path = file?.path;
    } else {
      final file = await FilePicker.platform.pickFiles(type: FileType.media);
      path = file?.files.single.path;
    }
    if (path == null) return;
    final media = widget.store.list('media');
    media.add({'label': label, 'path': path, 'date': DateFormat('yyyy-MM-dd').format(DateTime.now())});
    await widget.store.save('media', media);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Media saved to your practice journal')));
  }
}

class ProgressPage extends StatefulWidget {
  const ProgressPage({super.key, required this.store});
  final Store store;
  @override
  State<ProgressPage> createState() => _ProgressPageState();
}

class _ProgressPageState extends State<ProgressPage> with SingleTickerProviderStateMixin {
  late final TabController tabs = TabController(length: 5, vsync: this);
  @override
  void dispose() {
    tabs.dispose();
    super.dispose();
  }

  Future<void> addJournal() async {
    final title = TextEditingController();
    final note = TextEditingController();
    final ok = await showDialog<bool>(context: context, builder: (context) => AlertDialog(
      title: const Text('Practice journal'),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: title, decoration: const InputDecoration(labelText: 'Title')),
        const SizedBox(height: 10),
        TextField(controller: note, maxLines: 4, decoration: const InputDecoration(labelText: 'Reflection')),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
        FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Save')),
      ],
    ));
    if (ok != true || title.text.trim().isEmpty) return;
    final journal = widget.store.list('journal');
    journal.insert(0, {'title': title.text.trim(), 'note': note.text.trim(), 'date': DateFormat('MMM d, yyyy').format(DateTime.now())});
    await widget.store.save('journal', journal);
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Padding(padding: const EdgeInsets.fromLTRB(20, 18, 20, 8), child: Row(children: [
        Expanded(child: Text('Progress', style: Theme.of(context).textTheme.headlineMedium)),
        IconButton(onPressed: () => setState(() {}), icon: const Icon(Icons.refresh)),
      ])),
      TabBar(
        controller: tabs,
        isScrollable: true,
        tabs: const [Tab(text: 'Timeline'), Tab(text: 'Journal'), Tab(text: 'Calendar'), Tab(text: 'Analytics'), Tab(text: 'Badges')],
      ),
      Expanded(child: TabBarView(controller: tabs, children: [
        _timeline(),
        _journal(),
        _calendar(),
        _analytics(),
        _badges(),
      ])),
    ]);
  }

  Widget _timeline() {
    final sessions = widget.store.list('sessions').reversed.toList();
    final media = widget.store.list('media');
    return ListView(padding: const EdgeInsets.all(20), children: [
      if (sessions.isEmpty && media.isEmpty)
        const Center(child: Padding(padding: EdgeInsets.only(top: 80), child: Text('Complete a practice session to start your timeline.')))
      else ...[
        for (final s in sessions) ListTile(
          leading: const CircleAvatar(child: Icon(Icons.timer_rounded)),
          title: Text(s['skill'], style: const TextStyle(fontWeight: FontWeight.w800)),
          subtitle: Text('${s['minutes']} min • ${s['date']}'),
          trailing: Text(s['note'].toString().isEmpty ? '' : 'Note'),
        ),
        for (final m in media.reversed) ListTile(
          leading: CircleAvatar(child: Icon(m['label'] == 'Photo' ? Icons.photo : Icons.play_circle_outline)),
          title: Text(m['label']),
          subtitle: Text(m['date']),
        ),
      ],
    ]);
  }

  Widget _journal() {
    final journal = widget.store.list('journal');
    final sessions = widget.store.list('sessions');
    return ListView(padding: const EdgeInsets.all(20), children: [
      FilledButton.icon(onPressed: addJournal, icon: const Icon(Icons.edit_note), label: const Text('Write reflection')),
      const SizedBox(height: 12),
      for (final j in journal)
        Card(child: ListTile(title: Text(j['title'], style: const TextStyle(fontWeight: FontWeight.w800)), subtitle: Text('${j['date']}\n${j['note']}'))),
      if (journal.isEmpty)
        for (final s in sessions.reversed)
          if ((s['note'] as String).isNotEmpty)
            Card(child: ListTile(title: Text(s['skill']), subtitle: Text('${s['date']} • ${s['note']}'))),
    ]);
  }

  Widget _calendar() {
    final sessions = widget.store.list('sessions');
    final practiced = sessions.map((e) => e['date'] as String).toSet();
    final now = DateTime.now();
    final days = List.generate(35, (i) => now.subtract(Duration(days: 34 - i)));
    return ListView(padding: const EdgeInsets.all(20), children: [
      Text('${DateFormat.MMMM().format(now)} practice calendar', style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: 12),
      GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 7, mainAxisSpacing: 8, crossAxisSpacing: 8),
        itemCount: days.length,
        itemBuilder: (context, i) {
          final day = days[i];
          final done = practiced.contains(DateFormat('yyyy-MM-dd').format(day));
          return Container(
            decoration: BoxDecoration(color: done ? const Color(0xFF6C63FF) : Theme.of(context).colorScheme.surfaceContainerHighest, borderRadius: BorderRadius.circular(9)),
            alignment: Alignment.center,
            child: Text('${day.day}', style: TextStyle(color: done ? Colors.white : null, fontWeight: done ? FontWeight.w800 : null)),
          );
        },
      ),
      const SizedBox(height: 18),
      const Text('Before & after comparison', style: TextStyle(fontWeight: FontWeight.w900)),
      const SizedBox(height: 8),
      Row(children: [
        Expanded(child: _comparisonCard('Before', Icons.looks_one)),
        const SizedBox(width: 10),
        Expanded(child: _comparisonCard('After', Icons.looks_two)),
      ]),
    ]);
  }

  Widget _comparisonCard(String title, IconData icon) {
    return Container(height: 130, decoration: BoxDecoration(color: Theme.of(context).colorScheme.surfaceContainerHighest, borderRadius: BorderRadius.circular(16)), child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      Icon(icon, size: 34),
      const SizedBox(height: 8),
      Text(title),
    ]));
  }

  Widget _analytics() {
    final sessions = widget.store.list('sessions');
    final total = sessions.fold<int>(0, (sum, s) => sum + (s['minutes'] as int));
    final avg = sessions.isEmpty ? 0 : (total / sessions.length).round();
    return ListView(padding: const EdgeInsets.all(20), children: [
      _StatCard(icon: Icons.access_time, label: 'Total practice', value: '$total min', color: Colors.indigo),
      const SizedBox(height: 12),
      _StatCard(icon: Icons.speed, label: 'Average session', value: '$avg min', color: Colors.teal),
      const SizedBox(height: 12),
      const Text('Weekly performance', style: TextStyle(fontWeight: FontWeight.w900)),
      const SizedBox(height: 10),
      ...[.35, .55, .46, .72, .64, .88, .75].map((v) => Padding(padding: const EdgeInsets.symmetric(vertical: 5), child: LinearProgressIndicator(value: v, minHeight: 10, borderRadius: BorderRadius.circular(8)))),
    ]);
  }

  Widget _badges() {
    final sessions = widget.store.list('sessions');
    final badges = [
      ('First Step', 'Saved your first session', sessions.isNotEmpty),
      ('Focused 30', 'Practiced for 30 minutes', sessions.fold<int>(0, (sum, s) => sum + (s['minutes'] as int)) >= 30),
      ('Consistency', 'Recorded 7 sessions', sessions.length >= 7),
      ('Portfolio', 'Added creative media', widget.store.list('media').isNotEmpty),
    ];
    return GridView.builder(
      padding: const EdgeInsets.all(20),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, crossAxisSpacing: 12, mainAxisSpacing: 12, childAspectRatio: .95),
      itemCount: badges.length,
      itemBuilder: (_, i) {
        final b = badges[i];
        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: Theme.of(context).colorScheme.surface, borderRadius: BorderRadius.circular(18)),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            CircleAvatar(radius: 30, backgroundColor: b.$3 ? const Color(0xFFFFB547).withValues(alpha: .18) : Colors.grey.withValues(alpha: .12), child: Icon(b.$3 ? Icons.military_tech_rounded : Icons.lock_outline, color: b.$3 ? const Color(0xFFFF9F1C) : Colors.grey, size: 34)),
            const SizedBox(height: 10),
            Text(b.$1, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w900)),
            const SizedBox(height: 4),
            Text(b.$2, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodySmall),
          ]),
        );
      },
    );
  }
}

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key, required this.store, required this.onLogout});
  final Store store;
  final VoidCallback onLogout;
  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  bool notifications = true;
  bool reminder = true;

  Future<void> editProfile() async {
    final name = TextEditingController(text: widget.store.prefs.getString('profile_name') ?? '');
    final bio = TextEditingController(text: widget.store.prefs.getString('profile_bio') ?? '');
    final ok = await showDialog<bool>(context: context, builder: (_) => AlertDialog(
      title: const Text('Edit profile'),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: name, decoration: const InputDecoration(labelText: 'Name')),
        TextField(controller: bio, maxLines: 3, decoration: const InputDecoration(labelText: 'Creative bio')),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
        FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Save')),
      ],
    ));
    if (ok != true) return;
    await widget.store.prefs.setString('profile_name', name.text.trim());
    await widget.store.prefs.setString('profile_bio', bio.text.trim());
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final name = widget.store.prefs.getString('profile_name') ?? 'Creative Learner';
    final email = widget.store.prefs.getString('profile_email') ?? '';
    final bio = widget.store.prefs.getString('profile_bio') ?? 'Building consistent creative habits.';
    final media = widget.store.list('media');
    final sessions = widget.store.list('sessions');
    return ListView(padding: const EdgeInsets.fromLTRB(20, 18, 20, 24), children: [
      Row(children: [
        const CircleAvatar(radius: 36, child: Icon(Icons.person, size: 38)),
        const SizedBox(width: 14),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(name, style: Theme.of(context).textTheme.titleLarge),
          Text(email),
        ])),
        IconButton(onPressed: editProfile, icon: const Icon(Icons.edit_outlined)),
      ]),
      const SizedBox(height: 10),
      Text(bio),
      const SizedBox(height: 18),
      Text('Creative Portfolio', style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: 10),
      if (media.isEmpty)
        Container(height: 120, alignment: Alignment.center, decoration: BoxDecoration(color: Theme.of(context).colorScheme.surfaceContainerHighest, borderRadius: BorderRadius.circular(18)), child: const Text('Add media during practice to build your portfolio'))
      else
        SizedBox(height: 120, child: ListView.builder(scrollDirection: Axis.horizontal, itemCount: media.length, itemBuilder: (_, i) => Container(
          width: 150,
          margin: const EdgeInsets.only(right: 10),
          decoration: BoxDecoration(color: const Color(0xFF6C63FF).withValues(alpha: .12), borderRadius: BorderRadius.circular(18)),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(media[i]['label'] == 'Photo' ? Icons.photo : Icons.play_circle, size: 42, color: const Color(0xFF6C63FF)),
            const SizedBox(height: 8),
            Text(media[i]['label']),
          ]),
        ))),
      const SizedBox(height: 18),
      Card(child: Column(children: [
        SwitchListTile(value: notifications, onChanged: (v) => setState(() => notifications = v), secondary: const Icon(Icons.notifications_outlined), title: const Text('Notifications')),
        SwitchListTile(value: reminder, onChanged: (v) => setState(() => reminder = v), secondary: const Icon(Icons.alarm_outlined), title: const Text('Daily reminder')),
      ])),
      const SizedBox(height: 10),
      Card(child: Column(children: [
        ListTile(leading: const Icon(Icons.history), title: const Text('Practice history'), trailing: Text('${sessions.length} sessions')),
        ListTile(leading: const Icon(Icons.palette_outlined), title: const Text('Portfolio items'), trailing: Text('${media.length}')),
        ListTile(leading: const Icon(Icons.privacy_tip_outlined), title: const Text('Privacy'), trailing: const Icon(Icons.chevron_right)),
      ])),
      const SizedBox(height: 14),
      OutlinedButton.icon(onPressed: widget.onLogout, icon: const Icon(Icons.logout), label: const Text('Log out')),
    ]);
  }
}
