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
import 'package:qr_flutter/qr_flutter.dart';
import 'mega2_page.dart';
import 'history_bookmarks.dart';
import 'All_features.dart';
import 'sab_sync.dart';
String myName = 'Mera Naam';
String myPhone = '03404315758';
String appName = 'Chatly';
String myAbout = 'Hey there! I am using Chatly';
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
          sabFeaturesTile(context),
            ListTile(
  leading: Icon(Icons.sync),
  title: Text('Sab Sync (Status/Group/Online)'),
  onTap: () {
    Navigator.pop(d);
    Navigator.push(context, MaterialPageRoute(builder: (_) => SabSyncPage(dbUrl: dbUrl, myPhone: myPhone, myName: myPhone)));
  },
),
            ListTile(
              leading: Icon(Icons.apps),
              title: Text('Sab Features (50 wale)'),
              onTap: () {
                Navigator.pop(d);
                Navigator.push(context, MaterialPageRoute(builder: (_) => MegaPage()));
              },
            ),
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
      length: 5,
      child: Scaffold(
        appBar: AppBar(
         backgroundColor: Colors.white, elevation: 0,
         title: const Text('Easy Chat PK', style: TextStyle(color: Color(0xFF128C7E), fontSize: 22, fontWeight: FontWeight.bold)),
          actions: [
           IconButton(icon: const Icon(Icons.support_agent, color: Colors.black87), tooltip: 'Complaint', onPressed: () async {
            await launchUrl(Uri.parse('https://wa.me/923404315758?text=Hello%2C%20I%20have%20a%20complaint%3A%20'), mode: LaunchMode.externalApplication);
           }),
            IconButton(icon: const Icon(Icons.search, color: Colors.black87), onPressed: () {
              final c = TextEditingController();
              showDialog(context: context, builder: (d) => AlertDialog(
                title: const Text('Google Search'),
                content: TextField(controller: c, autofocus: true, decoration: const InputDecoration(hintText: 'Search here...')),
                actions: [
                  TextButton(onPressed: () => Navigator.pop(d), child: const Text('Cancel')),
                  TextButton(onPressed: () async {
                    final q = Uri.encodeQueryComponent(c.text.trim());
                    await Store.addHistory(c.text.trim());
                    Navigator.pop(d);
                    if (q.isNotEmpty) await launchUrl(Uri.parse('https://www.google.com/search?q=$q'), mode: LaunchMode.externalApplication);
                  }, child: const Text('Search')),
                ],
              ));
            }),IconButton(
  icon: Icon(Icons.history, color: Colors.black87),
  onPressed: () {
    Navigator.push(context, MaterialPageRoute(builder: (_) => ListPage(title: 'Search History', future: Store.getHistory(), onTap: (s) { launchUrl(Uri.parse('https://www.google.com/search?q=${Uri.encodeQueryComponent(s)}')); })));
  },
),
        IconButton(icon: Icon(Icons.auto_awesome, color: Colors.black87), onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => Mega2Page()))),
            IconButton(icon: Icon(Icons.star, color: Colors.black87), onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => Mega2Page()))),
            IconButton(
              icon: Icon(Icons.people, color: Colors.black87),
              onPressed: () => Navigator.push(
                  context, MaterialPageRoute(builder: (_) => UsersPage())),
            ),
            IconButton(
              icon: Icon(Icons.settings, color: Colors.black87),
              onPressed: settings,
            ),
            PopupMenuButton<String>(
              icon: Icon(Icons.more_vert, color: Colors.black87),
              onSelected: (v) async {
                if (v == 'd') {
                  darkMode.value = !darkMode.value;
                  saveAll();
               } else if (v == 'big') {
  fontSize = (fontSize + 1).clamp(12, 22).toDouble();
  saveAll();
  setState(() {});
} else if (v == 'small') {
  fontSize = (fontSize - 1).clamp(12, 22).toDouble();
  saveAll();
  setState(() {});
} else if (v == 'share') {
  await launchUrl(Uri.parse('https://wa.me/?text=EasyChatPK%20app%20try%20karo'));
} else if (v == 'about') {
  showDialog(context: context, builder: (_) => const AlertDialog(
    title: Text('EasyChatPK'),
    content: Text('Version 1.0\nMade in Pakistan'),
  ));
                  } else if (v == 'lock') {
  await showSetPin(context);
} else if (v == 'urdu') {
  urduNotifier.value = !urduNotifier.value;
  setState(() {});
} else if (v == 'backup') {
  await backupChats(context, allChats.toString());
                } else {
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
                const PopupMenuItem(value: 'big', child: Text('Font Bara')),
                const PopupMenuItem(value: 'lock', child: Text('App Lock PIN')),
const PopupMenuItem(value: 'urdu', child: Text('Urdu / English')),
const PopupMenuItem(value: 'backup', child: Text('Backup Chats')),
const PopupMenuItem(value: 'small', child: Text('Font Chota')),
const PopupMenuItem(value: 'share', child: Text('App Share Karo')),
const PopupMenuItem(value: 'about', child: Text('About')),
              ],
            ),
          ],
          bottom: TabBar(
            labelColor: Color(0xFF128C7E),
              unselectedLabelColor: Colors.grey,
              indicatorColor: Color(0xFF128C7E),
            tabs: [
              Tab(text: 'CHATS'),
              Tab(text: 'STATUS'),
              Tab(text: 'CALLS'),
              Tab(text: 'MARKETPLACE'),
              Tab(text: 'PROFILE'),
            ],
          ),
        ),
        body: TabBarView(children: [ChatsTab(), StatusTab(), CallsTab(), MarketplaceTab(), ProfileTab()]),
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
            item(Icons.volume_off, muted.contains(id) ? 'Unmute' : 'Mute karo',
                () {
              setState(() =>
                  muted.contains(id) ? muted.remove(id) : muted.add(id));
            }),
            item(Icons.archive,
                archived.contains(id) ? 'Unarchive' : 'Archive karo', () {
              setState(() => archived.contains(id)
                  ? archived.remove(id)
                  : archived.add(id));
            }),
            item(Icons.block, blocked.contains(id) ? 'Unblock' : 'Block karo',
                () {
              setState(() =>
                  blocked.contains(id) ? blocked.remove(id) : blocked.add(id));
            }),
            item(Icons.delete, 'Chat delete', () {
              setState(() => allChats.remove(chat));
            }),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    var chats = allChats.where((c) {
      final id = c[0] + c[1];
      final inArchive = archived.contains(id);
      return (showArchived ? inArchive : !inArchive) &&
          (c[0].toLowerCase().contains(search.toLowerCase()) ||
              c[1].contains(search));
    }).toList();
    chats.sort((a, b) {
      final pa = pinned.contains(a[0] + a[1]) ? 0 : 1;
      final pb = pinned.contains(b[0] + b[1]) ? 0 : 1;
      return pa.compareTo(pb);
    });

    return Column(
      children: [
        Padding(
          padding: EdgeInsets.all(10),
          child: TextField(
            onChanged: (v) => setState(() => search = v),
            decoration: InputDecoration(
              hintText: 'Search karo...',
              prefixIcon: Icon(Icons.search),
              border:
                  OutlineInputBorder(borderRadius: BorderRadius.circular(25)),
            ),
          ),
        ),
        ListTile(
          leading: Icon(Icons.archive),
          title: Text(showArchived ? 'Archived band karo' : 'Archived chats'),
          onTap: () => setState(() => showArchived = !showArchived),
        ),
        Expanded(
          child: chats.isEmpty
              ? Center(child: Text('Koi chat nahi hai'))
              : ListView.builder(
                  itemCount: chats.length,
                  itemBuilder: (context, i) {
                    final id = chats[i][0] + chats[i][1];
                    return ListTile(
                      leading: CircleAvatar(
                        backgroundColor: Color(0xFF25D366),
                        child: Text(chats[i][0][0].toUpperCase(),
                            style: TextStyle(color: Colors.white)),
                      ),
                      title: Text(
                        chats[i][0] + (pinned.contains(id) ? ' 📌' : ''),
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Text((muted.contains(id) ? '🔕 ' : '') +
                          (chats[i][1].isEmpty
                              ? chats[i][2]
                              : chats[i][1] + ' • ' + chats[i][2])),
                      trailing:
                          Text(chats[i][3], style: TextStyle(color: Colors.green)),
                      onTap: () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => ChatScreen(
                                name: chats[i][0], phone: chats[i][1]),
                          ),
                        );
                        setState(() {});
                      },
                      onLongPress: () => chatMenu(chats[i]),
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
  List<List<String>> statuses = [];

  @override
  void initState() {
    super.initState();
    loadStatuses();
  }

  Future<void> loadStatuses() async {
    try {
      final body = await httpGet('/status.json');
      if (body == 'null') return;
      final data = jsonDecode(body) as Map<String, dynamic>;
      final list = <List<String>>[];
      final now = DateTime.now().millisecondsSinceEpoch;
      data.forEach((phone, v) {
        final t = v['time'] ?? 0;
        if (now - t > 24 * 60 * 60 * 1000) {
          httpSend('DELETE', '/status/' + phone + '.json', {});
          return;
        }
        if (phone != myPhone) {
          list.add([v['name'] ?? phone, v['text'] ?? '', phone, v['photo'] ?? '']);
        }
      });
      if (mounted) setState(() => statuses = list);
    } catch (e) {}
  }

  Future<void> postStatus(String text, String photo) async {
    myStatus = text;
    saveAll();
    await httpSend('PUT', '/status/' + myPhone + '.json', {
      'name': myName,
      'text': text,
      'photo': photo,
      'time': DateTime.now().millisecondsSinceEpoch,
    });
    setState(() {});
  }

  void addStatus() {
    final c = TextEditingController();
    showDialog(
      context: context,
      builder: (d) {
        return AlertDialog(
          title: Text('Status lagao'),
          content: TextField(
              controller: c,
              decoration: InputDecoration(hintText: 'Aaj ka din acha hai')),
          actions: [
            TextButton(
              onPressed: () async {
                Navigator.pop(d);
                final photo = await pickPhotoBase64();
                if (photo.isNotEmpty) postStatus(c.text, photo);
              },
              child: Text('Photo status'),
            ),
            TextButton(
              onPressed: () {
                postStatus(c.text, '');
                Navigator.pop(d);
              },
              child: Text('Text status'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: loadStatuses,
      child: ListView(
        children: [
          ListTile(
            leading: CircleAvatar(
              backgroundColor: Color(0xFF25D366),
              backgroundImage:
                  myPhoto.isEmpty ? null : MemoryImage(base64Decode(myPhoto)),
              child: myPhoto.isEmpty
                  ? Icon(Icons.add, color: Colors.white)
                  : null,
            ),
            title: Text(myName, style: TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Text(myStatus),
            onTap: addStatus,
          ),
          Divider(),
          for (final s in statuses)
            ListTile(
              leading: CircleAvatar(
                backgroundColor: Colors.teal,
                child: Text(s[0][0].toUpperCase(),
                    style: TextStyle(color: Colors.white)),
              ),
              title: Text(s[0]),
              subtitle: Text(s[1]),
              onTap: () async {
                await httpSend('PUT',
                    '/status/' + s[2] + '/viewers/' + myPhone + '.json', myName);
                showDialog(
                  context: context,
                  builder: (d) {
                    return AlertDialog(
                      title: Text(s[0]),
                      content: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (s[3].isNotEmpty)
                            Image.memory(base64Decode(s[3])),
                          Text(s[1]),
                        ],
                      ),
                      actions: [
                        TextButton(
                            onPressed: () => Navigator.pop(d),
                            child: Text('Band karo')),
                      ],
                    );
                  },
                );
              },
            ),
        ],
      ),
    );
  }
}

class CallsTab extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      itemCount: allChats.length,
      itemBuilder: (context, i) {
        return ListTile(
          leading: CircleAvatar(
            backgroundColor: Colors.teal,
            child: Text(allChats[i][0][0].toUpperCase(),
                style: TextStyle(color: Colors.white)),
          ),
          title: Text(allChats[i][0]),
          subtitle:
              Text(allChats[i][1].isEmpty ? 'Number nahi hai' : allChats[i][1]),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                icon: Icon(Icons.videocam, color: Color(0xFF075E54)),
                onPressed: () {
                  launchUrl(Uri.parse('https://meet.google.com/new'),
                      mode: LaunchMode.externalApplication);
                },
              ),
              IconButton(
                icon: Icon(Icons.call, color: Color(0xFF075E54)),
                onPressed: () {
                  if (allChats[i][1].isNotEmpty) {
                    launchUrl(Uri.parse('tel:' + allChats[i][1]));
                  }
                },
              ),
            ],
          ),
        );
      },
    );
  }
}

class Msg {
  final String key;
  final String text;
  final String type;
  final String sender;
  final String senderPhone;
  final String reply;
  final String reaction;
  final int time;
  final bool seen;
  final bool disappear;
  final bool edited;
  Msg(this.key, this.text, this.type, this.sender, this.senderPhone,
      this.reply, this.reaction, this.time, this.seen, this.disappear,
      this.edited);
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
  bool disappearMode = false;
  bool recording = false;
  String presenceText = 'online';
  String replyTo = '';
  String chatSearch = '';
  int lastCount = -1;
  Timer? timer;
  final recorder = AudioRecorder();
  final player = AudioPlayer();

  final List<String> emojis = [
    '😀', '😂', '😍', '😎', '😢', '😡',
    '👍', '👎', '❤️', '🔥', '🎉', '🙏',
    '😴', '🤔', '👏', '💯', '😅', '🥰',
  ];
  final List<Color> walls = [
    Color(0xFFECE5DD),
    Color(0xFFD9FDD3),
    Color(0xFFDCEEFF),
    Color(0xFFFFE3EC),
  ];

  String room() => roomFor(widget.name, widget.phone);
  bool get isBlocked => blocked.contains(widget.name + widget.phone);
  bool get isGroup => widget.phone.isEmpty;

  @override
  void initState() {
    super.initState();
    loadAllChat();
    timer = Timer.periodic(Duration(seconds: 2), (_) => loadAllChat());
  }

  @override
  void dispose() {
    timer?.cancel();
    recorder.dispose();
    player.dispose();
    super.dispose();
  }

  Future<void> loadAllChat() async {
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
      final now = DateTime.now().millisecondsSinceEpoch;
      data.forEach((key, v) {
        final m = Msg(
          key,
          v['text'] ?? '',
          v['type'] ?? 'text',
          v['sender'] ?? '',
          v['senderPhone'] ?? '',
          v['reply'] ?? '',
          v['reaction'] ?? '',
          v['time'] ?? 0,
          v['seen'] ?? false,
          v['disappear'] ?? false,
          v['edited'] ?? false,
        );
        if (m.disappear && now - m.time > 60000) {
          httpSend('DELETE', '/chats/' + room() + '/' + key + '.json', {});
          return;
        }
        list.add(m);
        if (m.senderPhone != myPhone && !m.seen) {
          httpSend(
              'PUT', '/chats/' + room() + '/' + key + '/seen.json', true);
        }
      });
      list.sort((a, b) => a.time.compareTo(b.time));
      lastCount = list.length;
      if (list.isNotEmpty) {
        for (final chat in allChats) {
          if (chat[0] == widget.name && chat[1] == widget.phone) {
            chat[2] =
                list.last.type == 'text' ? list.last.text : '[' + list.last.type + ']';
            chat[3] = TimeOfDay.fromDateTime(
                    DateTime.fromMillisecondsSinceEpoch(list.last.time))
                .format(context);
          }
        }
        saveAll();
      }
      if (mounted) setState(() => messages = list);
    } catch (e) {}
  }

  Future<void> loadTyping() async {
    try {
      final body = await httpGet('/typing/' + room() + '.json');
      if (body == 'null') return;
      final data = jsonDecode(body) as Map<String, dynamic>;
      bool typing = false;
      final now = DateTime.now().millisecondsSinceEpoch;
      data.forEach((key, v) {
        if (key != myPhone && now - (v['time'] ?? 0) < 4000) typing = true;
      });
      if (mounted) setState(() => otherTyping = typing);
    } catch (e) {}
  }

  Future<void> loadPresence() async {
    if (widget.phone.isEmpty) {
      if (mounted) setState(() => presenceText = 'group');
      return;
    }
    try {
      final body = await httpGet('/presence/' + widget.phone + '.json');
      if (body == 'null') {
        if (mounted) setState(() => presenceText = 'last seen recently');
        return;
      }
      final data = jsonDecode(body);
      final last = data['time'] ?? 0;
      final diff = DateTime.now().millisecondsSinceEpoch - last;
      final text = diff < 20000
          ? 'online'
          : 'last seen ' +
              TimeOfDay.fromDateTime(
                      DateTime.fromMillisecondsSinceEpoch(last))
                  .format(context);
      if (mounted) setState(() => presenceText = text);
    } catch (e) {}
  }

  void sendTyping() {
    httpSend('PUT', '/typing/' + room() + '/' + myPhone + '.json', {
      'name': myName,
      'time': DateTime.now().millisecondsSinceEpoch,
    });
  }

  Future<void> sendData(Map<String, dynamic> data) async {
    if (isBlocked) return;
    data['reply'] = replyTo;
    data['disappear'] = disappearMode;
    replyTo = '';
    await postMsg(room(), data);
    loadMessages();
  }

  Future<void> send() async {
    final text = controller.text.trim();
    if (text.isEmpty) return;
    controller.clear();
    setState(() => showEmoji = false);
    await sendData({'text': text, 'type': 'text'});
  }

  Future<void> toggleVoice() async {
    try {
      if (!recording) {
        if (await recorder.hasPermission()) {
          final dir = await getTemporaryDirectory();
          final path = dir.path +
              '/voice_' +
              DateTime.now().millisecondsSinceEpoch.toString() +
              '.m4a';
          await recorder.start(RecordConfig(), path: path);
          setState(() => recording = true);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('🎤 Recording... band karne ke liye mic phir dabao')),
          );
        }
      } else {
        final path = await recorder.stop();
        setState(() => recording = false);
        if (path != null) {
          final bytes = await File(path).readAsBytes();
          if (bytes.length > 700000) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Voice bohat lambi hai, choti bhejo')),
            );
            return;
          }
          await sendData({'text': base64Encode(bytes), 'type': 'voice'});
        }
      }
    } catch (e) {
      setState(() => recording = false);
    }
  }

  Future<void> playVoice(Msg m) async {
    try {
      await player.stop();
      await player.play(BytesSource(base64Decode(m.text)));
    } catch (e) {}
  }

  void callLink(bool video, bool share) async {
    final code = room().replaceAll('_', '') +
        DateTime.now().millisecondsSinceEpoch.toString().substring(8);
    final link = 'https://meet.jit.si/easychatpk' + code;
    final label = share
        ? '🖥️ Screen share call: '
        : (video ? '📹 Video call: ' : '📞 Voice call: ');
    await sendData({'text': label + link, 'type': 'text'});
    launchUrl(Uri.parse(link), mode: LaunchMode.externalApplication);
  }

  void attachMenu() {
    showModalBottomSheet(
      context: context,
      builder: (d) {
        Widget item(IconData icon, String title, VoidCallback fn) {
          return ListTile(
            leading: Icon(icon, color: Color(0xFF075E54)),
            title: Text(title),
            onTap: () {
              Navigator.pop(d);
              fn();
            },
          );
        }

        return ListView(
          shrinkWrap: true,
          children: [
            item(Icons.photo, 'Photo bhejo', () async {
              final photo = await pickPhotoBase64();
              if (photo.isNotEmpty) sendData({'text': photo, 'type': 'image'});
            }),
            item(Icons.mic, recording ? 'Voice band karke bhejo' : 'Voice recording karo',
                toggleVoice),
            item(Icons.emoji_emotions, 'Sticker bhejo 😂', () {
              sendData({'text': '😂', 'type': 'sticker'});
            }),
            item(Icons.gif, 'GIF bhejo', () {
              sendData({
                'text':
                    'https://media.giphy.com/media/3o7abKhOpu0NwenH3O/giphy.gif',
                'type': 'gif',
              });
            }),
            item(Icons.location_on, 'Location bhejo', () {
              sendData({
                'text': '📍 Meri location: https://maps.google.com/?q=Faisalabad',
                'type': 'text',
              });
            }),
            item(Icons.contact_phone, 'Apna contact bhejo', () {
              sendData(
                  {'text': '👤 ' + myName + '\n📞 ' + myPhone, 'type': 'text'});
            }),
            item(Icons.description, 'Document bhejo', () {
              sendData({'text': '📄 Document.pdf', 'type': 'text'});
            }),
            item(Icons.screen_share, 'Screen share call', () {
              callLink(true, true);
            }),
          ],
        );
      },
    );
  }

  void msgMenu(Msg m) {
    showModalBottomSheet(
      context: context,
      builder: (d) {
        Widget item(IconData icon, String title, VoidCallback fn) {
          return ListTile(
            leading: Icon(icon),
            title: Text(title),
            onTap: () {
              Navigator.pop(d);
              fn();
            },
          );
        }

        return ListView(
          shrinkWrap: true,
          children: [
            item(Icons.reply, 'Reply karo', () {
              setState(() =>
                  replyTo = m.type == 'text' ? m.text : '[' + m.type + ']');
            }),
            item(Icons.favorite, 'Reaction ❤️', () async {
              await httpSend('PUT',
                  '/chats/' + room() + '/' + m.key + '/reaction.json', '❤️');
              loadMessages();
            }),
            item(Icons.star, starred.contains(m.key) ? 'Unstar' : 'Star karo',
                () {
              setState(() => starred.contains(m.key)
                  ? starred.remove(m.key)
                  : starred.add(m.key));
              saveAll();
            }),
            item(Icons.forward, 'Forward karo', () {
              showDialog(
                context: context,
                builder: (dd) {
                  return AlertDialog(
                    title: Text('Kis ko bhejen?'),
                    content: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (final chat in allChats)
                          ListTile(
                            title: Text(chat[0]),
                            onTap: () async {
                              Navigator.pop(dd);
                              await postMsg(roomFor(chat[0], chat[1]),
                                  {'text': m.text, 'type': m.type});
                            },
                          ),
                      ],
                    ),
                  );
                },
              );
            }),
            if (m.senderPhone == myPhone && m.type == 'text')
              item(Icons.edit, 'Message edit karo', () {
                final c = TextEditingController(text: m.text);
                showDialog(
                  context: context,
                  builder: (dd) {
                    return AlertDialog(
                      title: Text('Edit karo'),
                      content: TextField(controller: c),
                      actions: [
                        TextButton(
                          onPressed: () async {
                            Navigator.pop(dd);
                            await httpSend(
                                'PUT',
                                '/chats/' + room() + '/' + m.key + '/text.json',
                                c.text);
                            await httpSend(
                                'PUT',
                                '/chats/' +
                                    room() +
                                    '/' +
                                    m.key +
                                    '/edited.json',
                                true);
                            loadMessages();
                          },
                          child: Text('Save'),
                        ),
                      ],
                    );
                  },
                );
              }),
            if (m.senderPhone == myPhone)
              item(Icons.delete, 'Delete for everyone', () async {
                await httpSend(
                    'DELETE', '/chats/' + room() + '/' + m.key + '.json', {});
                loadMessages();
              }),
          ],
        );
      },
    );
  }

  Future<void> groupMembers() async {
    String admin = '';
    Map<String, dynamic> members = {};
    try {
      final body = await httpGet('/groups/' + room() + '.json');
      if (body != 'null') {
        final data = jsonDecode(body);
        admin = data['adminName'] ?? '';
        members = Map<String, dynamic>.from(data['members'] ?? {});
      }
    } catch (e) {}
    showDialog(
      context: context,
      builder: (d) {
        return AlertDialog(
          title: Text('Group Members'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('👑 Admin: ' + (admin.isEmpty ? myName : admin)),
              SizedBox(height: 10),
              if (members.isEmpty) Text(myName + ' (tum)'),
              for (final e in members.entries)
                Row(
                  children: [
                    Expanded(child: Text(e.value.toString() + ' • ' + e.key)),
                    if (e.key != myPhone)
                      IconButton(
                        icon: Icon(Icons.person_remove, size: 20),
                        onPressed: () async {
                          await httpSend(
                              'DELETE',
                              '/groups/' +
                                  room() +
                                  '/members/' +
                                  e.key +
                                  '.json',
                              {});
                          Navigator.pop(d);
                        },
                      ),
                  ],
                ),
              Divider(),
              Text('Add karne ke liye dabao:',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              for (final chat in allChats.where((c) => c[1].isNotEmpty))
                ListTile(
                  dense: true,
                  title: Text(chat[0]),
                  subtitle: Text(chat[1]),
                  trailing: Icon(Icons.person_add),
                  onTap: () async {
                    await httpSend(
                        'PUT',
                        '/groups/' + room() + '/members/' + chat[1] + '.json',
                        chat[0]);
                    Navigator.pop(d);
                  },
                ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(d), child: Text('Band karo')),
          ],
        );
      },
    );
  }

  void chatOptions() {
    showModalBottomSheet(
      context: context,
      builder: (d) {
        return ListView(
          shrinkWrap: true,
          children: [
            if (isGroup)
              ListTile(
                leading: Icon(Icons.group),
                title: Text('Group members / admin'),
                onTap: () {
                  Navigator.pop(d);
                  groupMembers();
                },
              ),
            ListTile(
              leading: Icon(Icons.search),
              title: Text('Chat me search karo'),
              onTap: () {
                Navigator.pop(d);
                final c = TextEditingController();
                showDialog(
                  context: context,
                  builder: (dd) {
                    return AlertDialog(
                      title: Text('Message dhundo'),
                      content: TextField(controller: c),
                      actions: [
                        TextButton(
                          onPressed: () {
                            setState(() => chatSearch = c.text.trim());
                            Navigator.pop(dd);
                          },
                          child: Text('Search'),
                        ),
                        TextButton(
                          onPressed: () {
                            setState(() => chatSearch = '');
                            Navigator.pop(dd);
                          },
                          child: Text('Sab dikhao'),
                        ),
                      ],
                    );
                  },
                );
              },
            ),
            ListTile(
              leading: Icon(Icons.timer),
              title: Text(disappearMode
                  ? 'Disappearing band karo'
                  : 'Disappearing message on (1 minute)'),
              onTap: () {
                setState(() => disappearMode = !disappearMode);
                Navigator.pop(d);
              },
            ),
            ListTile(
              leading: Icon(Icons.backup),
              title: Text('Chat backup dekho'),
              onTap: () {
                Navigator.pop(d);
                final text = messages
                    .map((m) =>
                        m.sender +
                        ': ' +
                        (m.type == 'text' ? m.text : '[' + m.type + ']'))
                    .join('\n');
                showDialog(
                  context: context,
                  builder: (dd) {
                    return AlertDialog(
                      title: Text('Chat Backup'),
                      content: SingleChildScrollView(child: SelectableText(text)),
                      actions: [
                        TextButton(
                            onPressed: () => Navigator.pop(dd),
                            child: Text('Band karo')),
                      ],
                    );
                  },
                );
              },
            ),
            ListTile(
              leading: Icon(Icons.block),
              title: Text(isBlocked ? 'Unblock karo' : 'Block karo'),
              onTap: () {
                setState(() {
                  final id = widget.name + widget.phone;
                  blocked.contains(id) ? blocked.remove(id) : blocked.add(id);
                });
                saveAll();
                Navigator.pop(d);
              },
            ),
            ListTile(
              leading: Icon(Icons.report),
              title: Text('Report karo'),
              onTap: () async {
                Navigator.pop(d);
                await httpSend('POST', '/reports.json', {
                  'by': myPhone,
                  'against': widget.phone,
                  'time': DateTime.now().millisecondsSinceEpoch,
                });
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Report bhej di gayi')),
                );
              },
            ),
          ],
        );
      },
    );
  }

  Widget msgContent(Msg m) {
    if (m.type == 'image') {
      try {
        return Image.memory(base64Decode(m.text), width: 220);
      } catch (e) {
        return Text('Photo');
      }
    }
    if (m.type == 'gif') return Image.network(m.text, width: 220);
    if (m.type == 'sticker')
      return Text(m.text, style: TextStyle(fontSize: 70));
    if (m.type == 'voice') {
      return InkWell(
        onTap: () => playVoice(m),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.play_circle_fill, color: Color(0xFF075E54), size: 36),
            Text(' 🎤 Voice message'),
          ],
        ),
      );
    }
    return Text(m.text, style: TextStyle(fontSize: fontSize));
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final shown = chatSearch.isEmpty
        ? messages
        : messages
            .where((m) =>
                m.type == 'text' &&
                m.text.toLowerCase().contains(chatSearch.toLowerCase()))
            .toList();
    return Scaffold(
      backgroundColor: isDark ? null : walls[wallpaper],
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
        actions: [
          IconButton(
            icon: Icon(Icons.videocam, color: Colors.white),
            onPressed: () => callLink(true, false),
          ),
          IconButton(
            icon: Icon(Icons.call, color: Colors.white),
            onPressed: () => callLink(false, false),
          ),
          IconButton(
            icon: Icon(Icons.more_vert, color: Colors.white),
            onPressed: chatOptions,
          ),
        ],
      ),
      body: Column(
        children: [
          if (chatSearch.isNotEmpty)
            Container(
              padding: EdgeInsets.all(8),
              color: Colors.amber[100],
              child: Row(
                children: [
                  Expanded(child: Text('Search: ' + chatSearch)),
                  IconButton(
                    icon: Icon(Icons.close),
                    onPressed: () => setState(() => chatSearch = ''),
                  ),
                ],
              ),
            ),
          Expanded(
            child: shown.isEmpty
                ? Center(child: Text('Pehla message bhejo'))
                : ListView.builder(
                    padding: EdgeInsets.all(12),
                    itemCount: shown.length,
                    itemBuilder: (context, i) {
                      final m = shown[i];
                      final isMe = m.senderPhone == myPhone;
                      final timeText = TimeOfDay.fromDateTime(
                              DateTime.fromMillisecondsSinceEpoch(m.time))
                          .format(context);
                      return Align(
                        alignment:
                            isMe ? Alignment.centerRight : Alignment.centerLeft,
                        child: GestureDetector(
                          onLongPress: () => msgMenu(m),
                          child: Container(
                            margin: EdgeInsets.symmetric(vertical: 4),
                            padding: EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: isMe
                                  ? (isDark
                                      ? Color(0xFF005C4B)
                                      : Color(0xFFDCF8C6))
                                  : (isDark
                                      ? Color(0xFF202C33)
                                      : Colors.white),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (!isMe)
                                  Text(
                                    m.sender,
                                    style: TextStyle(
                                      color: Colors.green,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12,
                                    ),
                                  ),
                                if (m.reply.isNotEmpty)
                                  Container(
                                    padding: EdgeInsets.all(6),
                                    color: Colors.black12,
                                    child: Text('↩️ ' + m.reply,
                                        style: TextStyle(fontSize: 12)),
                                  ),
                                msgContent(m),
                                Text(
                                  (starred.contains(m.key) ? '⭐ ' : '') +
                                      (m.reaction.isEmpty
                                          ? ''
                                          : m.reaction + ' ') +
                                      (m.edited ? 'edited ' : '') +
                                      (isMe ? timeText + ' ✓✓' : timeText),
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: isMe && m.seen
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
          if (replyTo.isNotEmpty)
            Container(
              padding: EdgeInsets.all(8),
              color: Colors.black12,
              child: Row(
                children: [
                  Expanded(child: Text('Reply: ' + replyTo)),
                  IconButton(
                    icon: Icon(Icons.close),
                    onPressed: () => setState(() => replyTo = ''),
                  ),
                ],
              ),
            ),
          if (isBlocked)
            Padding(
              padding: EdgeInsets.all(12),
              child: Text('Tum ne is ko block kiya hai 🚫'),
            )
          else
            Padding(
              padding: EdgeInsets.all(8),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => setState(() => showEmoji = !showEmoji),
                    icon: Icon(Icons.emoji_emotions,
                        color: Color(0xFF25D366), size: 30),
                  ),
                  IconButton(
                    onPressed: attachMenu,
                    icon: Icon(Icons.attach_file, color: Color(0xFF25D366)),
                  ),
                  Expanded(
                    child: TextField(
                      controller: controller,
                      onChanged: (_) => sendTyping(),
                      decoration: InputDecoration(
                        hintText: recording
                            ? 'Recording ho rahi hai...'
                            : 'Message likho...',
                        filled: true,
                        fillColor: isDark ? Color(0xFF202C33) : Colors.white,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(25),
                        ),
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: toggleVoice,
                    icon: Icon(recording ? Icons.stop_circle : Icons.mic,
                        color: recording ? Colors.red : Color(0xFF25D366)),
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
                      setState(() => controller.text = controller.text + e);
                      sendTyping();
                    },
                    child: Center(
                        child: Text(e, style: TextStyle(fontSize: 30))),
                  );
                }).toList(),
              ),
            ),
        ],
      ),
    );
  }
}
// ===== MEGA FEATURES =====
class MegaPage extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    Widget tile(IconData icon, String title, Widget page) {
      return ListTile(
        leading: Icon(icon, color: Color(0xFF075E54)),
        title: Text(title),
        trailing: Icon(Icons.arrow_forward_ios, size: 16),
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => page)),
      );
    }
    return Scaffold(
      appBar: AppBar(backgroundColor: Color(0xFF075E54), title: Text('Sab Features', style: TextStyle(color: Colors.white)), iconTheme: IconThemeData(color: Colors.white)),
      body: ListView(children: [
        tile(Icons.qr_code, 'Mera QR Code', QrPage()),
        tile(Icons.smart_toy, 'AI Dost 🤖', AiPage()),
        tile(Icons.poll, 'Poll banao 📊', PollPage()),
        tile(Icons.schedule, 'Message schedule karo', SchedulePage()),
        tile(Icons.translate, 'Translate Urdu / English', TranslatePage()),
        tile(Icons.account_balance_wallet, 'Wallet (demo)', WalletPage()),
        tile(Icons.shopping_bag, 'Shop 🛍️', ShopPage()),
        tile(Icons.campaign, 'Channels', ChannelsPage()),
        tile(Icons.near_me, 'Nearby dost', UsersPage()),
        tile(Icons.cake, 'Birthday reminder 🎂', BirthdayPage()),
        tile(Icons.palette, 'Theme rang badlo', ThemePage()),
        tile(Icons.verified, 'Verified tick ✔️', SimpleInfoPage(title: 'Verified', text: 'Tumhara account verified hai ✔️\nNaam: ' + myName + '\nNumber: ' + myPhone)),
        tile(Icons.visibility_off, 'Online chhupana', HideOnlinePage()),
        tile(Icons.backup, 'Backup / Account delete', BackupPage()),
        tile(Icons.shield, 'Safe mode / Spam rokna', SafePage()),
      ]),
    );
  }
}

