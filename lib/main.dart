import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:record/record.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:local_auth/local_auth.dart';
import 'package:path_provider/path_provider.dart';

String myName = 'Mera Naam';
String myPhone = '03404315758';
String myAbout = 'Hey there! I am using Easy Chat PK';
String myStatus = 'Tap to add status update';
String myPhoto = '';
String appPin = '';
String lang = 'en';
double fontSize = 16;
int wallpaper = 0;
bool unlocked = false;
ValueNotifier<bool> darkMode = ValueNotifier(false);
const String dbUrl = 'https://easy-chat-pk-default-rtdb.firebaseio.com';

List<List<String>> allChats = [
  ['Dost', '03485213628', 'Chat shuru karo', 'Abhi'],
  ['Ahmed Bro', '', 'Assalam o Alaikum', '10:30 AM'],
  ['Ali', '', 'Call kar lo', '9:15 AM'],
  ['Family Group', '', 'Khana kha liya?', 'Kal'],
];
Set<String> pinned = {};
Set<String> muted = {};
Set<String> archived = {};
Set<String> blocked = {};
Set<String> starred = {};

String tr(String en, String ur) => lang == 'ur' ? ur : en;

Future<void> saveAll() async {
  final p = await SharedPreferences.getInstance();
  await p.setString('name', myName);
  await p.setString('phone', myPhone);
  await p.setString('about', myAbout);
  await p.setString('status', myStatus);
  await p.setString('photo', myPhoto);
  await p.setString('pin', appPin);
  await p.setString('lang', lang);
  await p.setDouble('font', fontSize);
  await p.setInt('wall', wallpaper);
  await p.setBool('dark', darkMode.value);
  await p.setString('chats', jsonEncode(allChats));
  await p.setStringList('pinned', pinned.toList());
  await p.setStringList('muted', muted.toList());
  await p.setStringList('archived', archived.toList());
  await p.setStringList('blocked', blocked.toList());
  await p.setStringList('starred', starred.toList());
}

Future<void> loadAll() async {
  final p = await SharedPreferences.getInstance();
  myName = p.getString('name') ?? myName;
  myPhone = p.getString('phone') ?? myPhone;
  myAbout = p.getString('about') ?? myAbout;
  myStatus = p.getString('status') ?? myStatus;
  myPhoto = p.getString('photo') ?? '';
  appPin = p.getString('pin') ?? '';
  lang = p.getString('lang') ?? 'en';
  fontSize = p.getDouble('font') ?? 16;
  wallpaper = p.getInt('wall') ?? 0;
  darkMode.value = p.getBool('dark') ?? false;
  final c = p.getString('chats');
  if (c != null) {
    allChats = (jsonDecode(c) as List)
        .map((e) => (e as List).map((x) => x.toString()).toList())
        .toList();
  }
  pinned = (p.getStringList('pinned') ?? []).toSet();
  muted = (p.getStringList('muted') ?? []).toSet();
  archived = (p.getStringList('archived') ?? []).toSet();
  blocked = (p.getStringList('blocked') ?? []).toSet();
  starred = (p.getStringList('starred') ?? []).toSet();
  unlocked = appPin.isEmpty;
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await loadAll();
  runApp(MyApp());
}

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

String roomFor(String name, String phone) {
  if (phone.isNotEmpty && myPhone.isNotEmpty) {
    final pair = [myPhone, phone]..sort();
    return pair[0] + '_' + pair[1];
  }
  return name.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '_');
}

Future<void> postMsg(String room, Map<String, dynamic> data) async {
  data['sender'] = myName;
  data['senderPhone'] = myPhone;
  data['time'] = DateTime.now().millisecondsSinceEpoch;
  data['seen'] = false;
  await httpSend('POST', '/chats/' + room + '.json', data);
}

Future<void> setOnline() async {
  if (myPhone.isEmpty) return;
  await httpSend('PUT', '/presence/' + myPhone + '.json', {
    'name': myName,
    'time': DateTime.now().millisecondsSinceEpoch,
  });
  await httpSend('PUT', '/users/' + myPhone + '.json', {
    'name': myName,
    'phone': myPhone,
    'about': myAbout,
    'photo': myPhoto,
    'time': DateTime.now().millisecondsSinceEpoch,
  });
}

Future<String> pickPhotoBase64() async {
  final picker = ImagePicker();
  final file = await picker.pickImage(
    source: ImageSource.gallery,
    maxWidth: 600,
    imageQuality: 35,
  );
  if (file == null) return '';
  final bytes = await file.readAsBytes();
  return base64Encode(bytes);
}

class MyApp extends StatefulWidget {
  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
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
          home: unlocked
              ? HomePage()
              : LockPage(onUnlock: () => setState(() => unlocked = true)),
        );
      },
    );
  }
}

