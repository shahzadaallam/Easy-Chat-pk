import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';
import 'package:audioplayers/audioplayers.dart';

class SabFeaturesPage extends StatefulWidget {
  const SabFeaturesPage({super.key});
  @override
  State<SabFeaturesPage> createState() => _SabFeaturesPageState();
}

class _SabFeaturesPageState extends State<SabFeaturesPage> {
  bool dark = false;
  List<dynamic> statuses = [];
  List<dynamic> groups = [];

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<File> dataFile() async {
    final dir = await getApplicationDocumentsDirectory();
    return File('${dir.path}/sab_features.json');
  }

  Future<void> load() async {
    try {
      final f = await dataFile();
      if (await f.exists()) {
        final data = jsonDecode(await f.readAsString());
        setState(() {
          dark = data['dark'] ?? false;
          statuses = data['statuses'] ?? [];
          groups = data['groups'] ?? [];
        });
      }
    } catch (_) {}
  }

  Future<void> save() async {
    final f = await dataFile();
    await f.writeAsString(jsonEncode({
      'dark': dark,
      'statuses': statuses,
      'groups': groups,
    }));
  }

  void addStatus() {
    final c = TextEditingController();
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Status likho'),
        content: TextField(controller: c, autofocus: true),
        actions: [
          TextButton(
            onPressed: () {
              if (c.text.trim().isNotEmpty) {
                setState(() => statuses.insert(0, {
                      'text': c.text.trim(),
                      'time': DateTime.now().toString(),
                    }));
                save();
              }
              Navigator.pop(context);
            },
            child: const Text('Lagao'),
          ),
        ],
      ),
    );
  }

  void addGroup() {
    final c = TextEditingController();
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Group ka naam'),
        content: TextField(controller: c, autofocus: true),
        actions: [
          TextButton(
            onPressed: () {
              if (c.text.trim().isNotEmpty) {
                setState(() => groups.add({
                      'name': c.text.trim(),
                      'messages': [],
                    }));
                save();
              }
              Navigator.pop(context);
            },
            child: const Text('Banao'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: dark ? ThemeData.dark() : ThemeData.light(),
      child: Scaffold(
        appBar: AppBar(title: const Text('Sab Features')),
        body: ListView(
          children: [
            SwitchListTile(
              title: const Text('Dark Mode'),
              value: dark,
              onChanged: (v) {
                setState(() => dark = v);
                save();
              },
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.circle_outlined),
              title: const Text('Mera Status'),
              subtitle: Text(statuses.isEmpty
                  ? 'Status lagane ke liye tap karo'
                  : statuses.first['text']),
              onTap: addStatus,
            ),
            ...statuses.map((s) => ListTile(
                  leading: const CircleAvatar(child: Icon(Icons.person)),
                  title: Text(s['text']),
                )),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.group_add),
              title: const Text('Naya Group Banao'),
              onTap: addGroup,
            ),
            ...groups.asMap().entries.map((e) => ListTile(
                  leading: const CircleAvatar(child: Icon(Icons.group)),
                  title: Text(e.value['name']),
                  subtitle: Text('${(e.value['messages'] as List).length} messages'),
                  onTap: () async {
                    await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => GroupChatPage(
                          group: e.value,
                          onSave: save,
                        ),
                      ),
                    );
                    setState(() {});
                  },
                )),
          ],
        ),
      ),
    );
  }
}

class GroupChatPage extends StatefulWidget {
  final Map group;
  final Future<void> Function() onSave;
  const GroupChatPage({super.key, required this.group, required this.onSave});
  @override
  State<GroupChatPage> createState() => _GroupChatPageState();
}

class _GroupChatPageState extends State<GroupChatPage> {
  final controller = TextEditingController();
  final recorder = AudioRecorder();
  final player = AudioPlayer();
  bool recording = false;
  String? replyTo;

  List get messages => widget.group['messages'] as List;

  void sendText() {
    if (controller.text.trim().isEmpty) return;
    setState(() {
      messages.add({
        'text': controller.text.trim(),
        'reply': replyTo,
        'reaction': '',
        'voice': null,
      });
      controller.clear();
      replyTo = null;
    });
    widget.onSave();
  }

  Future<void> toggleVoice() async {
    if (recording) {
      final path = await recorder.stop();
      setState(() => recording = false);
      if (path != null) {
        setState(() => messages.add({
              'text': 'Voice note',
              'reply': replyTo,
              'reaction': '',
              'voice': path,
            }));
        replyTo = null;
        widget.onSave();
      }
    } else {
      if (await recorder.hasPermission()) {
        final dir = await getApplicationDocumentsDirectory();
        final path =
            '${dir.path}/voice_${DateTime.now().millisecondsSinceEpoch}.m4a';
        await recorder.start(const RecordConfig(), path: path);
        setState(() => recording = true);
      }
    }
  }

  void longPressMessage(int i) {
    showModalBottomSheet(
      context: context,
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: ['❤️', '👍', '😂', '😮', '😢'].map((emoji) {
                return IconButton(
                  icon: Text(emoji, style: const TextStyle(fontSize: 26)),
                  onPressed: () {
                    setState(() => messages[i]['reaction'] = emoji);
                    widget.onSave();
                    Navigator.pop(context);
                  },
                );
              }).toList(),
            ),
            ListTile(
              leading: const Icon(Icons.reply),
              title: const Text('Reply'),
              onTap: () {
                setState(() => replyTo = messages[i]['text']);
                Navigator.pop(context);
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    recorder.dispose();
    player.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.group['name'])),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              itemCount: messages.length,
              itemBuilder: (_, i) {
                final m = messages[i];
                return GestureDetector(
                  onLongPress: () => longPressMessage(i),
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: Container(
                      margin: const EdgeInsets.all(6),
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.green.shade100,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (m['reply'] != null)
                            Text('↩ ${m['reply']}',
                                style: const TextStyle(
                                    color: Colors.black54, fontSize: 12)),
                          if (m['voice'] != null)
                            IconButton(
                              icon: const Icon(Icons.play_arrow),
                              onPressed: () =>
                                  player.play(DeviceFileSource(m['voice'])),
                            )
                          else
                            Text(m['text']),
                          if ((m['reaction'] ?? '').isNotEmpty)
                            Text(m['reaction']),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          if (replyTo != null)
            ListTile(
              title: Text('Reply: $replyTo'),
              trailing: IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => setState(() => replyTo = null),
              ),
            ),
          Row(
            children: [
              IconButton(
                icon: Icon(recording ? Icons.stop : Icons.mic,
                    color: recording ? Colors.red : null),
                onPressed: toggleVoice,
              ),
              Expanded(
                child: TextField(
                  controller: controller,
                  decoration: const InputDecoration(hintText: 'Message likho'),
                ),
              ),
              IconButton(icon: const Icon(Icons.send), onPressed: sendText),
            ],
          ),
        ],
      ),
    );
  }
}
