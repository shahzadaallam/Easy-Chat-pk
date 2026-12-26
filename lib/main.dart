import 'package:flutter/material.dart';

void main() {
  runApp(MyApp());
}

String myName = 'Mera Naam';
String myAbout = 'Hey there! I am using Easy Chat PK';
String myStatus = 'Tap to add status update';
ValueNotifier<bool> darkMode = ValueNotifier(false);

List<List<String>> allChats = [
  ['Ahmed Bro', 'Assalam o Alaikum', '10:30 AM', '2'],
  ['Ali', 'Call kar lo', '9:15 AM', '1'],
  ['Family Group', 'Khana kha liya?', 'Kal', '5'],
];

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
  void addContact() {
    final c = TextEditingController();
    showDialog(
      context: context,
      builder: (_) {
        return AlertDialog(
          title: Text('Naya Contact'),
          content: TextField(
            controller: c,
            decoration: InputDecoration(hintText: 'Dost ka naam likho'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                if (c.text.trim().isNotEmpty) {
                  setState(() {
                    allChats.insert(0, [c.text.trim(), 'Chat shuru karo', 'Abhi', '0']);
                  });
                }
                Navigator.pop(context);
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
            tabs: [
              Tab(text: 'CHATS'),
              Tab(text: 'STATUS'),
              Tab(text: 'CALLS'),
            ],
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
      return c[0].toLowerCase().contains(search.toLowerCase());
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
                      subtitle: Text(chats[i][1]),
                      trailing: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(chats[i][2], style: TextStyle(color: Colors.green)),
                          if (chats[i][3] != '0')
                            CircleAvatar(
                              radius: 10,
                              backgroundColor: Color(0xFF25D366),
                              child: Text(
                                chats[i][3],
                                style: TextStyle(fontSize: 11, color: Colors.white),
                              ),
                            ),
                        ],
                      ),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => ChatScreen(name: chats[i][0]),
                          ),
                        );
                      },
                      onLongPress: () {
                        deleteChat(chats[i]);
                      },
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
            child: Text('A', style: TextStyle(color: Colors.white)),
          ),
          title: Text('Ahmed Bro'),
          subtitle: Text('10 minutes ago'),
        ),
        ListTile(
          leading: CircleAvatar(
            backgroundColor: Colors.teal,
            child: Text('A', style: TextStyle(color: Colors.white)),
          ),
          title: Text('Ali'),
          subtitle: Text('1 hour ago'),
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
            child: Text('A', style: TextStyle(color: Colors.white)),
          ),
          title: Text('Ahmed Bro'),
          subtitle: Text('Today, 10:30 AM'),
          trailing: Icon(Icons.call, color: Color(0xFF075E54)),
        ),
        ListTile(
          leading: CircleAvatar(
            backgroundColor: Colors.teal,
            child: Text('A', style: TextStyle(color: Colors.white)),
          ),
          title: Text('Ali'),
          subtitle: Text('Yesterday, 9:15 PM'),
          trailing: Icon(Icons.videocam, color: Color(0xFF075E54)),
        ),
      ],
    );
  }
}

class Msg {
  final String text;
  final bool isMe;
  Msg(this.text, this.isMe);
}

class ChatScreen extends StatefulWidget {
  final String name;
  ChatScreen({required this.name});
  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final List<Msg> messages = [
    Msg('Assalam o Alaikum', false),
    Msg('Walaikum Assalam, kya haal hai?', true),
  ];
  final TextEditingController controller = TextEditingController();
  bool showEmoji = false;
  bool isTyping = false;

  final List<String> emojis = [
    '😀', '😂', '😍', '😎', '😢', '😡',
    '👍', '👎', '❤️', '🔥', '🎉', '🙏',
    '😴', '🤔', '👏', '💯', '😅', '🥰',
  ];

  String nowTime() {
    final t = TimeOfDay.now();
    return t.format(context);
  }

  void send() {
    if (controller.text.trim().isEmpty) return;
    setState(() {
      messages.add(Msg(controller.text.trim(), true));
      showEmoji = false;
    });
    controller.clear();
    Future.delayed(Duration(milliseconds: 600), () {
      if (mounted) {
        setState(() {
          isTyping = true;
        });
      }
    });
    Future.delayed(Duration(seconds: 2), () {
      if (mounted) {
        setState(() {
          isTyping = false;
          messages.add(Msg('Theek hun bro, tum sunao?', false));
        });
      }
    });
  }

  void deleteMsg(int i) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text('Message Delete Karen?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                setState(() {
                  messages.removeAt(i);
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Color(0xFF075E54),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.name, style: TextStyle(color: Colors.white)),
            Text(
              isTyping ? 'typing...' : 'online',
              style: TextStyle(color: Colors.white70, fontSize: 12),
            ),
          ],
        ),
        iconTheme: IconThemeData(color: Colors.white),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              padding: EdgeInsets.all(12),
              itemCount: messages.length,
              itemBuilder: (context, i) {
                return Align(
                  alignment: messages[i].isMe
                      ? Alignment.centerRight
                      : Alignment.centerLeft,
                  child: GestureDetector(
                    onLongPress: () => deleteMsg(i),
                    child: Container(
                      margin: EdgeInsets.symmetric(vertical: 4),
                      padding: EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: messages[i].isMe
                            ? (isDark ? Color(0xFF005C4B) : Color(0xFFDCF8C6))
                            : (isDark ? Color(0xFF202C33) : Colors.white),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(messages[i].text, style: TextStyle(fontSize: 16)),
                          Text(
                            messages[i].isMe ? nowTime() + ' ✓✓' : nowTime(),
                            style: TextStyle(
                              fontSize: 10,
                              color: messages[i].isMe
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
          if (isTyping)
            Padding(
              padding: EdgeInsets.only(left: 15, bottom: 5),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  widget.name + ' typing hai...',
                  style: TextStyle(color: Colors.grey, fontStyle: FontStyle.italic),
                ),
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
                    },
                    child: Center(
                      child: Text(e, style: TextStyle(fontSize: 30)),
                    ),
                  );
                }).toList(),
              ),
            ),
        ],
      ),
    );
  }
}