class SimpleInfoPage extends StatelessWidget {
  final String title;
  final String text;
  SimpleInfoPage({required this.title, required this.text});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(backgroundColor: Color(0xFF075E54), title: Text(title, style: TextStyle(color: Colors.white)), iconTheme: IconThemeData(color: Colors.white)),
      body: Padding(padding: EdgeInsets.all(20), child: Text(text, style: TextStyle(fontSize: 18))),
    );
  }
}

class QrPage extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(backgroundColor: Color(0xFF075E54), title: Text('Mera QR', style: TextStyle(color: Colors.white)), iconTheme: IconThemeData(color: Colors.white)),
      body: Center(child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          QrImageView(data: 'easychatpk:' + myPhone + ':' + myName, size: 240),
          SizedBox(height: 15),
          Text(myName, style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
          Text('@' + myName.toLowerCase().replaceAll(' ', '_')),
          Text(myPhone),
        ],
      )),
    );
  }
}

class AiPage extends StatefulWidget {
  @override
  State<AiPage> createState() => _AiPageState();
}

class _AiPageState extends State<AiPage> {
  final c = TextEditingController();
  List<String> msgs = ['AI: Assalam o Alaikum! Main tumhara AI dost hun 🤖 Kuch poochho.'];
  String reply(String q) {
    q = q.toLowerCase();
    if (q.contains('salam') || q.contains('hello')) return 'Walaikum Assalam! Kaisay ho?';
    if (q.contains('naam')) return 'Mera naam AI Dost hai, app ka naam Easy Chat PK hai.';
    if (q.contains('time') || q.contains('waqt')) return 'Abhi time hai: ' + TimeOfDay.now().format(context);
    if (q.contains('joke') || q.contains('latifa')) return 'Teacher: Homework kahan hai? Student: Sir, bijli chali gayi thi, andhere me likha tha 😂';
    if (q.contains('shukria')) return 'Koi baat nahi bro 😊';
    if (q.contains('allah hafiz') || q.contains('bye')) return 'Allah Hafiz! Phir baat hogi 👋';
    return 'Acha sawal hai! Main abhi seekh raha hun. Joke sunao likh kar dekho.';
  }
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(backgroundColor: Color(0xFF075E54), title: Text('AI Dost', style: TextStyle(color: Colors.white)), iconTheme: IconThemeData(color: Colors.white)),
      body: Column(children: [
        Expanded(child: ListView.builder(
          padding: EdgeInsets.all(12),
          itemCount: msgs.length,
          itemBuilder: (_, i) => Padding(padding: EdgeInsets.symmetric(vertical: 4), child: Text(msgs[i], style: TextStyle(fontSize: 16))),
        )),
        Padding(
          padding: EdgeInsets.all(8),
          child: Row(children: [
            Expanded(child: TextField(controller: c, decoration: InputDecoration(hintText: 'AI se poochho...', border: OutlineInputBorder(borderRadius: BorderRadius.circular(25))))),
            IconButton(
              icon: Icon(Icons.send, color: Color(0xFF25D366)),
              onPressed: () {
                if (c.text.trim().isEmpty) return;
                setState(() {
                  msgs.add('Tum: ' + c.text);
                  msgs.add('AI: ' + reply(c.text));
                  c.clear();
                });
              },
            ),
          ]),
        ),
      ]),
    );
  }
}
class PollPage extends StatefulWidget {
  @override
  State<PollPage> createState() => _PollPageState();
}

