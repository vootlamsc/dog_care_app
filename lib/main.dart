import 'dart:io';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

void main() {
  runApp(DogCareApp());
}

class DogCareApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(debugShowCheckedModeBanner: false, home: HomeScreen());
  }
}

class HomeScreen extends StatefulWidget {
  @override
  _HomeScreenState createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String dogName = "Archie";
  String gender = "Male";
  String breed = "Unknown";
  DateTime? dob;
  String lastBath = "Not set";

  String? imagePath;

  List<String> mealTimes = [];
  List<bool> mealStatus = [];

  List<String> walkTimes = [];
  List<bool> walkStatus = [];

  List<Map<String, dynamic>> vaccines = [];

  @override
  void initState() {
    super.initState();
    loadData();
  }

  // ---------------- STORAGE ----------------
  void loadData() async {
    final p = await SharedPreferences.getInstance();

    setState(() {
      dogName = p.getString('dogName') ?? "Archie";
      gender = p.getString('gender') ?? "Male";
      breed = p.getString('breed') ?? "Unknown";
      lastBath = p.getString('lastBath') ?? "Not set";
      imagePath = p.getString('imagePath');

      String? dobStr = p.getString('dob');
      if (dobStr != null) dob = DateTime.parse(dobStr);

      mealTimes = p.getStringList('mealTimes') ?? [];
      mealStatus =
          (p.getStringList('mealStatus') ?? []).map((e) => e == 'true').toList();

      walkTimes = p.getStringList('walkTimes') ?? [];
      walkStatus =
          (p.getStringList('walkStatus') ?? []).map((e) => e == 'true').toList();

      List<String> v = p.getStringList('vaccines') ?? [];
      vaccines = v.map((e) {
        var parts = e.split('|');
        return {
          "name": parts[0],
          "date": DateTime.parse(parts[1]),
          "done": parts[2] == 'true'
        };
      }).toList();

      if (vaccines.isEmpty && dob != null) generateVaccines();
    });
  }

  void saveData() async {
    final p = await SharedPreferences.getInstance();

    p.setString('dogName', dogName);
    p.setString('gender', gender);
    p.setString('breed', breed);
    p.setString('lastBath', lastBath);

    if (imagePath != null) {
      p.setString('imagePath', imagePath!);
    }

    if (dob != null) p.setString('dob', dob.toString());

    p.setStringList('mealTimes', mealTimes);
    p.setStringList(
        'mealStatus', mealStatus.map((e) => e.toString()).toList());

    p.setStringList('walkTimes', walkTimes);
    p.setStringList(
        'walkStatus', walkStatus.map((e) => e.toString()).toList());

    p.setStringList(
        'vaccines',
        vaccines.map((e) => "${e['name']}|${e['date']}|${e['done']}").toList());
  }

