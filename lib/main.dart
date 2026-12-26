String myName = 'Mera Naam';
String myPhone = '03404315758';
final a = TextEditingController(text: myAbout);
final p = TextEditingController(text: myPhone);
SizedBox(height: 15),
TextField(
  controller: p,
  keyboardType: TextInputType.phone,
  decoration: InputDecoration(
    labelText: 'Mobile number',
    border: OutlineInputBorder(),
  ),
),
myPhone = p.text;
