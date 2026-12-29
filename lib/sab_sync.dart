import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'package:audioplayers/audioplayers.dart';

class SabSyncPage extends StatefulWidget {
  final String dbUrl;
  final String myPhone;
  final String myName;
  const SabSyncPage({super.key, required this.dbUrl, required this.myPhone, required this.myName});
  @override
  State<SabSyncPage> createState() => _SabSyncPageState();
}

class _SabSyncPageState extends State<SabSyncPage> {
  final statusC = TextEditingController();
  final groupC = TextEditingController();
  final toC = TextEditingController();
  final msgC = TextEditingController();
  List users = [], statuses = [], groups = [], messages = [], voices = [];
  String myPhoto = '';
  int lastInbox = -1;
  Timer? timer;
  final player = AudioPlayer();

  Uri u(String p) => Uri.parse('${widget.dbUrl}/$p.json');

  Future<dynamic> getJ(String p) async {
    final r = await http.get(u(p));
    return r.body == 'null' ? null : jsonDecode(r.body);
  }

  List toList(dynamic d) {
    if (d is! Map) return [];
    return d.entries.map((e) => {'_key': e.key, ...Map<String, dynamic>.from(e.value)}).toList()
      ..sort((a, b) => (b['time'] ?? 0).compareTo(a['time'] ?? 0));
  } 

  Future<void> presence(bool online, [String typing = '']) async {
    await http.patch(u('users/${widget.myPhone}'), body: jsonEncode({
      'name': widget.myName, 'phone': widget.myPhone, 'online': online,
      'typingTo': typing, 'lastSeen': DateTime.now().millisecondsSinceEpoch,
      if (myPhoto.isNotEmpty) 'photo': myPhoto,
    }));
  }