class _PollPageState extends State<PollPage> {
  final q = TextEditingController();
  final a = TextEditingController();
  final b = TextEditingController();
  List<List<String>> polls = [];
  @override
  void initState() {
    super.initState();
    load();
  }
  Future<void> load() async {
    try {
      final body = await httpGet('/polls.json');
      if (body == 'null') return;
      final data = jsonDecode(body) as Map<String, dynamic>;
      final list = <List<String>>[];
      data.forEach((k, v) {
        list.add([k, v['q'] ?? '', v['a'] ?? '', v['b'] ?? '', (v['va'] ?? 0).toString(), (v['vb'] ?? 0).toString()]);
      });
      if (mounted) setState(() => polls = list);
    } catch (e) {}
  }
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(backgroundColor: Color(0xFF075E54), title: Text('Poll', style: TextStyle(color: Colors.white)), iconTheme: IconThemeData(color: Colors.white)),
      body: ListView(padding: EdgeInsets.all(15), children: [
        TextField(controller: q, decoration: InputDecoration(labelText: 'Sawal, maslan: Chai ya Coffee?')),
        TextField(controller: a, decoration: InputDecoration(labelText: 'Pehla jawab')),
        TextField(controller: b, decoration: InputDecoration(labelText: 'Doosra jawab')),
        SizedBox(height: 10),
        ElevatedButton(
          onPressed: () async {
            await httpSend('POST', '/polls.json', {'q': q.text, 'a': a.text, 'b': b.text, 'va': 0, 'vb': 0, 'by': myName});
            q.clear(); a.clear(); b.clear();
            load();
          },
          child: Text('Poll banao'),
        ),
        Divider(),
        for (final p in polls)
          Card(child: Padding(
            padding: EdgeInsets.all(12),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(p[1], style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
              Row(children: [
                Expanded(child: ElevatedButton(
                  onPressed: () async {
                    await httpSend('PUT', '/polls/' + p[0] + '/va.json', int.parse(p[4]) + 1);
                    load();
                  },
                  child: Text(p[2] + ' (' + p[4] + ')'),
                )),
                SizedBox(width: 10),
                Expanded(child: ElevatedButton(
                  onPressed: () async {
                    await httpSend('PUT', '/polls/' + p[0] + '/vb.json', int.parse(p[5]) + 1);
                    load();
                  },
                  child: Text(p[3] + ' (' + p[5] + ')'),
                )),
              ]),
            ]),
          )),
      ]),
    );
  }
}