  // ---------------- IMAGE PICKER ----------------
  Future<void> pickImage() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery);

    if (picked == null) return;

    final dir = await getApplicationDocumentsDirectory();
    final newPath = "${dir.path}/${picked.name}";

    final File newImage = await File(picked.path).copy(newPath);

    setState(() {
      imagePath = newImage.path;
    });

    saveData();
  }

  // ---------------- AGE ----------------
  String getAge() {
    if (dob == null) return "";
    final now = DateTime.now();
    int years = now.year - dob!.year;
    if (now.month < dob!.month ||
        (now.month == dob!.month && now.day < dob!.day)) {
      years--;
    }
    return "$years years";
  }

  // ---------------- VACCINES ----------------
  void generateVaccines() {
    if (dob == null) return;

    vaccines = [];

    DateTime d1 = dob!.add(Duration(days: 45));
    DateTime d2 = d1.add(Duration(days: 21));
    DateTime d3 = d2.add(Duration(days: 21));
    DateTime rabies = d3.add(Duration(days: 7));
    DateTime booster = rabies.add(Duration(days: 365));

    vaccines.add({"name": "DHPP 1", "date": d1, "done": false});
    vaccines.add({"name": "DHPP 2", "date": d2, "done": false});
    vaccines.add({"name": "DHPP 3", "date": d3, "done": false});
    vaccines.add({"name": "Rabies", "date": rabies, "done": false});
    vaccines.add({"name": "Booster", "date": booster, "done": false});
  }

  bool isVaccinationComplete() =>
      vaccines.isNotEmpty && vaccines.every((v) => v['done']);

  Map<String, dynamic>? getNextVaccine() {
    final pending =
        vaccines.where((v) => v['done'] == false).toList();
    if (pending.isEmpty) return null;

    pending.sort((a, b) =>
        (a['date'] as DateTime).compareTo(b['date']));
    return pending.first;
  }

  List<Map<String, dynamic>> getUpcomingVaccines() {
    final pending =
        vaccines.where((v) => v['done'] == false).toList();

    if (pending.length <= 1) return [];

    pending.sort((a, b) =>
        (a['date'] as DateTime).compareTo(b['date']));

    return pending.sublist(1);
  }

  // ---------------- EDIT DOG ----------------
  void openEditDog() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => EditDogScreen(
          name: dogName,
          breed: breed,
          gender: gender,
          dob: dob,
        ),
      ),
    );

    if (result != null) {
      setState(() {
        dogName = result['name'];
        breed = result['breed'];
        gender = result['gender'];
        dob = result['dob'];
        generateVaccines();
      });
      saveData();
    }
  }

  // ---------------- ADD MEAL ----------------
  Future<void> setMeals() async {
    final p = await showTimePicker(
        context: context, initialTime: TimeOfDay.now());

    if (p == null) return;

    String t =
        "${p.hour.toString().padLeft(2, '0')}:${p.minute.toString().padLeft(2, '0')}";

    if (mealTimes.contains(t)) return;

    setState(() {
      mealTimes.add(t);
      mealStatus.add(false);
    });
    saveData();
  }

  // ---------------- ADD WALK ----------------
  Future<void> setWalks() async {
    final p = await showTimePicker(
        context: context, initialTime: TimeOfDay.now());

    if (p == null) return;

    String t =
        "${p.hour.toString().padLeft(2, '0')}:${p.minute.toString().padLeft(2, '0')}";

    if (walkTimes.contains(t)) return;

    setState(() {
      walkTimes.add(t);
      walkStatus.add(false);
    });
    saveData();
  }

  @override
  Widget build(BuildContext context) {
    final next = getNextVaccine();
    final upcoming = getUpcomingVaccines();

    return Scaffold(
      appBar: AppBar(title: Text("Dog Care 🐶")),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(16),
        child: Column(children: [

          // 🔥 DOG CARD (UPDATED)
          Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Column(
                children: [
                  GestureDetector(
                    onTap: pickImage,
                    child: CircleAvatar(
                      radius: 50,
                      backgroundImage: imagePath != null
                          ? FileImage(File(imagePath!))
                          : AssetImage('assets/dog.png')
                              as ImageProvider,
                    ),
                  ),
                  SizedBox(height: 10),
                  Text(dogName,
                      style:
                          TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                  Text(breed),
                  Text(getAge()),
                  IconButton(
                    icon: Icon(Icons.edit),
                    onPressed: openEditDog,
                  )
                ],
              ),
            ),
          ),

          SizedBox(height: 10),

          // VACCINATION
          Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [

                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text("Vaccination",
                          style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold)),

                      if (isVaccinationComplete())
                        PopupMenuButton(
                          itemBuilder: (context) => [
                            PopupMenuItem(
                              child: Text("Edit Vaccination"),
                              value: "edit",
                            )
                          ],
                          onSelected: (value) {
                            if (value == "edit") {
                              setState(() {
                                for (var v in vaccines) {
                                  v['done'] = false;
                                }
                              });
                              saveData();
                            }
                          },
                        )
                    ],
                  ),

                  SizedBox(height: 10),

                  if (next != null && !isVaccinationComplete())
                    Text(
                        "Next: ${next['name']} - ${next['date'].toString().split(' ')[0]}"),

                  if (upcoming.isNotEmpty && !isVaccinationComplete())
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(height: 5),
                        Text("Upcoming:",
                            style: TextStyle(fontWeight: FontWeight.bold)),
                        ...upcoming.map((v) => Text(
                            "${v['name']} - ${v['date'].toString().split(' ')[0]}"))
                      ],
                    ),

                  SizedBox(height: 10),

                  if (isVaccinationComplete())
                    Center(child: Text("✅ Up to date")),

                  if (!isVaccinationComplete())
                    Column(
                      children: vaccines.map((v) => SwitchListTile(
                        title: Text(
                            "${v['name']} - ${v['date'].toString().split(' ')[0]}"),
                        value: v['done'],
                        onChanged: (_) {
                          setState(() => v['done'] = !v['done']);
                          saveData();
                        },
                      )).toList(),
                    )
                ],
              ),
            ),
          ),

          SizedBox(height: 10),

          // MEALS
          Card(
            child: Column(
              children: [
                Text("Meals"),
                ...mealTimes.asMap().entries.map((e) => SwitchListTile(
                      title: Text(e.value),
                      value: mealStatus[e.key],
                      onChanged: (_) {
                        setState(() =>
                            mealStatus[e.key] = !mealStatus[e.key]);
                        saveData();
                      },
                    )),
                ElevatedButton(onPressed: setMeals, child: Text("Add Meal")),
              ],
            ),
          ),

          SizedBox(height: 10),

          // WALKS
          Card(
            child: Column(
              children: [
                Text("Walks"),
                ...walkTimes.asMap().entries.map((e) => SwitchListTile(
                      title: Text(e.value),
                      value: walkStatus[e.key],
                      onChanged: (_) {
                        setState(() =>
                            walkStatus[e.key] = !walkStatus[e.key]);
                        saveData();
                      },
                    )),
                ElevatedButton(onPressed: setWalks, child: Text("Add Walk")),
              ],
            ),
          ),

          SizedBox(height: 10),

          // BATH
          Card(
            child: Column(
              children: [
                Text("Last Bath: $lastBath"),
                ElevatedButton(
                  onPressed: () {
                    setState(() => lastBath =
                        DateTime.now().toString().split(" ")[0]);
                    saveData();
                  },
                  child: Text("Update Bath"),
                )
              ],
            ),
          ),
        ]),
      ),
    );
  }
}