  Future<void> load() async {
    try {
      final a = await getJ('users');
      final b = await getJ('statuses');
      final c = await getJ('groups');
      final d = await getJ('messages');
      final e = await getJ('voices');
      if (!mounted) return;
      setState(() {
        users = toList(a); statuses = toList(b); groups = toList(c);
        messages = toList(d); voices = toList(e);
        final me = users.where((x) => x['phone'] == widget.myPhone);
        if (me.isNotEmpty && (me.first['photo'] ?? '').toString().isNotEmpty) myPhoto = me.first['photo'];
      });
      final inbox = messages.where((m) => m['to'] == widget.myPhone).length;
      if (lastInbox >= 0 && inbox > lastInbox && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('🔔 Naya message aaya hai!')));
      }
      lastInbox = inbox;
    } catch (_) {}
  }

  @override
  void initState() {
    super.initState();
    presence(true);
    load();
    timer = Timer.periodic(const Duration(seconds: 8), (_) { presence(true); load(); });
  }

  @override
  void dispose() { timer?.cancel(); presence(false); super.dispose(); }

  Future<void> pickPhoto() async {
    final x = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 30, maxWidth: 400);
    if (x == null) return;
    myPhoto = base64Encode(await x.readAsBytes());
    await presence(true);
    setState(() {});
    load();
  }

  Future<void> post(String path, Map body) async {
    await http.post(u(path), body: jsonEncode({...body, 'time': DateTime.now().millisecondsSinceEpoch}));
    load();
  }

  Future<void> editMsg(Map m) async {
    final c = TextEditingController(text: m['text']);
    final ok = await showDialog<bool>(context: context, builder: (_) => AlertDialog(
      title: const Text('Message edit karo'),
      content: TextField(controller: c),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
        ElevatedButton(onPressed: () => Navigator.pop(context, true), child: const Text('Save')),
      ]));
    if (ok == true) {
      await http.patch(u('messages/${m['_key']}'), body: jsonEncode({'text': c.text, 'edited': true}));
      load();
    }
  }

  Future<void> pickVoice() async {
    final r = await FilePicker.platform.pickFiles(type: FileType.audio, withData: true);
    if (r == null || r.files.single.bytes == null) return;
    await post('voices', {'from': widget.myPhone, 'name': widget.myName, 'audio': base64Encode(r.files.single.bytes!)});
  }

  Widget head(String t) => Padding(padding: const EdgeInsets.only(top: 18, bottom: 6),
      child: Text(t, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)));

  @override
  Widget build(BuildContext context) {
    final mine = messages.where((m) => m['from'] == widget.myPhone).toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Sab Sync Features')),
      body: ListView(padding: const EdgeInsets.all(14), children: [
        Row(children: [
          CircleAvatar(radius: 34, backgroundImage: myPhoto.isEmpty ? null : MemoryImage(base64Decode(myPhoto)),
              child: myPhoto.isEmpty ? const Icon(Icons.person, size: 34) : null),
          const SizedBox(width: 12),
          Expanded(child: Text('${widget.myName}\n${widget.myPhone}')),
          ElevatedButton(onPressed: pickPhoto, child: const Text('Photo lagao')),
        ]),
        head('🟢 Online / Typing'),
        if (users.isEmpty) const Text('Abhi koi user nahi'),
        ...users.map((x) => ListTile(
          leading: Icon(Icons.circle, size: 13, color: x['online'] == true ? Colors.green : Colors.grey),
          title: Text('${x['name'] ?? ''} (${x['phone'] ?? ''})'),
          subtitle: Text((x['typingTo'] ?? '').toString().isNotEmpty ? '✍️ typing...' : (x['online'] == true ? 'online' : 'offline')),
        )),
        head('📸 Status (sab ko nazar aayega)'),
        Row(children: [
          Expanded(child: TextField(controller: statusC, decoration: const InputDecoration(hintText: 'Status likho'))),
          ElevatedButton(onPressed: () { post('statuses', {'from': widget.myPhone, 'name': widget.myName, 'text': statusC.text}); statusC.clear(); }, child: const Text('Lagao')),
        ]),
        ...statuses.map((s) => ListTile(title: Text(s['text'] ?? ''), subtitle: Text(s['name'] ?? ''))),
        head('👥 Group (sab ko nazar aayega)'),
        Row(children: [
          Expanded(child: TextField(controller: groupC, decoration: const InputDecoration(hintText: 'Group ka naam'))),
          ElevatedButton(onPressed: () { post('groups', {'from': widget.myPhone, 'name': groupC.text}); groupC.clear(); }, child: const Text('Banao')),
        ]),
        ...groups.map((g) => ListTile(leading: const Icon(Icons.group), title: Text(g['name'] ?? ''))),
        head('💬 Message bhejo'),
        TextField(controller: toC, keyboardType: TextInputType.phone, decoration: const InputDecoration(hintText: 'Samne walay ka number')),
        Row(children: [
          Expanded(child: TextField(controller: msgC, decoration: const InputDecoration(hintText: 'Message likho'),
              onChanged: (v) => presence(true, v.isEmpty ? '' : toC.text))),
          ElevatedButton(onPressed: () {
            post('messages', {'from': widget.myPhone, 'to': toC.text.trim(), 'text': msgC.text, 'edited': false});
            msgC.clear(); presence(true);
          }, child: const Text('Bhejo')),
        ]),
        head('✏️ Mere messages (edit / delete)'),
        ...mine.map((m) => ListTile(
          title: Text('${m['text']}${m['edited'] == true ? ' (edited)' : ''}'),
          subtitle: Text('To: ${m['to']}'),
          trailing: Row(mainAxisSize: MainAxisSize.min, children: [
            IconButton(icon: const Icon(Icons.edit), onPressed: () => editMsg(m)),
            IconButton(icon: const Icon(Icons.delete), onPressed: () async {
              await http.delete(u('messages/${m['_key']}')); load();
            }),
          ]),
        )),
        head('🎤 Voice (sab ko nazar aayegi)'),
        ElevatedButton(onPressed: pickVoice, child: const Text('Voice file chuno aur bhejo')),
        ...voices.map((v) => ListTile(
          leading: const Icon(Icons.play_arrow),
          title: Text('Voice: ${v['name'] ?? ''}'),
          onTap: () => player.play(BytesSource(base64Decode(v['audio']))),
        )),
        const SizedBox(height: 20),
        const Text('Note: Notification abhi app khuli ho to aayegi. App band ho to ghanti ke liye alag Firebase setup lagega, wo is ke baad karenge.'),
      ]),
    );
  }
}