class SchedulePage extends StatefulWidget {
  @override
  State<SchedulePage> createState() => _SchedulePageState();
}

class _SchedulePageState extends State<SchedulePage> {
  final msg = TextEditingController();
  String selected = '';
  @override
  Widget build(BuildContext context) {
    final contacts = allChats.where((c) => c[1].isNotEmpty).toList();
    if (selected.isEmpty && contacts.isNotEmpty) selected = contacts[0][1];
    return Scaffold(
      appBar: AppBar(backgroundColor: Color(0xFF075E54), title: Text('Schedule Message', style: TextStyle(color: Colors.white)), iconTheme: IconThemeData(color: Colors.white)),
      body: Padding(
        padding: EdgeInsets.all(20),
        child: Column(children: [
          DropdownButton<String>(
            value: selected.isEmpty ? null : selected,
            isExpanded: true,
            items: contacts.map((c) => DropdownMenuItem(value: c[1], child: Text(c[0] + ' ' + c[1]))).toList(),
            onChanged: (v) => setState(() => selected = v ?? ''),
          ),
          TextField(controller: msg, decoration: InputDecoration(labelText: 'Message')),
          SizedBox(height: 20),
          ElevatedButton(
            onPressed: () {
              final chat = contacts.firstWhere((c) => c[1] == selected);
              final text = msg.text;
              Timer(Duration(minutes: 1), () {
                postMsg(roomFor(chat[0], chat[1]), {'text': '⏰ ' + text, 'type': 'text'});
              });
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('1 minute baad message chala jayega, app khuli rakho')));
              Navigator.pop(context);
            },
            child: Text('1 minute baad bhejo'),
          ),
        ]),
      ),
    );
  }
}

