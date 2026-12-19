import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_v2ray/flutter_v2ray.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() => runApp(const App());

class App extends StatelessWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'PmgSakil',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          brightness: Brightness.dark,
          colorSchemeSeed: const Color(0xFF7C8CFF),
          scaffoldBackgroundColor: const Color(0xFF0D1120),
          useMaterial3: true,
        ),
        home: const Home(),
      );
}

class Home extends StatefulWidget {
  const Home({super.key});

  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  late final FlutterV2ray v2ray;
  V2RayStatus? status;
  List<String> links = [];
  List<String> names = [];
  int sel = 0;
  int tab = 0;
  final ctrl = TextEditingController();

  bool get on => status?.state == 'CONNECTED';

  @override
  void initState() {
    super.initState();
    v2ray = FlutterV2ray(onStatusChanged: (s) {
      if (mounted) setState(() => status = s);
    });
    v2ray.initializeV2Ray();
    load();
  }

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    links = p.getStringList('links') ?? [];
    sel = p.getInt('sel') ?? 0;
    if (sel >= links.length) sel = 0;
    names = links.map(nameOf).toList();
    if (mounted) setState(() {});
  }

  Future<void> save() async {
    final p = await SharedPreferences.getInstance();
    await p.setStringList('links', links);
    await p.setInt('sel', sel);
  }

  String nameOf(String l) {
    try {
      final r = FlutterV2ray.parseFromURL(l).remark;
      return r.isEmpty ? 'Server' : r;
    } catch (_) {
      return 'Server';
    }
  }

  void toast(String m) => ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(m)));

  Future<void> add() async {
    int n = 0;
    for (final line in ctrl.text.split('\n')) {
      final l = line.trim();
      if (RegExp(r'^(vless|vmess|trojan|ss)://', caseSensitive: false)
          .hasMatch(l)) {
        links.add(l);
        names.add(nameOf(l));
        n++;
      }
    }
    if (n == 0) {
      toast('কোনো সঠিক লিংক পাওয়া যায়নি');
      return;
    }
    ctrl.clear();
    await save();
    setState(() {});
    toast('$n টি সার্ভার যোগ হয়েছে');
  }

  Future<void> toggle() async {
    if (on) {
      v2ray.stopV2Ray();
      return;
    }
    if (links.isEmpty) {
      setState(() => tab = 1);
      toast('আগে একটা লিংক ইমপোর্ট করুন');
      return;
    }
    try {
      final parser = FlutterV2ray.parseFromURL(links[sel]);
      if (await v2ray.requestPermission()) {
        v2ray.startV2Ray(
          remark: parser.remark,
          config: parser.getFullConfiguration(),
          blockedApps: null,
          bypassSubnets: null,
          proxyOnly: false,
        );
      }
    } catch (e) {
      toast('লিংকটি ঠিক নয়: $e');
    }
  }

  String fmt(num b) {
    const u = ['B/s', 'KB/s', 'MB/s', 'GB/s'];
    double v = b.toDouble();
    int i = 0;
    while (v >= 1024 && i < 3) {
      v /= 1024;
      i++;
    }
    return '${v.toStringAsFixed(i == 0 ? 0 : 1)} ${u[i]}';
  }

  Widget card(Widget child) => Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFF161B30),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFF2A3157)),
        ),
        child: child,
      );

  Widget stat(String label, String value) => Expanded(
        child: card(Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(color: Colors.white54)),
            const SizedBox(height: 4),
            Text(value,
                style: const TextStyle(
                    fontSize: 18, fontWeight: FontWeight.w700)),
          ],
        )),
      );

  Widget home() {
    final c = on ? const Color(0xFF4FD6A0) : const Color(0xFFFF6B7A);
    return ListView(padding: const EdgeInsets.all(16), children: [
      Row(children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            gradient: const LinearGradient(
                colors: [Color(0xFF7C8CFF), Color(0xFFB06CFF)]),
          ),
          child: const Icon(Icons.verified_user, color: Colors.white),
        ),
        const SizedBox(width: 12),
        const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('PmgSakil',
              style: TextStyle(fontSize: 21, fontWeight: FontWeight.w700)),
          Text('5G FREE VPN', style: TextStyle(color: Colors.white54)),
        ]),
      ]),
      const SizedBox(height: 20),
      card(Column(children: [
        Text(on ? 'Connected' : 'Disconnected',
            style: TextStyle(color: c, fontWeight: FontWeight.w600)),
        const SizedBox(height: 20),
        GestureDetector(
          onTap: toggle,
          child: Container(
            width: 170,
            height: 170,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFF1F2542),
              border: Border.all(color: c, width: 6),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.power_settings_new, size: 48, color: c),
                const SizedBox(height: 6),
                Text(on ? 'Tap to stop' : 'Connect'),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Text(
          links.isEmpty
              ? 'আগে একটা কনফিগ ইমপোর্ট করুন'
              : names[sel],
          style: const TextStyle(color: Colors.white54),
        ),
      ])),
      Row(children: [
        stat('Download', fmt(status?.downloadSpeed ?? 0)),
        const SizedBox(width: 12),
        stat('Upload', fmt(status?.uploadSpeed ?? 0)),
      ]),
      Row(children: [
        stat('Session', status?.duration ?? '00:00:00'),
        const SizedBox(width: 12),
        stat('Server', links.isEmpty ? '–' : '${sel + 1} / ${links.length}'),
      ]),
    ]);
  }

  Widget configs() {
    return ListView(padding: const EdgeInsets.all(16), children: [
      const Text('Configs',
          style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700)),
      const SizedBox(height: 14),
      card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('লিংক পেস্ট করুন (vless://, vmess://, trojan://, ss://)',
            style: TextStyle(color: Colors.white54)),
        const SizedBox(height: 8),
        TextField(
          controller: ctrl,
          minLines: 3,
          maxLines: 6,
          decoration: const InputDecoration(border: OutlineInputBorder()),
        ),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(
            child: OutlinedButton(
              onPressed: () async {
                final d = await Clipboard.getData('text/plain');
                if (d?.text != null) ctrl.text = d!.text!;
              },
              child: const Text('পেস্ট'),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: FilledButton(onPressed: add, child: const Text('যোগ করুন')),
          ),
        ]),
      ])),
      Text('Servers · ${links.length}',
          style: const TextStyle(fontWeight: FontWeight.w600)),
      const SizedBox(height: 8),
      for (int i = 0; i < links.length; i++)
        Container(
          margin: const EdgeInsets.only(bottom: 10),
          decoration: BoxDecoration(
            color: const Color(0xFF161B30),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
                color: i == sel
                    ? const Color(0xFF7C8CFF)
                    : const Color(0xFF2A3157)),
          ),
          child: ListTile(
            title: Text(names[i]),
            subtitle: Text(links[i].split('://').first.toUpperCase()),
            onTap: () async {
              if (on) v2ray.stopV2Ray();
              setState(() => sel = i);
              await save();
            },
            trailing: IconButton(
              icon: const Icon(Icons.delete_outline),
              onPressed: () async {
                if (on) v2ray.stopV2Ray();
                links.removeAt(i);
                names.removeAt(i);
                if (sel >= links.length) sel = 0;
                await save();
                setState(() {});
              },
            ),
          ),
        ),
    ]);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(child: tab == 0 ? home() : configs()),
        bottomNavigationBar: NavigationBar(
          selectedIndex: tab,
          onDestinationSelected: (i) => setState(() => tab = i),
          destinations: const [
            NavigationDestination(icon: Icon(Icons.home_outlined), label: 'Home'),
            NavigationDestination(icon: Icon(Icons.dns_outlined), label: 'Configs'),
          ],
        ),
      );
}