// -------- EDIT SCREEN --------
class EditDogScreen extends StatefulWidget {
  final String name;
  final String gender;
  final String breed;
  final DateTime? dob;

  EditDogScreen({
    required this.name,
    required this.gender,
    required this.breed,
    required this.dob,
  });

  @override
  _EditDogScreenState createState() => _EditDogScreenState();
}

class _EditDogScreenState extends State<EditDogScreen> {
  late TextEditingController nameController;
  late TextEditingController breedController;
  String gender = "Male";
  DateTime? dob;

  @override
  void initState() {
    super.initState();
    nameController = TextEditingController(text: widget.name);
    breedController = TextEditingController(text: widget.breed);
    gender = widget.gender;
    dob = widget.dob;
  }

  Future<void> pickDOB() async {
    DateTime? picked = await showDatePicker(
      context: context,
      initialDate: dob ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );

    if (picked != null) {
      setState(() => dob = picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("Edit Dog")),
      body: Padding(
        padding: EdgeInsets.all(16),
        child: Column(children: [
          TextField(controller: nameController, decoration: InputDecoration(labelText: "Name")),
          TextField(controller: breedController, decoration: InputDecoration(labelText: "Breed")),
          DropdownButton<String>(
            value: gender,
            onChanged: (v) => setState(() => gender = v!),
            items: ["Male", "Female"]
                .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                .toList(),
          ),
          ElevatedButton(onPressed: pickDOB, child: Text("Set DOB")),
          SizedBox(height: 20),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context, {
                "name": nameController.text,
                "breed": breedController.text,
                "gender": gender,
                "dob": dob
              });
            },
            child: Text("Save"),
          )
        ]),
      ),
    );
  }
}