class TranslatePage extends StatefulWidget {
  @override
  State<TranslatePage> createState() => _TranslatePageState();
}

class _TranslatePageState extends State<TranslatePage> {
  final c = TextEditingController();
  String out = '';
  final Map<String, String> words = {
    'hello': 'Assalam o Alaikum', 'thank you': 'Shukria', 'how are you': 'Kaisay ho',
    'good morning': 'Subah bakhair', 'good night': 'Shab bakhair', 'friend': 'Dost',
    'love': 'Mohabbat', 'water': 'Pani', 'food': 'Khana', 'house': 'Ghar',
    'shukria': 'Thank you', 'dost': 'Friend', 'pani': 'Water', 'khana': 'Food', 'ghar': 'House',
  };
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(backgroundColor: Color(0xFF075E54), title: Text('Translate', style: TextStyle(color: Colors.white)), iconTheme: IconThemeData(color: Colors.white)),
      body: Padding(
        padding: EdgeInsets.all(20),
        child: Column(children: [
          TextField(controller: c, decoration: InputDecoration(labelText: 'English ya Urdu lafz likho', border: OutlineInputBorder())),
          SizedBox(height: 15),
          ElevatedButton(
            onPressed: () => setState(() => out = words[c.text.trim().toLowerCase()] ?? 'Ye lafz abhi dictionary me nahi hai'),
            child: Text('Translate karo'),
          ),
          SizedBox(height: 20),
          Text(out, style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
        ]),
      ),
    );
  }
}