class LockPage extends StatefulWidget {
  final VoidCallback onUnlock;
  LockPage({required this.onUnlock});
  @override
  State<LockPage> createState() => _LockPageState();
}

class _LockPageState extends State<LockPage> {
  final c = TextEditingController();

  Future<void> fingerprint() async {
    try {
      final auth = LocalAuthentication();
      final ok = await auth.authenticate(
        localizedReason: 'Easy Chat PK kholne ke liye fingerprint lagao',
      );
      if (ok) widget.onUnlock();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Fingerprint nahi chala, PIN likho')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Padding(
        padding: EdgeInsets.all(30),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.lock, size: 70, color: Color(0xFF075E54)),
            SizedBox(height: 20),
            TextField(
              controller: c,
              obscureText: true,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: 'PIN likho',
                border: OutlineInputBorder(),
              ),
            ),
            SizedBox(height: 20),
            ElevatedButton(
              onPressed: () {
                if (c.text == appPin) {
                  widget.onUnlock();
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Galat PIN')),
                  );
                }
              },
              child: Text('Unlock'),
            ),
            TextButton.icon(
              onPressed: fingerprint,
              icon: Icon(Icons.fingerprint),
              label: Text('Fingerprint se kholo'),
            ),
          ],
        ),
      ),
    );
  }
}

class HomePage extends StatefulWidget {
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  Timer? timer;
  int lastIncoming = -1;

