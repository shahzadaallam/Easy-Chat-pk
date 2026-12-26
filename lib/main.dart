import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:flutter/material.dart';

void main() {
  runApp(MyApp());
}

String myName = 'Mera Naam';
String myPhone = '03404315758';
String myAbout = 'Hey there! I am using Easy Chat PK';
String myStatus = 'Tap to add status update';
String myId = Random().nextInt(999999999).toString();
ValueNotifier<bool> darkMode = ValueNotifier(false);
const String dbUrl = 'https://easy-chat-pk-default-rtdb.firebaseio.com';

// [naam, number, last message, time]
List<List<String>> allChats = [
  ['Dost', '03485213628', 'Chat shuru karo', 'Abhi'],
  ['Ahmed Bro', '', 'Assalam o Alaikum', '10:30 AM'],
  ['Ali', '', 'Call kar lo', '9:15 AM'],
  ['Family Group', '', 'Khana kha liya?', 'Kal'],
];

Future<String> httpGet(String path) async {
  final client = HttpClient();
  final req = await client.getUrl(Uri.parse(dbUrl + path));
  final res = await req.close();
  final body = await res.transform(utf8.decoder).join();
  client.close();
  return body;
}

Future<void> httpSend(String method, String path, Object data) async {
  try {
    final client = HttpClient();
    final req = await client.openUrl(method, Uri.parse(dbUrl + path));
    req.headers.contentType = ContentType.json;
    req.write(jsonEncode(data));
    final res = await req.close();
    await res.drain();
    client.close();
  } catch (e) {}
}

Future<void> setOnline() async {
  if (myPhone.isEmpty) return;
  await httpSend('PUT', '/presence/' + myPhone + '.json', {
    'name': myName,
    'time': DateTime.now().millisecondsSinceEpoch,
  });
}

class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: darkMode,
      builder: (context, isDark, child) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: ThemeData.light(),
          darkTheme: ThemeData.dark(),
          themeMode: isDark ? ThemeMode.dark : ThemeMode.light,
          home: HomePage(),
        );
      },
    );
  }
}

class HomePage extends StatefulWidget {
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  Timer? timer;

  @override
  void initState() {
    super.initState();
    setOnline();
    timer = Timer.periodic(Duration(seconds: 10), (_) => setOnline());
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  void addContact() {
    final nameC = TextEditingController();
    final phoneC = TextEditingController();
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text('Naya Contact'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameC,
                decoration: InputDecoration(hintText: 'Dost ka naam'),
              ),
              TextField(
                controller: phoneC,
                keyboardType: TextInputType.phone,
                decoration: InputDecoration(hintText: 'Dost ka number 03xxxxxxxxx'),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                if (nameC.text.trim().isNotEmpty) {
                  setState(() {
                    allChats.insert(0, [
                      nameC.text.trim(),
                      phoneC.text.trim(),
                      'Chat shuru karo',
                      'Abhi',
                    ]);
                  });
                }
                Navigator.pop(dialogContext);
              },
              child: Text('Add Karo'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: Color(0xFF075E54),
          title: Text('Easy Chat PK', style: TextStyle(color: Colors.white)),
          actions: [
            PopupMenuButton<String>(
              icon: Icon(Icons.more_vert, color: Colors.white),
              onSelected: (v) async {
                if (v == 'd') {
                  darkMode.value = !darkMode.value;
                } else {
                  await Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => ProfilePage()),
                  );
                  setOnline();
                  setState(() {});
                }
              },
              itemBuilder: (_) => [
                PopupMenuItem(value: 'p', child: Text('Profile')),
                PopupMenuItem(
                  value: 'd',
                  child: Text(darkMode.value ? 'Light Mode' : 'Dark Mode'),
                ),
              ],
            ),
          ],
          bottom: TabBar(
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white70,
            indicatorColor: Colors.white,
            tabs: [Tab(text: 'CHATS'), Tab(text: 'STATUS'), Tab(text: 'CALLS')],
          ),
        ),
        body: TabBarView(children: [ChatsTab(), StatusTab(), CallsTab()]),
        floatingActionButton: FloatingActionButton(
          backgroundColor: Color(0xFF25D366),
          onPressed: addContact,
          child: Icon(Icons.person_add, color: Colors.white),
        ),
      ),
    );
  }
}