class WalletPage extends StatefulWidget {
  @override
  State<WalletPage> createState() => _WalletPageState();
}

class _WalletPageState extends State<WalletPage> {
  int balance = 1000;
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(backgroundColor: Color(0xFF075E54), title: Text('Wallet', style: TextStyle(color: Colors.white)), iconTheme: IconThemeData(color: Colors.white)),
      body: Padding(
        padding: EdgeInsets.all(20),
        child: Column(children: [
          Text('Balance (demo)', style: TextStyle(fontSize: 18)),
          Text('Rs ' + balance.toString(), style: TextStyle(fontSize: 42, fontWeight: FontWeight.bold, color: Color(0xFF075E54))),
          SizedBox(height: 20),
          ElevatedButton(onPressed: () => setState(() => balance += 500), child: Text('Rs 500 add karo (demo)')),
          ElevatedButton(onPressed: () => setState(() => balance = balance >= 100 ? balance - 100 : balance), child: Text('Mobile load Rs 100 (demo)')),
          SizedBox(height: 15),
          Text('Asal paise ke liye JazzCash / EasyPaisa company account lagega, ye sirf demo hai.'),
        ]),
      ),
    );
  }
}

class ShopPage extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final items = [
      ['Mobile Cover', 'Rs 499'], ['Handfree', 'Rs 899'], ['Charger', 'Rs 1299'],
      ['T-Shirt', 'Rs 1499'], ['Shoes', 'Rs 2999'],
    ];
    return Scaffold(
      appBar: AppBar(backgroundColor: Color(0xFF075E54), title: Text('Shop', style: TextStyle(color: Colors.white)), iconTheme: IconThemeData(color: Colors.white)),
      body: ListView.builder(
        itemCount: items.length,
        itemBuilder: (_, i) => ListTile(
          leading: Icon(Icons.shopping_bag, color: Color(0xFF25D366)),
          title: Text(items[i][0]),
          subtitle: Text(items[i][1]),
          trailing: ElevatedButton(
            onPressed: () => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(items[i][0] + ' cart me dal diya 🛍️'))),
            child: Text('Buy'),
          ),
        ),
      ),
    );
  }
}
class ChannelsPage extends StatefulWidget {
  @override
  State<ChannelsPage> createState() => _ChannelsPageState();
}