  @override
  void initState() {
    super.initState();
    setOnline();
    checkNotifications();
    timer = Timer.periodic(Duration(seconds: 8), (_) {
      setOnline();
      checkNotifications();
    });
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  Future<void> checkNotifications() async {
    try {
      final body = await httpGet('/chats.json');
      if (body == 'null') return;
      final data = jsonDecode(body) as Map<String, dynamic>;
      int count = 0;
      String lastText = '';
      data.forEach((room, msgs) {
        if (room.contains(myPhone) && msgs is Map) {
          msgs.forEach((key, v) {
            if (v is Map && v['senderPhone'] != myPhone) {
              count++;
              lastText = (v['sender'] ?? '') + ': ' +
                  (v['type'] == 'text' ? (v['text'] ?? '') : 'naya message');
            }
          });
        }
      });
      if (lastIncoming >= 0 && count > lastIncoming && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('🔔 ' + lastText)),
        );
      }
      lastIncoming = count;
    } catch (e) {}
  }

  void addContact(bool isGroup) {
    final nameC = TextEditingController();
    final phoneC = TextEditingController();
    showDialog(
      context: context,
      builder: (d) {
        return AlertDialog(
          title: Text(isGroup ? 'Naya Group' : 'Naya Contact'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameC,
                decoration: InputDecoration(
                  hintText: isGroup ? 'Group ka naam' : 'Dost ka naam',
                ),
              ),
              if (!isGroup)
                TextField(
                  controller: phoneC,
                  keyboardType: TextInputType.phone,
                  decoration: InputDecoration(hintText: 'Number 03xxxxxxxxx'),
                ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(d), child: Text('Cancel')),
            TextButton(
              onPressed: () async {
                if (nameC.text.trim().isNotEmpty) {
                  setState(() {
                    allChats.insert(0, [
                      nameC.text.trim(),
                      phoneC.text.trim(),
                      'Chat shuru karo',
                      'Abhi',
                    ]);
                  });
                  saveAll();
                  if (isGroup) {
                    await httpSend(
                        'PUT',
                        '/groups/' + roomFor(nameC.text.trim(), '') + '.json',
                        {
                          'name': nameC.text.trim(),
                          'admin': myPhone,
                          'adminName': myName,
                          'members': {myPhone: myName},
                        });
                  }
                }
                Navigator.pop(d);
              },
              child: Text('Add'),
            ),
          ],
        );
      },
    );
  }

  void broadcast() {
    final c = TextEditingController();
    showDialog(
      context: context,
      builder: (d) {
        return AlertDialog(
          title: Text('Broadcast: sab ko aik message'),
          content: TextField(
              controller: c, decoration: InputDecoration(hintText: 'Message likho')),
          actions: [
            TextButton(onPressed: () => Navigator.pop(d), child: Text('Cancel')),
            TextButton(
              onPressed: () async {
                for (final chat in allChats) {
                  if (chat[1].isNotEmpty) {
                    await postMsg(roomFor(chat[0], chat[1]),
                        {'text': c.text, 'type': 'text'});
                  }
                }
                Navigator.pop(d);
              },
              child: Text('Bhejo'),
            ),
          ],
        );
      },
    );
  }

  void otpLogin() {
    final phoneC = TextEditingController(text: myPhone);
    final codeC = TextEditingController();
    String sentCode = '';
    showDialog(
      context: context,
      builder: (d) {
        return StatefulBuilder(builder: (d2, setD) {
          return AlertDialog(
            title: Text('OTP Login'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: phoneC,
                  keyboardType: TextInputType.phone,
                  decoration: InputDecoration(labelText: 'Mobile number'),
                ),
                if (sentCode.isNotEmpty) ...[
                  SizedBox(height: 10),
                  Text('Demo code (SMS wali service baad me): ' + sentCode,
                      style: TextStyle(fontWeight: FontWeight.bold)),
                  TextField(
                    controller: codeC,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(labelText: 'Code likho'),
                  ),
                ],
              ],
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(d), child: Text('Cancel')),
              TextButton(
                onPressed: () async {
                  if (sentCode.isEmpty) {
                    sentCode =
                        (100000 + Random().nextInt(900000)).toString();
                    await httpSend('PUT', '/otp/' + phoneC.text.trim() + '.json',
                        {'code': sentCode});
                    setD(() {});
                  } else if (codeC.text.trim() == sentCode) {
                    myPhone = phoneC.text.trim();
                    saveAll();
                    setOnline();
                    Navigator.pop(d);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Login ho gaya ✅')),
                    );
                  }
                },
                child: Text(sentCode.isEmpty ? 'Code bhejo' : 'Login'),
              ),
            ],
          );
        });
      },
    );
  }

  void settings() {
    showModalBottomSheet(
      context: context,
      builder: (d) {
        return ListView(
          shrinkWrap: true,
          children: [
            ListTile(
              leading: Icon(Icons.people),
              title: Text('Sab users dekho / dost search karo'),
              onTap: () {
                Navigator.pop(d);
                Navigator.push(
                    context, MaterialPageRoute(builder: (_) => UsersPage()));
              },
            ),
            ListTile(
              leading: Icon(Icons.sms),
              title: Text('OTP login'),
              onTap: () {
                Navigator.pop(d);
                otpLogin();
              },
            ),
            ListTile(
              leading: Icon(Icons.language),
              title: Text(lang == 'ur' ? 'English karo' : 'Urdu karo'),
              onTap: () {
                setState(() => lang = lang == 'ur' ? 'en' : 'ur');
                saveAll();
                Navigator.pop(d);
              },
            ),
            ListTile(
              leading: Icon(Icons.text_fields),
              title: Text('Font bara karo'),
              onTap: () {
                setState(() => fontSize = fontSize >= 22 ? 14 : fontSize + 2);
                saveAll();
                Navigator.pop(d);
              },
            ),
            ListTile(
              leading: Icon(Icons.wallpaper),
              title: Text('Chat wallpaper change'),
              onTap: () {
                setState(() => wallpaper = (wallpaper + 1) % 4);
                saveAll();
                Navigator.pop(d);
              },
            ),
            ListTile(
              leading: Icon(Icons.lock),
              title: Text('App PIN lagao / change'),
              onTap: () {
                Navigator.pop(d);
                final c = TextEditingController();
                showDialog(
                  context: context,
                  builder: (dd) {
                    return AlertDialog(
                      title: Text('Naya PIN (khali = band)'),
                      content: TextField(
                          controller: c, keyboardType: TextInputType.number),
                      actions: [
                        TextButton(
                          onPressed: () {
                            appPin = c.text.trim();
                            saveAll();
                            Navigator.pop(dd);
                          },
                          child: Text('Save'),
                        ),
                      ],
                    );
                  },
                );
              },
            ),
            ListTile(
              leading: Icon(Icons.campaign),
              title: Text('Broadcast message'),
              onTap: () {
                Navigator.pop(d);
                broadcast();
              },
            ),
            ListTile(
              leading: Icon(Icons.group_add),
              title: Text('Naya group'),
              onTap: () {
                Navigator.pop(d);
                addContact(true);
              },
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
            IconButton(
              icon: Icon(Icons.people, color: Colors.white),
              onPressed: () => Navigator.push(
                  context, MaterialPageRoute(builder: (_) => UsersPage())),
            ),
            IconButton(
              icon: Icon(Icons.settings, color: Colors.white),
              onPressed: settings,
            ),
            PopupMenuButton<String>(
              icon: Icon(Icons.more_vert, color: Colors.white),
              onSelected: (v) async {
                if (v == 'd') {
                  darkMode.value = !darkMode.value;
                  saveAll();
                } else {
                  await Navigator.push(context,
                      MaterialPageRoute(builder: (_) => ProfilePage()));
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
          onPressed: () => addContact(false),
          child: Icon(Icons.person_add, color: Colors.white),
        ),
      ),
    );
  }
}

class UsersPage extends StatefulWidget {
  @override
  State<UsersPage> createState() => _UsersPageState();
}

class _UsersPageState extends State<UsersPage> {
  List<List<String>> users = [];
  String search = '';

  @override
  void initState() {
    super.initState();
    loadUsers();
  }

  Future<void> loadUsers() async {
    try {
      final body = await httpGet('/users.json');
      if (body == 'null') return;
      final data = jsonDecode(body) as Map<String, dynamic>;
      final list = <List<String>>[];
      data.forEach((phone, v) {
        if (phone != myPhone) {
          list.add([v['name'] ?? phone, phone, v['about'] ?? '']);
        }
      });
      if (mounted) setState(() => users = list);
    } catch (e) {}
  }

  @override
  Widget build(BuildContext context) {
    final shown = users
        .where((u) =>
            u[0].toLowerCase().contains(search.toLowerCase()) ||
            u[1].contains(search))
        .toList();
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Color(0xFF075E54),
        title: Text('Sab Users', style: TextStyle(color: Colors.white)),
        iconTheme: IconThemeData(color: Colors.white),
      ),
      body: Column(
        children: [
          Padding(
            padding: EdgeInsets.all(10),
            child: TextField(
              onChanged: (v) => setState(() => search = v),
              decoration: InputDecoration(
                hintText: 'Naam ya number search karo...',
                prefixIcon: Icon(Icons.search),
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(25)),
              ),
            ),
          ),
          Expanded(
            child: shown.isEmpty
                ? Center(child: Text('Abhi koi user nahi mila'))
                : ListView.builder(
                    itemCount: shown.length,
                    itemBuilder: (context, i) {
                      return ListTile(
                        leading: CircleAvatar(
                          backgroundColor: Color(0xFF25D366),
                          child: Text(shown[i][0][0].toUpperCase(),
                              style: TextStyle(color: Colors.white)),
                        ),
                        title: Text(shown[i][0]),
                        subtitle: Text(shown[i][1] + ' • ' + shown[i][2]),
                        trailing: Icon(Icons.chat, color: Color(0xFF075E54)),
                        onTap: () {
                          final exists =
                              allChats.any((c) => c[1] == shown[i][1]);
                          if (!exists) {
                            allChats.insert(0, [
                              shown[i][0],
                              shown[i][1],
                              'Chat shuru karo',
                              'Abhi'
                            ]);
                            saveAll();
                          }
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => ChatScreen(
                                  name: shown[i][0], phone: shown[i][1]),
                            ),
                          );
                        },
                      );
                    },
                  ),
          ),
        ],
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
      body: SingleChildScrollView(
        padding: EdgeInsets.all(20),
        child: Column(
          children: [
            GestureDetector(
              onTap: () async {
                final photo = await pickPhotoBase64();
                if (photo.isNotEmpty) {
                  setState(() => myPhoto = photo);
                  saveAll();
                }
              },
              child: CircleAvatar(
                radius: 55,
                backgroundColor: Color(0xFF25D366),
                backgroundImage: myPhoto.isEmpty
                    ? null
                    : MemoryImage(base64Decode(myPhoto)),
                child: myPhoto.isEmpty
                    ? Icon(Icons.camera_alt, color: Colors.white, size: 40)
                    : null,
              ),
            ),
            Text('Photo lagane ke liye dabao'),
            SizedBox(height: 20),
            TextField(
              controller: n,
              decoration: InputDecoration(
                  labelText: 'Apna naam', border: OutlineInputBorder()),
            ),
            SizedBox(height: 15),
            TextField(
              controller: p,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(
                  labelText: 'Mobile number', border: OutlineInputBorder()),
            ),
            SizedBox(height: 15),
            TextField(
              controller: a,
              decoration: InputDecoration(
                  labelText: 'About', border: OutlineInputBorder()),
            ),
            SizedBox(height: 25),
            ElevatedButton(
              style:
                  ElevatedButton.styleFrom(backgroundColor: Color(0xFF075E54)),
              onPressed: () {
                myName = n.text;
                myPhone = p.text.trim();
                myAbout = a.text;
                saveAll();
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
  bool showArchived = false;

  void chatMenu(List<String> chat) {
    final id = chat[0] + chat[1];
    showModalBottomSheet(
      context: context,
      builder: (d) {
        Widget item(IconData icon, String title, VoidCallback fn) {
          return ListTile(
            leading: Icon(icon),
            title: Text(title),
            onTap: () {
              fn();
              saveAll();
              Navigator.pop(d);
            },
          );
        }

        return ListView(
          shrinkWrap: true,
          children: [
            item(Icons.push_pin, pinned.contains(id) ? 'Unpin' : 'Pin karo',
                () {
              setState(() =>
                  pinned.contains(id) ? pinned.remove(id) : pinned.add(id));
            }),
            item(Icons.volume_off, muted.contains(id) ? 'Unmute
