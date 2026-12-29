import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'sab_features.dart';
Widget sabFeaturesTile(BuildContext context) {
  return ListTile(
    leading: const Icon(Icons.auto_awesome),
    title: const Text('Sab Features'),
    subtitle: const Text('Status, Group, Voice, Dark Mode'),
    onTap: () {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const SabFeaturesPage()),
      );
    },
  );
}
// ---------- 4. Urdu Language ----------
final urduNotifier = ValueNotifier<bool>(false);
String tr(String en, String ur) => urduNotifier.value ? ur : en;

// ---------- 1. Pin Chat ----------
Future<Set<String>> loadPinned() async {
  final p = await SharedPreferences.getInstance();
  return (p.getStringList('pinned') ?? []).toSet();
}

Future<bool> togglePin(String id) async {
  final p = await SharedPreferences.getInstance();
  final s = (p.getStringList('pinned') ?? []).toSet();
  final pinned = !s.contains(id);
  pinned ? s.add(id) : s.remove(id);
  await p.setStringList('pinned', s.toList());
  return pinned;
}

// ---------- 5. Message Copy / Delete ----------
void showMessageActions(BuildContext context, String text, VoidCallback onDelete) {
  showModalBottomSheet(
    context: context,
    builder: (_) => SafeArea(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        ListTile(
          leading: const Icon(Icons.copy),
          title: Text(tr('Copy', 'Copy Karo')),
          onTap: () {
            Clipboard.setData(ClipboardData(text: text));
            Navigator.pop(context);
          },
        ),
        ListTile(
          leading: const Icon(Icons.delete, color: Colors.red),
          title: Text(tr('Delete', 'Delete Karo')),
          onTap: () {
            Navigator.pop(context);
            onDelete();
          },
        ),
      ]),
    ),
  );
}

// ---------- 3. Backup Chats ----------
Future<void> backupChats(BuildContext context, String data) async {
  final p = await SharedPreferences.getInstance();
  await p.setString('backup', data);
  await Clipboard.setData(ClipboardData(text: data));
  if (!context.mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(tr('Backup saved and copied', 'Backup save aur copy ho gaya'))),
  );
}

// ---------- 2. App Lock ----------
Future<void> showSetPin(BuildContext context) async {
  final c = TextEditingController();
  await showDialog(
    context: context,
    builder: (_) => AlertDialog(
      title: Text(tr('Set PIN', 'PIN Lagao')),
      content: TextField(
        controller: c,
        keyboardType: TextInputType.number,
        obscureText: true,
        maxLength: 4,
        decoration: const InputDecoration(hintText: '1234'),
      ),
      actions: [
        TextButton(
          onPressed: () async {
            final p = await SharedPreferences.getInstance();
            if (c.text.length == 4) {
              await p.setString('app_pin', c.text);
            } else {
              await p.remove('app_pin');
            }
            if (context.mounted) Navigator.pop(context);
          },
          child: Text(tr('Save', 'Save Karo')),
        ),
      ],
    ),
  );
}

class AppLockGate extends StatefulWidget {
  final Widget child;
  const AppLockGate({super.key, required this.child});
  @override
  State<AppLockGate> createState() => _AppLockGateState();
}

class _AppLockGateState extends State<AppLockGate> {
  String? pin;
  bool unlocked = false;
  final c = TextEditingController();

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) {
      setState(() => pin = p.getString('app_pin'));
    });
  }

  @override
  Widget build(BuildContext context) {
    if (pin == null || unlocked) return widget.child;
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.lock, size: 60),
            const SizedBox(height: 16),
            TextField(
              controller: c,
              keyboardType: TextInputType.number,
              obscureText: true,
              maxLength: 4,
              textAlign: TextAlign.center,
              decoration: InputDecoration(hintText: tr('Enter PIN', 'PIN Likho')),
            ),
            ElevatedButton(
              onPressed: () => setState(() => unlocked = c.text == pin),
              child: Text(tr('Unlock', 'Kholo')),
            ),
          ]),
        ),
      ),
    );
  }
}