class _ChannelsPageState extends State<ChannelsPage> {
  final c = TextEditingController();
  @override
  Widget build(BuildContext context) {
    final channels = allChats.where((x) => x[0].startsWith('📢')).toList();
    return Scaffold(
      appBar: AppBar(backgroundColor: Color(0xFF075E54), title: Text('Channels', style: TextStyle(color: Colors.white)), iconTheme: IconThemeData(color: Colors.white)),
      body: Column(children: [
        Padding(
          padding: EdgeInsets.all(15),
          child: Row(children: [
            Expanded(child: TextField(controller: c, decoration: InputDecoration(hintText: 'Channel ka naam'))),
            IconButton(
              icon: Icon(Icons.add_circle, color: Color(0xFF25D366), size: 32),
              onPressed: () {
                if (c.text.trim().isEmpty) return;
                setState(() => allChats.insert(0, ['📢 ' + c.text.trim(), '', 'Channel ban gaya', 'Abhi']));
                saveAll();
                c.clear();
              },
            ),
          ]),
        ),
        Expanded(child: channels.isEmpty
            ? Center(child: Text('Abhi koi channel nahi hai'))
            : ListView.builder(
                itemCount: channels.length,
                itemBuilder: (_, i) => ListTile(
                  leading: CircleAvatar(backgroundColor: Color(0xFF25D366), child: Icon(Icons.campaign, color: Colors.white)),
                  title: Text(channels[i][0]),
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ChatScreen(name: channels[i][0], phone: ''))),
                ),
              )),
      ]),
    );
  }
}

class BirthdayPage extends StatefulWidget {
  @override
  State<BirthdayPage> createState() => _BirthdayPageState();
}

class _BirthdayPageState extends State<BirthdayPage> {
  final name = TextEditingController();
  final date = TextEditingController();
  List<String> list = [];
  @override
  void initState() {
    super.initState();
    load();
  }
  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    setState(() => list = p.getStringList('birthdays') ?? []);
  }
  Future<void> save() async {
    final p = await SharedPreferences.getInstance();
    await p.setStringList('birthdays', list);
  }
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(backgroundColor: Color(0xFF075E54), title: Text('Birthday', style: TextStyle(color: Colors.white)), iconTheme: IconThemeData(color: Colors.white)),
      body: Column(children: [
        Padding(
          padding: EdgeInsets.all(15),
          child: Column(children: [
            TextField(controller: name, decoration: InputDecoration(labelText: 'Dost ka naam')),
            TextField(controller: date, decoration: InputDecoration(labelText: 'Date, maslan 15 August')),
            ElevatedButton(
              onPressed: () {
                setState(() => list.add(name.text + ' 🎂 ' + date.text));
                save();
                name.clear(); date.clear();
              },
              child: Text('Add karo'),
            ),
          ]),
        ),
        Expanded(child: ListView.builder(
          itemCount: list.length,
          itemBuilder: (_, i) => ListTile(leading: Icon(Icons.cake, color: Colors.pink), title: Text(list[i])),
        )),
      ]),
    );
  }
}