class ProfilePage extends StatefulWidget {
  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final n = TextEditingController(text: myName);
  final a = TextEditingController(text: myAbout);
  final p = TextEditingController(text: myPhone);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Color(0xFF075E54),
        title: Text('Profile', style: TextStyle(color: Colors.white)),
        iconTheme: IconThemeData(color: Colors.white),
      ),
      body: Padding(
        padding: EdgeInsets.all(20),
        child: Column(
          children: [
            CircleAvatar(
              radius: 55,
              backgroundColor: Color(0xFF25D366),
              child: Text(
                myName.isEmpty ? '?' : myName[0].toUpperCase(),
                style: TextStyle(fontSize: 45, color: Colors.white),
              ),
            ),
            SizedBox(height: 25),
            TextField(
              controller: n,
              decoration: InputDecoration(
                labelText: 'Apna naam',
                border: OutlineInputBorder(),
              ),
            ),
            SizedBox(height: 15),
            TextField(
              controller: p,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(
                labelText: 'Mobile number',
                border: OutlineInputBorder(),
              ),
            ),
            SizedBox(height: 15),
            TextField(
              controller: a,
              decoration: InputDecoration(
                labelText: 'About',
                border: OutlineInputBorder(),
              ),
            ),
            SizedBox(height: 25),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Color(0xFF075E54)),
              onPressed: () {
                myName = n.text;
                myPhone = p.text.trim();
                myAbout = a.text;
                Navigator.pop(context);
              },
              child: Text('Save', style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }
}

class ChatsTab extends StatefulWidget {
  @override
  State<ChatsTab> createState() => _ChatsTabState();
}

class _ChatsTabState extends State<ChatsTab> {
  String search = '';

  void deleteChat(List<String> chat) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text('Chat Delete Karen?'),
          content: Text(chat[0] + ' ki chat delete ho jayegi.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                setState(() {
                  allChats.remove(chat);
                });
                Navigator.pop(dialogContext);
              },
              child: Text('Delete', style: TextStyle(color: Colors.red)),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final chats = allChats.where((c) {
      return c[0].toLowerCase().contains(search.toLowerCase()) ||
          c[1].contains(search);
    }).toList();

    return Column(
      children: [
        Padding(
          padding: EdgeInsets.all(10),
          child: TextField(
            onChanged: (v) {
              setState(() {
                search = v;
              });
            },
            decoration: InputDecoration(
              hintText: 'Search karo...',
              prefixIcon: Icon(Icons.search),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(25),
              ),
            ),
          ),
        ),
        Expanded(
          child: chats.isEmpty
              ? Center(child: Text('Koi chat nahi hai'))
              : ListView.builder(
                  itemCount: chats.length,
                  itemBuilder: (context, i) {
                    return ListTile(
                      leading: CircleAvatar(
                        backgroundColor: Color(0xFF25D366),
                        child: Text(
                          chats[i][0][0].toUpperCase(),
                          style: TextStyle(color: Colors.white),
                        ),
                      ),
                      title: Text(
                        chats[i][0],
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Text(
                        chats[i][1].isEmpty
                            ? chats[i][2]
                            : chats[i][1] + ' • ' + chats[i][2],
                      ),
                      trailing: Text(
                        chats[i][3],
                        style: TextStyle(color: Colors.green),
                      ),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => ChatScreen(
                              name: chats[i][0],
                              phone: chats[i][1],
                            ),
                          ),
                        );
                      },
                      onLongPress: () => deleteChat(chats[i]),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class StatusTab extends StatefulWidget {
  @override
  State<StatusTab> createState() => _StatusTabState();
}

class _StatusTabState extends State<StatusTab> {
  void addStatus() {
    final c = TextEditingController();
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text('Apna Status Likho'),
          content: TextField(
            controller: c,
            decoration: InputDecoration(hintText: 'Aaj ka din acha hai'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                setState(() {
                  myStatus = c.text;
                });
                Navigator.pop(dialogContext);
              },
              child: Text('Lagao'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      children: [
        ListTile(
          leading: CircleAvatar(
            backgroundColor: Color(0xFF25D366),
            child: Icon(Icons.add, color: Colors.white),
          ),
          title: Text(myName, style: TextStyle(fontWeight: FontWeight.bold)),
          subtitle: Text(myStatus),
          onTap: addStatus,
        ),
        Divider(),
        ListTile(
          leading: CircleAvatar(
            backgroundColor: Colors.teal,
            child: Text('D', style: TextStyle(color: Colors.white)),
          ),
          title: Text('Dost'),
          subtitle: Text('03485213628'),
        ),
      ],
    );
  }
}

class CallsTab extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ListView(
      children: [
        ListTile(
          leading: CircleAvatar(
            backgroundColor: Colors.teal,
            child: Text('D', style: TextStyle(color: Colors.white)),
          ),
          title: Text('Dost'),
          subtitle: Text('03485213628'),
          trailing: Icon(Icons.call, color: Color(0xFF075E54)),
        ),
      ],
    );
  }
}

class Msg {
  final String key;
  final String text;
  final String sender;
  final String senderPhone;
  final int time;
  final bool seen;
  Msg(this.key, this.text, this.sender, this.senderPhone, this.time, this.seen);
}

class ChatScreen extends StatefulWidget {
  final String name;
  final String phone;
  ChatScreen({required this.name, required this.phone});
  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  List<Msg> messages = [];
  final TextEditingController controller = TextEditingController();
  bool showEmoji = false;
  bool otherTyping = false;
  String presenceText = 'online';
  Timer? timer;

  final List<String> emojis = [
    '😀', '😂', '😍', '😎', '😢', '😡',
    '👍', '👎', '❤️', '🔥', '🎉', '🙏',
    '😴', '🤔', '👏', '💯', '😅', '🥰',
  ];

  String room() {
    if (widget.phone.isNotEmpty && myPhone.isNotEmpty) {
      final pair = [myPhone, widget.phone]..sort();
      return pair[0] + '_' + pair[1];
    }
    return widget.name.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '_');
  }

  @override
  void initState() {
    super.initState();
    loadAll();
    timer = Timer.periodic(Duration(seconds: 2), (_) => loadAll());
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  Future<void> loadAll() async {
    await loadMessages();
    await loadTyping();
    await loadPresence();
  }

  Future<void> loadMessages() async {
    try {
      final body = await httpGet('/chats/' + room() + '.json');
      if (body == 'null' || body.isEmpty) return;
      final data = jsonDecode(body) as Map<String, dynamic>;
      final list = <Msg>[];
      data.forEach((key, value) {
        final m = Msg(
          key,
          value['text'] ?? '',
          value['sender'] ?? '',
          value['senderPhone'] ?? '',
          value['time'] ?? 0,
          value['seen'] ?? false,
        );
        list.add(m);
        if (m.senderPhone != myPhone && !m.seen) {
          httpSend('PUT', '/chats/' + room() + '/' + key + '/seen.json', true);
        }
      });
      list.sort((a, b) => a.time.compareTo(b.time));
      if (mounted) {
        setState(() {
          messages = list;
        });
      }
    } catch (e) {}
  }

  Future<void> loadTyping() async {
    try {
      final body = await httpGet('/typing/' + room() + '.json');
      if (body == 'null' || body.isEmpty) return;
      final data = jsonDecode(body) as Map<String, dynamic>;
      bool typing = false;
      final now = DateTime.now().millisecondsSinceEpoch;
      data.forEach((key, value) {
        if (key != myPhone && now - (value['time'] ?? 0) < 4000) {
          typing = true;
        }
      });
      if (mounted) {
        setState(() {
          otherTyping = typing;
        });
      }
    } catch (e) {}
  }

  Future<void> loadPresence() async {
    if (widget.phone.isEmpty) return;
    try {
      final body = await httpGet('/presence/' + widget.phone + '.json');
      if (body == 'null' || body.isEmpty) {
        if (mounted) {
          setState(() {
            presenceText = 'last seen recently';
          });
        }
        return;
      }
      final data = jsonDecode(body);
      final last = data['time'] ?? 0;
      final diff = DateTime.now().millisecondsSinceEpoch - last;
      String text;
      if (diff < 20000) {
        text = 'online';
      } else {
        final t = DateTime.fromMillisecondsSinceEpoch(last);
        text = 'last seen ' + TimeOfDay.fromDateTime(t).format(context);
      }
      if (mounted) {
        setState(() {
          presenceText = text;
        });
      }
    } catch (e) {}
  }

  void sendTyping() {
    httpSend('PUT', '/typing/' + room() + '/' + myPhone + '.json', {
      'name': myName,
      'time': DateTime.now().millisecondsSinceEpoch,
    });
  }

  Future<void> send() async {
    final text = controller.text.trim();
    if (text.isEmpty) return;
    controller.clear();
    setState(() {
      showEmoji = false;
    });
    await httpSend('POST', '/chats/' + room() + '.json', {
      'text': text,
      'sender': myName,
      'senderPhone': myPhone,
      'time': DateTime.now().millisecondsSinceEpoch,
      'seen': false,
    });
    loadMessages();
  }

  void deleteMsg(Msg m) {
    if (m.senderPhone != myPhone) return;
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text('Delete for everyone?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text('Cancel'),
            ),
            TextButton(
              onPressed: () async {
                Navigator.pop(dialogContext);
                await httpSend(
                  'DELETE',
                  '/chats/' + room() + '/' + m.key + '.json',
                  {},
                );
                loadMessages();
              },
              child: Text('Delete', style: TextStyle(color: Colors.red)),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Color(0xFF075E54),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.name, style: TextStyle(color: Colors.white)),
            Text(
              otherTyping ? 'typing...' : presenceText,
              style: TextStyle(color: Colors.white70, fontSize: 12),
            ),
          ],
        ),
        iconTheme: IconThemeData(color: Colors.white),
      ),
      body: Column(
        children: [
          Expanded(
            child: messages.isEmpty
                ? Center(child: Text('Pehla message bhejo'))
                : ListView.builder(
                    padding: EdgeInsets.all(12),
                    itemCount: messages.length,
                    itemBuilder: (context, i) {
                      final isMe = messages[i].senderPhone == myPhone;
                      final t = DateTime.fromMillisecondsSinceEpoch(messages[i].time);
                      final timeText = TimeOfDay.fromDateTime(t).format(context);
                      return Align(
                        alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
                        child: GestureDetector(
                          onLongPress: () => deleteMsg(messages[i]),
                          child: Container(
                            margin: EdgeInsets.symmetric(vertical: 4),
                            padding: EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: isMe
                                  ? (isDark ? Color(0xFF005C4B) : Color(0xFFDCF8C6))
                                  : (isDark ? Color(0xFF202C33) : Colors.white),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (!isMe)
                                  Text(
                                    messages[i].sender,
                                    style: TextStyle(
                                      color: Colors.green,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12,
                                    ),
                                  ),
                                Text(messages[i].text, style: TextStyle(fontSize: 16)),
                                Text(
                                  isMe ? timeText + ' ✓✓' : timeText,
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: isMe && messages[i].seen
                                        ? Colors.lightBlue
                                        : Colors.grey,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
          Padding(
            padding: EdgeInsets.all(8),
            child: Row(
              children: [
                IconButton(
                  onPressed: () {
                    setState(() {
                      showEmoji = !showEmoji;
                    });
                  },
                  icon: Icon(Icons.emoji_emotions, color: Color(0xFF25D366), size: 30),
                ),
                Expanded(
                  child: TextField(
                    controller: controller,
                    onChanged: (_) => sendTyping(),
                    decoration: InputDecoration(
                      hintText: 'Message likho...',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(25),
                      ),
                    ),
                  ),
                ),
                IconButton(
                  onPressed: send,
                  icon: Icon(Icons.send, color: Color(0xFF25D366)),
                ),
              ],
            ),
          ),
          if (showEmoji)
            Container(
              height: 180,
              color: isDark ? Color(0xFF202C33) : Colors.grey[200],
              child: GridView.count(
                crossAxisCount: 6,
                children: emojis.map((e) {
                  return InkWell(
                    onTap: () {
                      setState(() {
                        controller.text = controller.text + e;
                      });
                      sendTyping();
                    },
                    child: Center(child: Text(e, style: TextStyle(fontSize: 30))),
                  );
                }).toList(),
              ),
            ),
        ],
      ),
    );
  }
}