class ThemePage extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(backgroundColor: Color(0xFF075E54), title: Text('Theme', style: TextStyle(color: Colors.white)), iconTheme: IconThemeData(color: Colors.white)),
      body: ListView(children: [
        ListTile(
          leading: Icon(Icons.dark_mode),
          title: Text(darkMode.value ? 'Light mode karo' : 'Dark mode karo'),
          onTap: () {
            darkMode.value = !darkMode.value;
            saveAll();
            Navigator.pop(context);
          },
        ),
        ListTile(
          leading: Icon(Icons.wallpaper),
          title: Text('Chat wallpaper badlo'),
          onTap: () {
            wallpaper = (wallpaper + 1) % 4;
            saveAll();
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Wallpaper badal gaya')));
          },
        ),
        ListTile(
          leading: Icon(Icons.text_fields),
          title: Text('Font bara / chota'),
          onTap: () {
            fontSize = fontSize >= 22 ? 14 : fontSize + 2;
            saveAll();
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Font size: ' + fontSize.toString())));
          },
        ),
      ]),
    );
  }
}

class HideOnlinePage extends StatefulWidget {
  @override
  State<HideOnlinePage> createState() => _HideOnlinePageState();
}

class _HideOnlinePageState extends State<HideOnlinePage> {
  bool hide = false;
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(backgroundColor: Color(0xFF075E54), title: Text('Privacy', style: TextStyle(color: Colors.white)), iconTheme: IconThemeData(color: Colors.white)),
      body: SwitchListTile(
        title: Text('Online chhupao'),
        subtitle: Text(hide ? 'Ab tum online nazar nahi aaoge' : 'Sab ko online nazar aa raha hai'),
        value: hide,
        onChanged: (v) async {
          setState(() => hide = v);
          if (v) {
            await httpSend('DELETE', '/presence/' + myPhone + '.json', {});
          } else {
            setOnline();
          }
        },
      ),
    );
  }
}

class BackupPage extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(backgroundColor: Color(0xFF075E54), title: Text('Backup', style: TextStyle(color: Colors.white)), iconTheme: IconThemeData(color: Colors.white)),
      body: Padding(
        padding: EdgeInsets.all(20),
        child: Column(children: [
          ElevatedButton(
            onPressed: () async {
              await httpSend('PUT', '/backups/' + myPhone + '.json', {
                'name': myName, 'about': myAbout, 'chats': jsonEncode(allChats),
                'time': DateTime.now().millisecondsSinceEpoch,
              });
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Backup save ho gaya ✅')));
            },
            child: Text('Backup save karo'),
          ),
          SizedBox(height: 20),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () {
              showDialog(
                context: context,
                builder: (d) => AlertDialog(
                  title: Text('Account delete?'),
                  content: Text('Ye tumhara data server se hata dega.'),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(d), child: Text('Nahi')),
                    TextButton(
                      onPressed: () async {
                        await httpSend('DELETE', '/users/' + myPhone + '.json', {});
                        await httpSend('DELETE', '/status/' + myPhone + '.json', {});
                        Navigator.pop(d);
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Account data delete ho gaya')));
                      },
                      child: Text('Delete', style: TextStyle(color: Colors.red)),
                    ),
                  ],
                ),
              );
            },
            child: Text('Account delete karo', style: TextStyle(color: Colors.white)),
          ),
        ]),
      ),
    );
  }
}

class SafePage extends StatefulWidget {
  @override
  State<SafePage> createState() => _SafePageState();
}

class _SafePageState extends State<SafePage> {
  bool safe = false;
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(backgroundColor: Color(0xFF075E54), title: Text('Safety', style: TextStyle(color: Colors.white)), iconTheme: IconThemeData(color: Colors.white)),
      body: Column(children: [
        SwitchListTile(
          title: Text('Safe mode (bachon ke liye)'),
          value: safe,
          onChanged: (v) => setState(() => safe = v),
        ),
        ListTile(
          leading: Icon(Icons.block),
          title: Text('Blocked log: ' + blocked.length.toString()),
          subtitle: Text(blocked.isEmpty ? 'Koi block nahi hai' : blocked.join(', ')),
        ),
        ListTile(
          leading: Icon(Icons.privacy_tip),
          title: Text('Privacy Policy'),
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => SimpleInfoPage(
            title: 'Privacy Policy',
            text: 'Easy Chat PK tumhara naam, number aur messages sirf chat chalane ke liye save karta hai. Hum tumhara data kisi ko bechte nahi hain. Account delete karne se server se data hat jata hai.',
          ))),
        ),
      ]),
    );
  }
}
class MarketplaceTab extends StatelessWidget {
  MarketplaceTab({super.key});
  final items = [
    ['📱', 'Mobile Phone', 'Rs 25,000'],
    ['💻', 'Laptop', 'Rs 85,000'],
    ['🏍️', 'Bike', 'Rs 180,000'],
    ['🚗', 'Car', 'Rs 2,500,000'],
    ['⌚', 'Smart Watch', 'Rs 4,500'],
    ['🎧', 'Headphones', 'Rs 3,000'],
    ['👟', 'Shoes', 'Rs 5,500'],
    ['🛋️', 'Sofa Set', 'Rs 45,000'],
  ];
  Widget build(BuildContext context) {
    return GridView.builder(
      padding: EdgeInsets.all(12),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2, crossAxisSpacing: 12,
        mainAxisSpacing: 12, childAspectRatio: 0.85),
      itemCount: items.length,
      itemBuilder: (c, i) => Card(
        child: InkWell(
          onTap: () => ScaffoldMessenger.of(c).showSnackBar(
            SnackBar(content: Text(items[i][1] + ' - ' + items[i][2]))),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(items[i][0], style: TextStyle(fontSize: 48)),
              SizedBox(height: 8),
              Text(items[i][1],
                  style: TextStyle(fontWeight: FontWeight.bold)),
              Text(items[i][2], style: TextStyle(color: Colors.teal)),
            ],
          ),
        ),
      ),
    );
  }
}
class ProfileTab extends StatelessWidget {
  const ProfileTab({super.key});
  @override
  Widget build(BuildContext context) {
  final info = '$myName\n$myPhone';
    return ListView(
      children: [
        const SizedBox(height: 24),
        const CircleAvatar(radius: 45, backgroundColor: Color(0xFF075E54), child: Icon(Icons.person, size: 50, color: Colors.white)),
        const SizedBox(height: 12),
        Center(child: Text(info, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold))),
        const SizedBox(height: 24),
        const ListTile(leading: Icon(Icons.key, color: Color(0xFF075E54)), title: Text('Account'), subtitle: Text('Privacy, security, number change')),
        const ListTile(leading: Icon(Icons.chat, color: Color(0xFF075E54)), title: Text('Chats'), subtitle: Text('Theme, wallpaper, chat history')),
        const ListTile(leading: Icon(Icons.notifications, color: Color(0xFF075E54)), title: Text('Notifications'), subtitle: Text('Message, group tones')),
        const ListTile(leading: Icon(Icons.help_outline, color: Color(0xFF075E54)), title: Text('Help'), subtitle: Text('Help centre, contact us')),
      ],
    );
  }
}
