// ═══════════════════════════════════════════════════════════════
// PAWPULSE — Dog Care Tracking App
// ═══════════════════════════════════════════════════════════════
//
// Version: 2.0.0
// Platform: iOS + Android
// 
// pubspec.yaml dependencies:
//   shared_preferences: ^2.2.2
//   image_picker: ^1.0.7
//   path_provider: ^2.1.2
//   flutter_local_notifications: ^17.1.2
//
// AndroidManifest.xml — inside <manifest>:
//   <uses-permission android:name="android.permission.RECEIVE_BOOT_COMPLETED"/>
//   <uses-permission android:name="android.permission.SCHEDULE_EXACT_ALARM"/>
//   <uses-permission android:name="android.permission.POST_NOTIFICATIONS"/>
//
// AndroidManifest.xml — inside <application>:
//   <receiver android:exported="false"
//       android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationReceiver">
//     <intent-filter>
//       <action android:name="android.intent.action.BOOT_COMPLETED"/>
//       <action android:name="android.intent.action.MY_PACKAGE_REPLACED"/>
//     </intent-filter>
//   </receiver>
//
// © 2026 Chaitradhar Vootla. All rights reserved.
// ═══════════════════════════════════════════════════════════════

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

// ───────────────────────────────────────────────────────────────
// THEME
// ───────────────────────────────────────────────────────────────

const kBrown       = Color(0xFF5D4037);
const kBrownLight  = Color(0xFF8D6E63);
const kBrownDark   = Color(0xFF3E2723);
const kSurface     = Color(0xFFFDF8F5);
const kCard        = Color(0xFFFFFFFF);

ThemeData buildTheme() => ThemeData(
  useMaterial3: true,
  colorScheme: ColorScheme.fromSeed(
    seedColor: kBrown,
    brightness: Brightness.light,
  ).copyWith(
    primary: kBrown,
    onPrimary: Colors.white,
    surface: kSurface,
    onSurface: const Color(0xFF1C1B1F),
  ),
  scaffoldBackgroundColor: kSurface,
  appBarTheme: const AppBarTheme(
    backgroundColor: kBrown,
    foregroundColor: Colors.white,
    elevation: 0,
    systemOverlayStyle: SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
    ),
  ),
  cardTheme: CardThemeData(
    color: kCard,
    elevation: 0,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
      side: BorderSide(color: Colors.grey.shade200),
    ),
    margin: const EdgeInsets.only(bottom: 10),
  ),
  filledButtonTheme: FilledButtonThemeData(
    style: FilledButton.styleFrom(
      backgroundColor: kBrown,
      foregroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
  ),
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: Colors.grey.shade50,
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: Colors.grey.shade300),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: Colors.grey.shade300),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: kBrown, width: 1.5),
    ),
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
  ),
);

// ───────────────────────────────────────────────────────────────
// MODELS
// ───────────────────────────────────────────────────────────────

class MealEntry {
  final String id;
  final String name;
  final String time;
  final int notifyMinutes;
  bool done;

  MealEntry({required this.id, required this.name, required this.time,
      required this.notifyMinutes, this.done = false});

  String encode() =>
      '$id\t${name.replaceAll('\t', ' ')}\t$time\t$notifyMinutes\t$done';

  factory MealEntry.decode(String s) {
    final p = s.split('\t');
    return MealEntry(
      id: p[0],
      name: p.length > 1 ? p[1] : '',
      time: p.length > 2 ? p[2] : '08:00',
      notifyMinutes: p.length > 3 ? int.tryParse(p[3]) ?? 0 : 0,
      done: p.length > 4 ? p[4] == 'true' : false,
    );
  }
}

const kWalkTypes = ['Morning Walk', 'Evening Walk', 'Exercise', 'Potty Break'];

class WalkEntry {
  final String id;
  final String name;
  final String type;
  final String time;
  final int notifyMinutes;
  bool done;

  WalkEntry({required this.id, required this.name, required this.type,
      required this.time, required this.notifyMinutes, this.done = false});

  String encode() =>
      '$id\t${name.replaceAll('\t', ' ')}\t${type.replaceAll('\t', ' ')}\t$time\t$notifyMinutes\t$done';

  factory WalkEntry.decode(String s) {
    final p = s.split('\t');
    return WalkEntry(
      id: p[0],
      name: p.length > 1 ? p[1] : '',
      type: p.length > 2 && kWalkTypes.contains(p[2]) ? p[2] : kWalkTypes[0],
      time: p.length > 3 ? p[3] : '08:00',
      notifyMinutes: p.length > 4 ? int.tryParse(p[4]) ?? 0 : 0,
      done: p.length > 5 ? p[5] == 'true' : false,
    );
  }
}

// History event — stored for every health action
class HistoryEvent {
  final String id;
  final String category;  // 'vaccine','bath','grooming','deworming','tick','weight','vet'
  final String title;
  final String note;
  final DateTime date;

  HistoryEvent({required this.id, required this.category, required this.title,
      required this.note, required this.date});

  String encode() =>
      '$id\t${category.replaceAll('\t',' ')}\t${title.replaceAll('\t',' ')}\t${note.replaceAll('\t',' ')}\t${date.toIso8601String()}';

  factory HistoryEvent.decode(String s) {
    final p = s.split('\t');
    return HistoryEvent(
      id: p[0],
      category: p.length > 1 ? p[1] : 'other',
      title: p.length > 2 ? p[2] : '',
      note: p.length > 3 ? p[3] : '',
      date: p.length > 4 ? DateTime.tryParse(p[4]) ?? DateTime.now() : DateTime.now(),
    );
  }
}

// Weight entry
class WeightEntry {
  final DateTime date;
  final double kg;

  WeightEntry({required this.date, required this.kg});

  String encode() => '${date.toIso8601String()}\t$kg';

  factory WeightEntry.decode(String s) {
    final p = s.split('\t');
    return WeightEntry(
      date: DateTime.tryParse(p[0]) ?? DateTime.now(),
      kg: double.tryParse(p.length > 1 ? p[1] : '0') ?? 0,
    );
  }
}

// Grooming service types — based on PetSmart / Petco / industry standards
const kGroomingTypes = [
  'Bath & Blow-dry',
  'Full Groom',
  'Haircut / Styling',
  'Nail Trim',
  'Nail Grind',
  'Ear Cleaning',
  'Teeth Brushing',
  'De-shedding Treatment',
  'Paw & Pad Trim',
  'Anal Gland Expression',
];

// Services that include a bath — auto-sync bath log when selected
const kBathIncludedServices = {'Bath & Blow-dry', 'Full Groom'};

// Default recommended frequency in days per grooming service
const Map<String, int> kGroomingDefaultDays = {
  'Bath & Blow-dry':       21,  // every 3 weeks
  'Full Groom':            42,  // every 6 weeks
  'Haircut / Styling':     42,  // every 6 weeks
  'Nail Trim':             21,  // every 3 weeks
  'Nail Grind':            21,
  'Ear Cleaning':          14,  // every 2 weeks
  'Teeth Brushing':         2,  // every 2 days (ideally)
  'De-shedding Treatment': 28,  // monthly
  'Paw & Pad Trim':        30,
  'Anal Gland Expression': 60,  // every 2 months
};

// One logged grooming session
class GroomingEntry {
  final String id;
  final String type;        // primary display type (first selected service)
  final List<String> services; // all selected service types
  final DateTime date;
  final String location;    // 'Home' or 'Salon'
  final String storeName;   // e.g. "PetSmart Banjara Hills"
  final String notes;       // any extra notes

  GroomingEntry({
    required this.id,
    required this.type,
    required this.services,
    required this.date,
    required this.location,
    required this.storeName,
    required this.notes,
  });

  // includes a bath if any bath-inclusive service was selected
  bool get includesBath =>
      services.any((s) => kBathIncludedServices.contains(s));

  // Format: id\ttype\tiso\tlocation\tstoreName\tnotes\tservice1,service2,...
  String encode() {
    final svcStr = services.map((s) => s.replaceAll(',', ';')).join(',');
    return '$id\t${type.replaceAll('\t',' ')}\t${date.toIso8601String()}'
        '\t${location.replaceAll('\t',' ')}'
        '\t${storeName.replaceAll('\t',' ')}'
        '\t${notes.replaceAll('\t',' ')}'
        '\t$svcStr';
  }

  factory GroomingEntry.decode(String s) {
    final p = s.split('\t');
    final rawType = p.length > 1 ? p[1] : kGroomingTypes[0];
    final svcsRaw = p.length > 6 ? p[6] : '';
    final svcs = svcsRaw.isEmpty
        ? <String>[rawType]
        : svcsRaw.split(',').map((e) => e.replaceAll(';', ',')).toList();
    return GroomingEntry(
      id:        p[0],
      type:      rawType,
      services:  svcs,
      date:      p.length > 2 ? DateTime.tryParse(p[2]) ?? DateTime.now() : DateTime.now(),
      location:  p.length > 3 ? p[3] : 'Salon',
      storeName: p.length > 4 ? p[4] : '',
      notes:     p.length > 5 ? p[5] : '',
    );
  }
}

// ───────────────────────────────────────────────────────────────
// NOTIFICATION SERVICE
// ───────────────────────────────────────────────────────────────

class NotifService {
  static final _plugin = FlutterLocalNotificationsPlugin();
  static bool _ready = false;

  static Future<void> init() async {
    if (_ready) return;
    
    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const ios = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );
    
    await _plugin.initialize(
      const InitializationSettings(android: android, iOS: ios),
    );
    
    // Request permissions for Android 13+
    if (Platform.isAndroid) {
      await _plugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.requestNotificationsPermission();
    }
    
    _ready = true;
  }

  static final _mealChAndroid = const AndroidNotificationDetails(
    'meals_ch', 'Meal Reminders',
    channelDescription: 'Daily meal reminders',
    importance: Importance.high, priority: Priority.high,
  );
  static final _mealChIOS = const DarwinNotificationDetails(
    presentAlert: true,
    presentBadge: true,
    presentSound: true,
  );
  
  static final _walkChAndroid = const AndroidNotificationDetails(
    'walks_ch', 'Walk Reminders',
    channelDescription: 'Daily walk reminders',
    importance: Importance.high, priority: Priority.high,
  );
  static final _walkChIOS = const DarwinNotificationDetails(
    presentAlert: true,
    presentBadge: true,
    presentSound: true,
  );
  
  static final _healthChAndroid = const AndroidNotificationDetails(
    'health_ch', 'Health Alerts',
    channelDescription: 'Health due date alerts',
    importance: Importance.high, priority: Priority.high,
  );
  static final _healthChIOS = const DarwinNotificationDetails(
    presentAlert: true,
    presentBadge: true,
    presentSound: true,
  );

  static int _mId(String id) => id.hashCode.abs() % 100000;
  static int _wId(String id) => (id.hashCode.abs() % 100000) + 100000;

  static Future<void> scheduleMeal(MealEntry m) async {
    await _plugin.cancel(_mId(m.id));
    if (m.notifyMinutes == 0) return;
    await _plugin.periodicallyShowWithDuration(
      _mId(m.id), '🍗 Meal Time', '${m.name} in ${m.notifyMinutes} min',
      const Duration(hours: 24),
      NotificationDetails(android: _mealChAndroid, iOS: _mealChIOS),
    );
  }

  static Future<void> scheduleWalk(WalkEntry w) async {
    await _plugin.cancel(_wId(w.id));
    if (w.notifyMinutes == 0) return;
    await _plugin.periodicallyShowWithDuration(
      _wId(w.id), '🦮 Walk Time', '${w.name} (${w.type}) in ${w.notifyMinutes} min',
      const Duration(hours: 24),
      NotificationDetails(android: _walkChAndroid, iOS: _walkChIOS),
    );
  }

  static Future<void> showHealthAlert(String title, String body) async {
    await _plugin.show(
      DateTime.now().millisecondsSinceEpoch % 100000,
      title, body,
      NotificationDetails(android: _healthChAndroid, iOS: _healthChIOS),
    );
  }

  static Future<void> cancelMeal(String id) => _plugin.cancel(_mId(id));
  static Future<void> cancelWalk(String id) => _plugin.cancel(_wId(id));
}

// ───────────────────────────────────────────────────────────────
// MAIN
// ───────────────────────────────────────────────────────────────

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await NotifService.init();
  runApp(const PawPulseApp());
}

class PawPulseApp extends StatelessWidget {
  const PawPulseApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'PawPulse',
    debugShowCheckedModeBanner: false,
    theme: buildTheme(),
    home: const RootScreen(),
  );
}

// ───────────────────────────────────────────────────────────────
// ROOT  — holds all state, passes down to tabs
// ───────────────────────────────────────────────────────────────

class RootScreen extends StatefulWidget {
  const RootScreen({super.key});
  @override
  State<RootScreen> createState() => _RootScreenState();
}

class _RootScreenState extends State<RootScreen> {
  int _tab = 0;
  bool _loading = true;
  bool _showOnboarding = false;

  // Dog
  String dogName = 'Archie';
  String gender = 'Male';
  String breed = 'Unknown';
  String vetName = '';
  String microchip = '';
  double weight = 0;
  DateTime? dob;
  String? imagePath;

  // Routine
  List<MealEntry> meals = [];
  List<WalkEntry> walks = [];

  // Health dates (ISO strings or empty)
  String lastBath       = '';
  String lastDeworming  = '';
  String lastTick       = '';
  String dewormingProduct  = '';
  String tickProduct       = '';
  int bathFreqDays      = 21;   // user-settable, default 3 weeks
  int dewormingFreqMonths = 3;

  // Grooming — list of logged sessions, per-type frequency overrides
  List<GroomingEntry> groomingLog = [];
  Map<String, int> groomingFreqDays = {};  // type → days, falls back to kGroomingDefaultDays

  // Vaccines
  List<Map<String, dynamic>> vaccines = [];

  // History + weight log
  List<HistoryEvent> history = [];
  List<WeightEntry> weightLog = [];

  // Notification prefs
  bool notifMeals   = true;
  bool notifWalks   = true;
  bool notifHealth  = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  // ── PERSISTENCE ─────────────────────────────────────────────

  Future<void> _load() async {
    print('🐕 DEBUG: Starting _load()...');
    final p = await SharedPreferences.getInstance();
    print('🐕 DEBUG: SharedPreferences loaded');
    final today = _dk(DateTime.now());
    final savedDay = p.getString('lastResetDate') ?? '';
    final isNew = savedDay != today;

    List<MealEntry> lm = (p.getStringList('meals_v2') ?? [])
        .map((s) { try { return MealEntry.decode(s); } catch (_) { return null; } })
        .whereType<MealEntry>().toList();
    List<WalkEntry> lw = (p.getStringList('walks_v2') ?? [])
        .map((s) { try { return WalkEntry.decode(s); } catch (_) { return null; } })
        .whereType<WalkEntry>().toList();

    print('🐕 DEBUG: Loaded ${lm.length} meals, ${lw.length} walks');

    if (isNew) {
      for (final m in lm) m.done = false;
      for (final w in lw) w.done = false;
      await p.setString('lastResetDate', today);
    }

    // Vaccines
    List<Map<String, dynamic>> lv = [];
    for (final e in (p.getStringList('vaccines') ?? [])) {
      try {
        final pts = e.split('|');
        if (pts.length >= 3) {
          lv.add({'name': pts[0], 'date': DateTime.parse(pts[1]),
              'done': pts[2] == 'true', 'isCore': pts.length > 3 ? pts[3] == 'true' : true,
              'repeatYears': pts.length > 4 ? int.tryParse(pts[4]) ?? 1 : 1,
              'note': pts.length > 5 ? pts[5] : ''});
        }
      } catch (_) {}
    }

    // History
    List<HistoryEvent> lh = (p.getStringList('history') ?? [])
        .map((s) { try { return HistoryEvent.decode(s); } catch (_) { return null; } })
        .whereType<HistoryEvent>().toList();

    // Weight
    List<WeightEntry> lwt = (p.getStringList('weightLog') ?? [])
        .map((s) { try { return WeightEntry.decode(s); } catch (_) { return null; } })
        .whereType<WeightEntry>().toList();

    DateTime? ldob;
    try { final s = p.getString('dob'); if (s != null) ldob = DateTime.parse(s); } catch (_) {}

    final loadedName = p.getString('dogName') ?? 'Archie';
    final isFirstLaunch = !p.containsKey('hasLaunched');
    
    print('🐕 DEBUG: Dog name: $loadedName, DOB: $ldob, vaccines: ${lv.length}');
    print('🐕 DEBUG: First launch: $isFirstLaunch');

    setState(() {
      dogName = loadedName;
      gender  = p.getString('gender')  ?? 'Male';
      breed   = p.getString('breed')   ?? 'Unknown';
      vetName = p.getString('vetName') ?? '';
      microchip = p.getString('microchip') ?? '';
      weight  = p.getDouble('weight')  ?? 0;
      imagePath = p.getString('imagePath');
      dob = ldob;

      lastBath         = p.getString('lastBath')         ?? '';
      lastDeworming    = p.getString('lastDeworming')    ?? '';
      lastTick         = p.getString('lastTick')         ?? '';
      dewormingProduct = p.getString('dewormingProduct') ?? '';
      tickProduct      = p.getString('tickProduct')      ?? '';
      bathFreqDays        = p.getInt('bathFreqDays')        ?? 21;
      dewormingFreqMonths = p.getInt('dewormingFreqMonths') ?? 3;
      groomingLog = (p.getStringList('groomingLog') ?? [])
          .map((s) { try { return GroomingEntry.decode(s); } catch (_) { return null; } })
          .whereType<GroomingEntry>().toList();
      groomingFreqDays = {};
      for (final s in (p.getStringList('groomingFreqDays') ?? [])) {
        final idx = s.indexOf(':');
        if (idx > 0) {
          final type = s.substring(0, idx);
          final days = int.tryParse(s.substring(idx + 1));
          if (days != null) groomingFreqDays[type] = days;
        }
      }

      notifMeals  = p.getBool('notifMeals')  ?? true;
      notifWalks  = p.getBool('notifWalks')  ?? true;
      notifHealth = p.getBool('notifHealth') ?? true;

      meals   = lm;
      walks   = lw;
      vaccines = lv;
      history  = lh;
      weightLog = lwt;

      if (vaccines.isEmpty && dob != null) _buildVaccineSchedule(dob!);
      _loading = false;
      _showOnboarding = isFirstLaunch;
      print('🐕 DEBUG: setState complete, _loading = false');
    });
    
    if (isFirstLaunch) {
      await p.setBool('hasLaunched', true);
    }
    
    print('🐕 DEBUG: _load() finished');
  }

  Future<void> _save() async {
    final p = await SharedPreferences.getInstance();
    await Future.wait([
      p.setString('dogName', dogName),
      p.setString('gender', gender),
      p.setString('breed', breed),
      p.setString('vetName', vetName),
      p.setString('microchip', microchip),
      p.setDouble('weight', weight),
      if (imagePath != null) p.setString('imagePath', imagePath!),
      if (dob != null) p.setString('dob', dob!.toIso8601String()),
      p.setString('lastBath', lastBath),
      p.setString('lastDeworming', lastDeworming),
      p.setString('lastTick', lastTick),
      p.setString('dewormingProduct', dewormingProduct),
      p.setString('tickProduct', tickProduct),
      p.setInt('bathFreqDays', bathFreqDays),
      p.setInt('dewormingFreqMonths', dewormingFreqMonths),
      p.setStringList('groomingLog', groomingLog.map((g) => g.encode()).toList()),
      p.setStringList('groomingFreqDays', groomingFreqDays.entries
          .map((e) => '\${e.key}:\${e.value}').toList()),
      p.setBool('notifMeals', notifMeals),
      p.setBool('notifWalks', notifWalks),
      p.setBool('notifHealth', notifHealth),
      p.setStringList('meals_v2', meals.map((m) => m.encode()).toList()),
      p.setStringList('walks_v2', walks.map((w) => w.encode()).toList()),
      p.setStringList('vaccines', vaccines.map((v) {
        final iso = (v['date'] as DateTime).toIso8601String();
        final note = (v['note'] as String? ?? '').replaceAll('|', ';');
        return '${v['name']}|$iso|${v['done']}|${v['isCore']}|${v['repeatYears']}|$note';
      }).toList()),
      p.setStringList('history', history.map((h) => h.encode()).toList()),
      p.setStringList('weightLog', weightLog.map((w) => w.encode()).toList()),
    ]);
  }

  // ── HELPERS ────────────────────────────────────────────────

  String _dk(DateTime d) =>
      '${d.year.toString().padLeft(4,'0')}-${d.month.toString().padLeft(2,'0')}-${d.day.toString().padLeft(2,'0')}';

  String _fmtDate(DateTime d) => _dk(d);

  String _getAge() {
    if (dob == null) return '';
    final now = DateTime.now();
    int y = now.year - dob!.year, m = now.month - dob!.month;
    if (now.day < dob!.day) m--;
    if (m < 0) { y--; m += 12; }
    if (y == 0) return '$m month${m == 1 ? '' : 's'}';
    return '$y yr${y == 1 ? '' : 's'}';
  }

  // Days since a stored date string. Returns null if not set.
  int? _daysSince(String s) {
    if (s.isEmpty) return null;
    try { return DateTime.now().difference(DateTime.parse(s)).inDays; } catch (_) { return null; }
  }

  DateTime? _nextDue(String lastStr, int days) {
    if (lastStr.isEmpty) return null;
    try { return DateTime.parse(lastStr).add(Duration(days: days)); } catch (_) { return null; }
  }

  HealthStatus _healthStatus(String lastStr, int freqDays) {
    final days = _daysSince(lastStr);
    if (days == null) return HealthStatus.unknown;
    final remaining = freqDays - days;
    if (remaining < 0) return HealthStatus.overdue;
    if (remaining <= 7) return HealthStatus.soon;
    return HealthStatus.ok;
  }

  // ── VACCINE SCHEDULE ────────────────────────────────────────

  void _buildVaccineSchedule(DateTime dogDob) {
    // BUG FIX: Remove existing booster entries to prevent duplicates when DOB changes
    vaccines.removeWhere((v) => 
      v['name'].toString().toLowerCase().contains('booster') ||
      v['name'].toString().contains('(booster)')
    );
    
    final w6  = dogDob.add(const Duration(days: 42));
    final w10 = dogDob.add(const Duration(days: 70));
    final w12 = dogDob.add(const Duration(days: 84));
    final w14 = dogDob.add(const Duration(days: 98));
    final yr1 = w14.add(const Duration(days: 365));
    
    // Only add base vaccines if they don't exist
    final baseVaccines = [
      _vax('DHPP #1', w6,  isCore: true,  repeat: 0,
          note: 'First dose at 6–8 wks. Protects against Distemper, Hepatitis, Parvovirus & Parainfluenza.'),
      _vax('DHPP #2', w10, isCore: true,  repeat: 0,
          note: 'Second dose at 10–12 wks. Must be 3–4 weeks after #1.'),
      _vax('DHPP #3', w14, isCore: true,  repeat: 0,
          note: 'Third and final puppy dose at 14–16 wks.'),
      _vax('Rabies',  w14, isCore: true,  repeat: 1,
          note: 'Legally required. First dose at 12–16 wks.'),
      _vax('DHPP Booster',  yr1, isCore: true, repeat: 3,
          note: '1-year booster after last puppy dose, then every 3 years.'),
      _vax('Rabies Booster',yr1, isCore: true, repeat: 3,
          note: 'Booster 1 yr after first Rabies shot, then every 1–3 yrs.'),
      _vax('Bordetella', w6,  isCore: false, repeat: 1,
          note: 'Kennel cough. Recommended if your dog boards or goes to dog parks.'),
      _vax('Leptospirosis #1', w12, isCore: false, repeat: 0,
          note: 'Bacterial kidney/liver protection. Two doses 4 wks apart.'),
      _vax('Leptospirosis #2', w14, isCore: false, repeat: 1,
          note: 'Second dose. Annual booster thereafter.'),
    ];
    
    vaccines = baseVaccines;
    vaccines.sort((a,b) => (a['date'] as DateTime).compareTo(b['date'] as DateTime));
  }

  Map<String,dynamic> _vax(String name, DateTime date,
      {required bool isCore, required int repeat, required String note}) =>
      {'name':name,'date':date,'done':false,'isCore':isCore,'repeatYears':repeat,'note':note};

  // ── VACCINE COMPUTED ────────────────────────────────────────

  Map<String,dynamic>? get _nextVax {
    final p = vaccines.where((v) => !v['done']).toList();
    if (p.isEmpty) return null;
    p.sort((a,b) => (a['date'] as DateTime).compareTo(b['date'] as DateTime));
    return p.first;
  }

  bool get _allCoreDone => vaccines.isNotEmpty &&
      vaccines.where((v) => v['isCore'] == true).every((v) => v['done'] == true);
  int get _coreDone  => vaccines.where((v) => v['isCore'] == true && v['done'] == true).length;
  int get _coreTotal => vaccines.where((v) => v['isCore'] == true).length;

  Future<void> _markVaxDone(Map<String,dynamic> v) async {
    setState(() {
      v['done'] = true;
      final rep = v['repeatYears'] as int;
      if (rep > 0) {
        final next = (v['date'] as DateTime).add(Duration(days: 365 * rep));
        final bName = '${v['name']} (booster)';
        if (!vaccines.any((x) => x['name'] == bName && (x['date'] as DateTime).year == next.year)) {
          vaccines.add({'name':bName,'date':next,'done':false,'isCore':v['isCore'],
              'repeatYears':rep,'note':'Booster for ${v['name']}. Every $rep yr${rep>1?'s':''}'});
          vaccines.sort((a,b) => (a['date'] as DateTime).compareTo(b['date'] as DateTime));
        }
      }
    });
    _addHistory('vaccine', 'Vaccine: ${v['name']}', 'Marked as done');
    await _save();
  }

  // ── HISTORY ─────────────────────────────────────────────────

  void _addHistory(String cat, String title, String note) {
    history.insert(0, HistoryEvent(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      category: cat, title: title, note: note, date: DateTime.now(),
    ));
    if (history.length > 200) history = history.sublist(0, 200);
  }

  // ── SUGGESTIONS ─────────────────────────────────────────────

  List<_Suggestion> get _suggestions {
    final list = <_Suggestion>[];

    final bathDays   = _daysSince(lastBath);
    if (bathDays == null) {
      list.add(_Suggestion(icon: '🛁', title: 'Log first bath',
          body: 'No bath recorded yet. Tap the Bath card to log one.',
          urgency: SugUrgency.info));
    } else if (bathDays > bathFreqDays) {
      list.add(_Suggestion(icon: '🛁', title: 'Bath overdue by ${bathDays - bathFreqDays} days',
          body: '$breed dogs benefit from a bath every ${bathFreqDays ~/ 7} weeks. Tap Bath to update.',
          urgency: SugUrgency.urgent));
    } else if (bathFreqDays - bathDays <= 3) {
      list.add(_Suggestion(icon: '🛁', title: 'Bath due in ${bathFreqDays - bathDays} days',
          body: 'Plan bath time soon to stay on schedule.',
          urgency: SugUrgency.warn));
    }

    final tickDays = _daysSince(lastTick);
    if (tickDays == null) {
      list.add(_Suggestion(icon: '🛡', title: 'No tick prevention logged',
          body: 'Hyderabad\'s climate makes monthly tick prevention critical. Log your first dose.',
          urgency: SugUrgency.warn));
    } else if (tickDays > 30) {
      list.add(_Suggestion(icon: '🛡', title: 'Tick prevention overdue',
          body: '${tickProduct.isNotEmpty ? tickProduct : 'Tick medication'} dose is ${tickDays - 30} days overdue.',
          urgency: SugUrgency.urgent));
    } else if (30 - tickDays <= 5) {
      list.add(_Suggestion(icon: '🛡', title: '${tickProduct.isNotEmpty ? tickProduct : 'Tick dose'} due in ${30 - tickDays} days',
          body: 'Set a reminder so you don\'t miss it.',
          urgency: SugUrgency.warn));
    }

    final dewormDays = _daysSince(lastDeworming);
    final dewormFreq = dewormingFreqMonths * 30;
    if (dewormDays == null) {
      list.add(_Suggestion(icon: '💊', title: 'Log first deworming',
          body: 'No deworming recorded. Puppies should be dewormed every 2–3 months.',
          urgency: SugUrgency.warn));
    } else if (dewormDays > dewormFreq) {
      list.add(_Suggestion(icon: '💊', title: 'Deworming overdue',
          body: '${dewormingProduct.isNotEmpty ? dewormingProduct : 'Deworming'} is overdue by ${dewormDays - dewormFreq} days.',
          urgency: SugUrgency.urgent));
    }

    final nextVax = _nextVax;
    if (nextVax != null) {
      final d = (nextVax['date'] as DateTime).difference(DateTime.now()).inDays;
      if (d < 0) {
        list.add(_Suggestion(icon: '💉', title: '${nextVax['name']} overdue',
            body: 'This vaccine was due ${-d} days ago. Visit your vet soon.',
            urgency: SugUrgency.urgent));
      } else if (d <= 14) {
        list.add(_Suggestion(icon: '💉', title: '${nextVax['name']} due in $d days',
            body: 'Book your vet appointment now to stay on schedule.',
            urgency: SugUrgency.warn));
      }
    }

    // Grooming suggestions per type
    for (final type in kGroomingTypes) {
      if (!groomingLog.any((g) => g.type == type)) continue;
      final status = _groomingStatus(type);
      final last = _lastGroomingDate(type);
      if (last == null) continue;
      final elapsed = DateTime.now().difference(last).inDays;
      final freq = _groomingFreq(type);
      if (status == HealthStatus.overdue) {
        list.add(_Suggestion(icon: '✂', title: '$type overdue by ${elapsed - freq} days',
            body: 'Regular $type keeps ${dogName}\'s coat healthy. Tap Grooming to log a session.',
            urgency: SugUrgency.warn));
      } else if (status == HealthStatus.soon) {
        list.add(_Suggestion(icon: '✂', title: '$type due in ${freq - elapsed} days',
            body: 'Time to book a grooming session soon.',
            urgency: SugUrgency.info));
      }
    }
    if (groomingLog.isEmpty) {
      list.add(_Suggestion(icon: '✂', title: 'Start tracking grooming',
          body: 'Log your first grooming session to get personalised reminders.',
          urgency: SugUrgency.info));
    }

    // Walk tip
    final totalWalks = walks.length;
    if (totalWalks < 2) {
      list.add(_Suggestion(icon: '🦮', title: 'Add more walks',
          body: '$breed dogs need 1–2 hrs of exercise daily. Try adding a morning and evening walk.',
          urgency: SugUrgency.info));
    }

    if (list.isEmpty) {
      list.add(_Suggestion(icon: '🎉', title: 'All good!',
          body: 'Archie is fully up to date on all health care. Great job!',
          urgency: SugUrgency.ok));
    }

    return list;
  }

  // ── MEAL CRUD ───────────────────────────────────────────────

  // Helper: Check if time conflicts with existing walks
  bool _hasTimeConflict(String mealTime, List<WalkEntry> walks) {
    return walks.any((walk) => walk.time == mealTime);
  }

  Future<void> _addMeal() async {
    final r = await showModalBottomSheet<MealEntry>(
        context: context, isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => const _MealSheet());
    if (r == null) return;
    
    // BUG FIX: Check for time conflicts with walks
    if (_hasTimeConflict(r.time, walks)) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('⚠️ This time conflicts with a walk. Please choose a different time.'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }
    
    setState(() { meals.add(r); meals.sort((a,b) => a.time.compareTo(b.time)); });
    await _save(); await NotifService.scheduleMeal(r);
  }

  Future<void> _editMeal(int i) async {
    final r = await showModalBottomSheet<MealEntry>(
        context: context, isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => _MealSheet(existing: meals[i]));
    if (r == null) return;
    
    // BUG FIX: Check for time conflicts (excluding current meal)
    if (_hasTimeConflict(r.time, walks)) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('⚠️ This time conflicts with a walk. Please choose a different time.'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }
    
    await NotifService.cancelMeal(meals[i].id);
    setState(() { meals[i] = r; meals.sort((a,b) => a.time.compareTo(b.time)); });
    await _save(); await NotifService.scheduleMeal(r);
  }

  Future<void> _deleteMeal(int i) async {
    await NotifService.cancelMeal(meals[i].id);
    setState(() => meals.removeAt(i));
    await _save();
  }

  // ── WALK CRUD ────────────────────────────────────────────────

  // Helper: Check if walk time conflicts with existing meals
  bool _hasWalkTimeConflict(String walkTime, List<MealEntry> meals) {
    return meals.any((meal) => meal.time == walkTime);
  }

  Future<void> _addWalk() async {
    final r = await showModalBottomSheet<WalkEntry>(
        context: context, isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => const _WalkSheet());
    if (r == null) return;
    
    // BUG FIX: Check for time conflicts with meals
    if (_hasWalkTimeConflict(r.time, meals)) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('⚠️ This time conflicts with a meal. Please choose a different time.'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }
    
    setState(() { walks.add(r); walks.sort((a,b) => a.time.compareTo(b.time)); });
    await _save(); await NotifService.scheduleWalk(r);
  }

  Future<void> _editWalk(int i) async {
    final r = await showModalBottomSheet<WalkEntry>(
        context: context, isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => _WalkSheet(existing: walks[i]));
    if (r == null) return;
    
    // BUG FIX: Check for time conflicts (excluding current walk)
    if (_hasWalkTimeConflict(r.time, meals)) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('⚠️ This time conflicts with a meal. Please choose a different time.'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }
    
    await NotifService.cancelWalk(walks[i].id);
    setState(() { walks[i] = r; walks.sort((a,b) => a.time.compareTo(b.time)); });
    await _save(); await NotifService.scheduleWalk(r);
  }

  Future<void> _deleteWalk(int i) async {
    await NotifService.cancelWalk(walks[i].id);
    setState(() => walks.removeAt(i));
    await _save();
  }

  // ── IMAGE ───────────────────────────────────────────────────

  Future<void> _pickImage() async {
    try {
      final picked = await ImagePicker().pickImage(source: ImageSource.gallery);
      if (picked == null) return;
      final dir = await getApplicationDocumentsDirectory();
      final img = await File(picked.path).copy('${dir.path}/${picked.name}');
      setState(() => imagePath = img.path);
      await _save();
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not load image.')));
    }
  }

  // ── OPEN SHEETS ─────────────────────────────────────────────

  void _openVaxDetail() {
    showModalBottomSheet(context: context, isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => StatefulBuilder(
          builder: (ctx, setSht) => _VaxSheet(
            vaccines: vaccines, coreDone: _coreDone, coreTotal: _coreTotal,
            allCoreDone: _allCoreDone, fmtDate: _fmtDate,
            onMarkDone: (v) async { await _markVaxDone(v); setSht((){}); setState((){}); },
            onReset: () async {
              Navigator.pop(context);
              if (dob != null) { setState(() => _buildVaccineSchedule(dob!)); await _save(); }
            },
          ),
        ));
  }

  void _openHealthCard(String type) {
    if (type == 'grooming') { _openGroomingSheet(); return; }
    if (type == 'bath')     { _openBathSheet();     return; }
    showModalBottomSheet(context: context, isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => _HealthCardSheet(
          type: type, lastDate: _getLastDate(type),
          product: _getProduct(type), freqDays: _getFreqDays(type),
          fmtDate: _fmtDate,
          onSave: (date, product) async {
            setState(() {
              _setLastDate(type, date);
              _setProduct(type, product);
            });
            _addHistory(type, '${_typeName(type)} logged', product.isNotEmpty ? product : '');
            await _save();
            Navigator.pop(context);
          },
        ));
  }

  String _getLastDate(String t) {
    switch(t) {
      case 'bath':      return lastBath;
      case 'deworming': return lastDeworming;
      case 'tick':      return lastTick;
      default:          return '';
    }
  }
  void _setLastDate(String t, String d) {
    switch(t) {
      case 'bath':      lastBath = d;
      case 'deworming': lastDeworming = d;
      case 'tick':      lastTick = d;
    }
  }
  String _getProduct(String t) {
    switch(t) {
      case 'deworming': return dewormingProduct;
      case 'tick':      return tickProduct;
      default:          return '';
    }
  }
  void _setProduct(String t, String v) {
    switch(t) {
      case 'deworming': dewormingProduct = v;
      case 'tick':      tickProduct = v;
    }
  }
  int _getFreqDays(String t) {
    switch(t) {
      case 'bath':      return bathFreqDays;
      case 'deworming': return dewormingFreqMonths * 30;
      case 'tick':      return 30;
      default:          return 30;
    }
  }
  String _typeName(String t) {
    switch(t) {
      case 'bath':      return 'Bath';
      case 'deworming': return 'Deworming';
      case 'tick':      return 'Tick Prevention';
      default:          return t;
    }
  }

  // ── GROOMING HELPERS ────────────────────────────────────────

  // Last logged date for a given grooming type
  DateTime? _lastGroomingDate(String type) {
    final entries = groomingLog.where((g) => g.type == type).toList();
    if (entries.isEmpty) return null;
    entries.sort((a, b) => b.date.compareTo(a.date));
    return entries.first.date;
  }

  // Effective frequency for a grooming type (user override or default)
  int _groomingFreq(String type) =>
      groomingFreqDays[type] ?? kGroomingDefaultDays[type] ?? 30;

  // Status for a grooming type
  HealthStatus _groomingStatus(String type) {
    final last = _lastGroomingDate(type);
    if (last == null) return HealthStatus.unknown;
    final elapsed = DateTime.now().difference(last).inDays;
    final freq = _groomingFreq(type);
    if (elapsed > freq) return HealthStatus.overdue;
    if (freq - elapsed <= 5) return HealthStatus.soon;
    return HealthStatus.ok;
  }

  // Overall grooming status — worst across all types ever logged
  HealthStatus get _overallGroomingStatus {
    if (groomingLog.isEmpty) return HealthStatus.unknown;
    final statuses = kGroomingTypes
        .where((t) => groomingLog.any((g) => g.type == t))
        .map(_groomingStatus)
        .toList();
    if (statuses.any((s) => s == HealthStatus.overdue)) return HealthStatus.overdue;
    if (statuses.any((s) => s == HealthStatus.soon))    return HealthStatus.soon;
    return HealthStatus.ok;
  }

  // Next due grooming type (soonest overdue or due)
  String? get _nextGroomingType {
    final candidates = kGroomingTypes
        .where((t) => groomingLog.any((g) => g.type == t))
        .toList();
    if (candidates.isEmpty) return null;
    candidates.sort((a, b) {
      final la = _lastGroomingDate(a);
      final lb = _lastGroomingDate(b);
      final da = la == null ? -999 : DateTime.now().difference(la).inDays - _groomingFreq(a);
      final db = lb == null ? -999 : DateTime.now().difference(lb).inDays - _groomingFreq(b);
      return db.compareTo(da); // most overdue first
    });
    return candidates.first;
  }

  // Open grooming bottom sheet
  void _openGroomingSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _GroomingSheet(
        groomingLog: groomingLog,
        groomingFreqDays: groomingFreqDays,
        fmtDate: _fmtDate,
        onLogSession: (entry, freqOverrides) async {
          if (entry.notes == '__freq_update_only__') {
            setState(() => groomingFreqDays.addAll(freqOverrides));
            await _save();
            if (mounted) Navigator.pop(context);
            return;
          }
          setState(() {
            groomingLog.insert(0, entry);
            groomingFreqDays.addAll(freqOverrides);
            // Auto-sync bath log if a bath-inclusive service was selected
            if (entry.includesBath) {
              lastBath = entry.date.toIso8601String().split('T')[0];
            }
          });
          final svcLabel = entry.services.join(', ');
          _addHistory(
            'grooming',
            'Grooming: $svcLabel',
            '${entry.location == 'Salon' && entry.storeName.isNotEmpty ? entry.storeName : entry.location}'
            '${entry.notes.isNotEmpty ? " · ${entry.notes}" : ""}'
            '${entry.includesBath ? " · Bath log updated" : ""}',
          );
          await _save();
          if (mounted) Navigator.pop(context);
        },
      ),
    );
  }

  // Open bath sheet
  void _openBathSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _BathSheet(
        lastBath: lastBath,
        freqDays: bathFreqDays,
        fmtDate: _fmtDate,
        onSave: (date, freq) async {
          setState(() { lastBath = date; bathFreqDays = freq; });
          _addHistory('bath', 'Bath logged',
              'Frequency set to every ${freq} days');
          await _save();
          if (mounted) Navigator.pop(context);
        },
      ),
    );
  }

  // ── BUILD ────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    print('🐕 DEBUG: build() called, _loading = $_loading, _showOnboarding = $_showOnboarding');
    if (_loading) {
      print('🐕 DEBUG: Showing loading spinner');
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()));
    }

    if (_showOnboarding) {
      return _OnboardingScreen(
        onComplete: (name, breed, gender, dob) async {
          setState(() {
            dogName = name;
            this.breed = breed;
            this.gender = gender;
            this.dob = dob;
            if (dob != null) _buildVaccineSchedule(dob);
            _showOnboarding = false;
          });
          await _save();
        },
      );
    }

    print('🐕 DEBUG: Rendering tabs, current tab = $_tab');
    final tabs = [
      _HomeTab(state: this),
      _HealthTab(state: this),
      _RecordsTab(state: this),
      _ProfileTab(state: this),
    ];

    final tabTitles = ['Today', 'Health', 'Records', 'Profile'];

    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        title: Row(children: [
          const Text('🐾', style: TextStyle(fontSize: 20)),
          const SizedBox(width: 8),
          Text(tabTitles[_tab],
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 18)),
        ]),
        actions: [
          if (_tab == 0)
            IconButton(
              icon: const Icon(Icons.notifications_outlined),
              onPressed: () {},
            ),
          if (_tab == 3)
            IconButton(
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => _openEditDog(),
            ),
        ],
      ),
      body: tabs[_tab],
      bottomNavigationBar: _BottomNav(
        currentIndex: _tab,
        onTap: (i) => setState(() => _tab = i),
      ),
    );
  }

  Future<void> _openEditDog() async {
    final r = await Navigator.push<Map<String,dynamic>>(context,
        MaterialPageRoute(builder: (_) => EditDogScreen(
            name: dogName, breed: breed, gender: gender, dob: dob,
            vetName: vetName, microchip: microchip, weight: weight)));
    if (r == null) return;
    final DateTime? nd = r['dob'];
    setState(() {
      dogName = r['name']; breed = r['breed']; gender = r['gender'];
      dob = nd; vetName = r['vetName']; microchip = r['microchip'];
      weight = r['weight'];
      if (nd != dob && nd != null && !vaccines.any((v) => v['done'])) {
        _buildVaccineSchedule(nd);
      }
    });
    await _save();
  }
}

// ───────────────────────────────────────────────────────────────
// BEAUTIFUL BOTTOM NAV BAR
// ───────────────────────────────────────────────────────────────

class _BottomNav extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;

  const _BottomNav({required this.currentIndex, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final items = [
      _NavItem(icon: Icons.home_outlined,      activeIcon: Icons.home_rounded,         label: 'Today'),
      _NavItem(icon: Icons.favorite_outline,   activeIcon: Icons.favorite_rounded,     label: 'Health'),
      _NavItem(icon: Icons.history_outlined,   activeIcon: Icons.history_rounded,      label: 'Records'),
      _NavItem(icon: Icons.pets_outlined,      activeIcon: Icons.pets,                 label: 'Profile'),
    ];

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Colors.grey.shade200, width: 0.5)),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.06), blurRadius: 16, offset: const Offset(0, -4)),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              child: Row(
                children: List.generate(items.length, (i) {
              final item = items[i];
              final isActive = i == currentIndex;
              return Expanded(
                child: GestureDetector(
                  onTap: () => onTap(i),
                  behavior: HitTestBehavior.opaque,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    curve: Curves.easeInOut,
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    decoration: BoxDecoration(
                      color: isActive ? kBrown.withOpacity(0.08) : Colors.transparent,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 200),
                          child: Icon(
                            isActive ? item.activeIcon : item.icon,
                            key: ValueKey(isActive),
                            color: isActive ? kBrown : Colors.grey.shade500,
                            size: isActive ? 26 : 24,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(item.label,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: isActive ? FontWeight.w600 : FontWeight.w400,
                            color: isActive ? kBrown : Colors.grey.shade500,
                          ),
                        ),
                        const SizedBox(height: 2),
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          width: isActive ? 18 : 0,
                          height: 3,
                          decoration: BoxDecoration(
                            color: kBrown,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
        Text(
          'v0.1-Test',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 9,
            color: Colors.grey.shade400,
            fontWeight: FontWeight.w500,
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(height: 4),
      ],
    ),
  ),
);
  }
}

class _NavItem {
  final IconData icon, activeIcon;
  final String label;
  const _NavItem({required this.icon, required this.activeIcon, required this.label});
}

// ───────────────────────────────────────────────────────────────
// TAB 1 — HOME
// ───────────────────────────────────────────────────────────────

class _HomeTab extends StatelessWidget {
  final _RootScreenState state;
  const _HomeTab({required this.state});

  @override
  Widget build(BuildContext context) {
    final s = state;
    final hasNoData = s.meals.isEmpty && s.walks.isEmpty && s.dob == null;
    
    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 20),
      children: [
        // Welcome banner for new users
        if (hasNoData)
          Container(
            margin: const EdgeInsets.only(bottom: 14),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Colors.brown.shade400, Colors.brown.shade600],
              ),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(children: [
              const Text('👋 Welcome to PawPulse!',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold,
                      color: Colors.white)),
              const SizedBox(height: 8),
              const Text(
                  'Start by adding meals and walks below, then tap the Edit icon to set your dog\'s date of birth.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13, color: Colors.white)),
            ]),
          ),
        
        // Dog profile mini card
        _DogHeroCard(state: s),
        const SizedBox(height: 14),

        // Meals
        _SectionLabel('Today\'s Meals 🍗'),
        const SizedBox(height: 6),
        _RoutineCard(
          items: s.meals.asMap().entries.map((e) {
            final i = e.key; final m = e.value;
            return _RoutineTile(
              key: ValueKey(m.id),
              icon: Icons.restaurant_rounded,
              accentColor: const Color(0xFFE65100),
              title: m.name.isNotEmpty ? m.name : 'Meal',
              time: m.time,
              badge: null,
              notifyMin: m.notifyMinutes,
              done: m.done,
              onToggle: () { s.setState(() => m.done = !m.done); s._save(); },
              onEdit: () => s._editMeal(i),
              onDelete: () => s._deleteMeal(i),
            );
          }).toList(),
          onAdd: s._addMeal,
          addLabel: 'Add meal',
          doneCount: s.meals.where((m) => m.done).length,
          total: s.meals.length,
          progressColor: const Color(0xFFE65100),
        ),
        const SizedBox(height: 10),

        // Walks
        _SectionLabel('Today\'s Walks 🦮'),
        const SizedBox(height: 6),
        _RoutineCard(
          items: s.walks.asMap().entries.map((e) {
            final i = e.key; final w = e.value;
            return _RoutineTile(
              key: ValueKey(w.id),
              icon: _walkIcon(w.type),
              accentColor: const Color(0xFF00695C),
              title: w.name.isNotEmpty ? w.name : w.type,
              time: w.time,
              badge: w.type,
              notifyMin: w.notifyMinutes,
              done: w.done,
              onToggle: () { s.setState(() => w.done = !w.done); s._save(); },
              onEdit: () => s._editWalk(i),
              onDelete: () => s._deleteWalk(i),
            );
          }).toList(),
          onAdd: s._addWalk,
          addLabel: 'Add walk',
          doneCount: s.walks.where((w) => w.done).length,
          total: s.walks.length,
          progressColor: const Color(0xFF00695C),
        ),
        const SizedBox(height: 10),

        // Quick health overview
        _SectionLabel('Health Overview'),
        const SizedBox(height: 6),
        _QuickHealthGrid(state: s),
      ],
    );
  }

  IconData _walkIcon(String t) {
    switch(t) {
      case 'Potty Break':  return Icons.wc_rounded;
      case 'Exercise':     return Icons.directions_run_rounded;
      case 'Evening Walk': return Icons.nights_stay_rounded;
      default:             return Icons.wb_sunny_rounded;
    }
  }
}

// ───────────────────────────────────────────────────────────────
// TAB 2 — HEALTH
// ───────────────────────────────────────────────────────────────

class _HealthTab extends StatelessWidget {
  final _RootScreenState state;
  const _HealthTab({required this.state});

  @override
  Widget build(BuildContext context) {
    final s = state;
    final sugs = s._suggestions;
    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 20),
      children: [
        if (sugs.isNotEmpty) ...[
          _SectionLabel('Suggestions'),
          const SizedBox(height: 6),
          ...sugs.map((sg) => _SuggestionCard(sug: sg)),
          const SizedBox(height: 10),
        ],
        _SectionLabel('Vaccination'),
        const SizedBox(height: 6),
        _VaxSummaryCard(
          allCoreDone: s._allCoreDone, coreDone: s._coreDone,
          coreTotal: s._coreTotal, nextVaccine: s._nextVax,
          fmtDate: s._fmtDate, onTap: s._openVaxDetail,
        ),
        const SizedBox(height: 10),
        _SectionLabel('Care Schedule'),
        const SizedBox(height: 6),
        _HealthDetailCard(
          icon: Icons.shower_rounded, iconBg: const Color(0xFFE3F2FD),
          iconColor: const Color(0xFF1565C0), title: 'Bath',
          status: s._healthStatus(s.lastBath, s.bathFreqDays),
          lastDate: s.lastBath, freqDays: s.bathFreqDays,
          product: '', fmtDate: s._fmtDate,
          onTap: () => s._openHealthCard('bath'),
        ),
        _GroomingDetailCard(state: s),
        _HealthDetailCard(
          icon: Icons.medication_rounded, iconBg: const Color(0xFFFFF8E1),
          iconColor: const Color(0xFFE65100), title: 'Deworming',
          status: s._healthStatus(s.lastDeworming, s.dewormingFreqMonths * 30),
          lastDate: s.lastDeworming, freqDays: s.dewormingFreqMonths * 30,
          product: s.dewormingProduct, fmtDate: s._fmtDate,
          onTap: () => s._openHealthCard('deworming'),
        ),
        _HealthDetailCard(
          icon: Icons.shield_rounded, iconBg: const Color(0xFFEDE7F6),
          iconColor: const Color(0xFF4527A0), title: 'Tick Prevention',
          status: s._healthStatus(s.lastTick, 30),
          lastDate: s.lastTick, freqDays: 30,
          product: s.tickProduct, fmtDate: s._fmtDate,
          onTap: () => s._openHealthCard('tick'),
        ),
      ],
    );
  }
}

// ───────────────────────────────────────────────────────────────
// TAB 3 — RECORDS
// ───────────────────────────────────────────────────────────────

class _RecordsTab extends StatelessWidget {
  final _RootScreenState state;
  const _RecordsTab({required this.state});

  @override
  Widget build(BuildContext context) {
    final s = state;
    final vaxDone = s.vaccines.where((v) => v['done'] == true).length;
    final bathCount = s.history.where((h) => h.category == 'bath').length;

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 20),
      children: [
        // Stats row
        Row(children: [
          _StatBox(label: 'Vaccines', value: vaxDone.toString(), icon: Icons.vaccines_rounded, color: Colors.green),
          const SizedBox(width: 8),
          _StatBox(label: 'Baths', value: bathCount.toString(), icon: Icons.shower_rounded, color: Colors.blue),
          const SizedBox(width: 8),
          _StatBox(
            label: 'Weight',
            value: s.weight > 0 ? '${s.weight.toStringAsFixed(1)}kg' : '—',
            icon: Icons.monitor_weight_rounded, color: Colors.orange,
          ),
        ]),
        const SizedBox(height: 14),

        // Weight log
        _SectionLabel('Weight Log'),
        const SizedBox(height: 6),
        _WeightCard(state: s),
        const SizedBox(height: 14),

        // History timeline
        _SectionLabel('History'),
        const SizedBox(height: 6),
        if (s.history.isEmpty)
          _EmptyState(icon: Icons.history_rounded,
              message: 'No history yet.\nEvents will appear here as you log care.'),
        ...s.history.map((h) => _HistoryTile(event: h)),
      ],
    );
  }
}

// ───────────────────────────────────────────────────────────────
// TAB 4 — PROFILE
// ───────────────────────────────────────────────────────────────

class _ProfileTab extends StatelessWidget {
  final _RootScreenState state;
  const _ProfileTab({required this.state});

  @override
  Widget build(BuildContext context) {
    final s = state;
    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 20),
      children: [
        // Big profile card
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(children: [
              GestureDetector(
                onTap: s._pickImage,
                child: Stack(children: [
                  CircleAvatar(
                    radius: 52,
                    backgroundColor: const Color(0xFFD7CCC8),
                    backgroundImage: (s.imagePath != null && File(s.imagePath!).existsSync())
                        ? FileImage(File(s.imagePath!)) : null,
                    child: (s.imagePath == null || !File(s.imagePath!).existsSync())
                        ? const Icon(Icons.pets, size: 44, color: kBrown) : null,
                  ),
                  Positioned(bottom: 0, right: 0,
                    child: Container(
                      width: 28, height: 28,
                      decoration: const BoxDecoration(color: kBrown, shape: BoxShape.circle),
                      child: const Icon(Icons.camera_alt_rounded, color: Colors.white, size: 16),
                    ),
                  ),
                ]),
              ),
              const SizedBox(height: 14),
              Text(s.dogName, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              Text('${s.breed} · ${s.gender}',
                  style: TextStyle(fontSize: 14, color: Colors.grey.shade600)),
              if (s._getAge().isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(s._getAge(), style: TextStyle(fontSize: 13, color: Colors.grey.shade500)),
              ],
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () => s._openEditDog(),
                icon: const Icon(Icons.edit_outlined, size: 16),
                label: const Text('Edit Profile'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: kBrown,
                  side: const BorderSide(color: kBrown),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
              ),
            ]),
          ),
        ),

        const SizedBox(height: 10),
        _SectionLabel('Details'),
        const SizedBox(height: 6),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(4),
            child: Column(children: [
              _InfoRow(label: 'Date of Birth', value: s.dob != null ? s._fmtDate(s.dob!) : 'Not set'),
              _InfoRow(label: 'Age', value: s._getAge().isNotEmpty ? s._getAge() : 'Not set'),
              _InfoRow(label: 'Weight', value: s.weight > 0 ? '${s.weight.toStringAsFixed(1)} kg' : 'Not set'),
              _InfoRow(label: 'Microchip', value: s.microchip.isNotEmpty ? s.microchip : 'Not set'),
              _InfoRow(label: 'Vet', value: s.vetName.isNotEmpty ? s.vetName : 'Not set', last: true),
            ]),
          ),
        ),

        const SizedBox(height: 10),
        _SectionLabel('Notifications'),
        const SizedBox(height: 6),
        Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Column(children: [
              _SwitchRow(
                label: 'Meal reminders', icon: Icons.restaurant_rounded,
                iconColor: const Color(0xFFE65100),
                value: s.notifMeals,
                onChanged: (v) { s.setState(() => s.notifMeals = v); s._save(); },
              ),
              _SwitchRow(
                label: 'Walk reminders', icon: Icons.directions_walk_rounded,
                iconColor: const Color(0xFF00695C),
                value: s.notifWalks,
                onChanged: (v) { s.setState(() => s.notifWalks = v); s._save(); },
              ),
              _SwitchRow(
                label: 'Health alerts', icon: Icons.notifications_active_rounded,
                iconColor: kBrown,
                value: s.notifHealth,
                onChanged: (v) { s.setState(() => s.notifHealth = v); s._save(); },
                last: true,
              ),
            ]),
          ),
        ),
      ],
    );
  }
}

// ───────────────────────────────────────────────────────────────
// SHARED WIDGETS
// ───────────────────────────────────────────────────────────────

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);
  @override
  Widget build(BuildContext context) => Text(text,
      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700,
          color: kBrown, letterSpacing: 0.2));
}

class _DogHeroCard extends StatelessWidget {
  final _RootScreenState state;
  const _DogHeroCard({required this.state});
  @override
  Widget build(BuildContext context) {
    final s = state;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(children: [
          GestureDetector(
            onTap: s._pickImage,
            child: CircleAvatar(
              radius: 34,
              backgroundColor: const Color(0xFFD7CCC8),
              backgroundImage: (s.imagePath != null && File(s.imagePath!).existsSync())
                  ? FileImage(File(s.imagePath!)) : null,
              child: (s.imagePath == null || !File(s.imagePath!).existsSync())
                  ? const Icon(Icons.pets, size: 28, color: kBrown) : null,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(s.dogName,
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 2),
            Text('${s.breed} · ${s.gender}',
                style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
            if (s._getAge().isNotEmpty) Text(s._getAge(),
                style: TextStyle(fontSize: 12, color: Colors.grey.shade500)),
          ])),
          // Urgency badge
          Builder(builder: (_) {
            final sugs = s._suggestions;
            final urgent = sugs.where((sg) => sg.urgency == SugUrgency.urgent).length;
            if (urgent == 0) return const SizedBox.shrink();
            return Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.red.shade50,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.red.shade200),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.warning_rounded, size: 12, color: Colors.red.shade700),
                const SizedBox(width: 4),
                Text('$urgent alert${urgent > 1 ? 's' : ''}',
                    style: TextStyle(fontSize: 11, color: Colors.red.shade700,
                        fontWeight: FontWeight.w600)),
              ]),
            );
          }),
        ]),
      ),
    );
  }
}

class _RoutineCard extends StatelessWidget {
  final List<Widget> items;
  final VoidCallback onAdd;
  final String addLabel;
  final int doneCount, total;
  final Color progressColor;

  const _RoutineCard({required this.items, required this.onAdd,
      required this.addLabel, required this.doneCount, required this.total,
      required this.progressColor});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (total > 0) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 6),
            child: Row(children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: total == 0 ? 0 : doneCount / total,
                    minHeight: 5,
                    backgroundColor: Colors.grey.shade100,
                    valueColor: AlwaysStoppedAnimation(progressColor),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Text('$doneCount/$total',
                  style: TextStyle(fontSize: 11, color: Colors.grey.shade500,
                      fontWeight: FontWeight.w600)),
            ]),
          ),
          Divider(height: 1, color: Colors.grey.shade100),
        ],
        if (items.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
            child: Center(
              child: Column(children: [
                Icon(Icons.info_outline_rounded, size: 32, color: Colors.grey.shade300),
                const SizedBox(height: 8),
                Text('No items yet',
                    style: TextStyle(fontSize: 14, color: Colors.grey.shade600,
                        fontWeight: FontWeight.w500)),
                const SizedBox(height: 4),
                Text('Tap below to add your first one',
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade400)),
              ]),
            ),
          ),
        ...items,
        InkWell(
          onTap: onAdd,
          borderRadius: const BorderRadius.vertical(bottom: Radius.circular(16)),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            child: Row(children: [
              Container(width: 24, height: 24,
                  decoration: BoxDecoration(color: kBrown.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(6)),
                  child: const Icon(Icons.add_rounded, color: kBrown, size: 18)),
              const SizedBox(width: 10),
              Text(addLabel, style: const TextStyle(fontSize: 13, color: kBrown,
                  fontWeight: FontWeight.w600)),
            ]),
          ),
        ),
      ]),
    );
  }
}

class _RoutineTile extends StatelessWidget {
  final IconData icon;
  final Color accentColor;
  final String title, time;
  final String? badge;
  final int notifyMin;
  final bool done;
  final VoidCallback onToggle, onEdit, onDelete;

  const _RoutineTile({
    super.key, required this.icon, required this.accentColor, required this.title,
    required this.time, required this.badge, required this.notifyMin,
    required this.done, required this.onToggle, required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Dismissible(
      key: key!,
      direction: DismissDirection.endToStart,
      confirmDismiss: (_) async => await showDialog<bool>(
        context: context,
        builder: (_) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text('Remove this entry?'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
            TextButton(onPressed: () => Navigator.pop(context, true),
                child: const Text('Remove', style: TextStyle(color: Colors.red))),
          ],
        ),
      ) ?? false,
      onDismissed: (_) => onDelete(),
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(
          color: Colors.red.shade50,
          border: Border(bottom: BorderSide(color: Colors.grey.shade100)),
        ),
        child: const Icon(Icons.delete_rounded, color: Colors.red),
      ),
      child: InkWell(
        onTap: onToggle, onLongPress: onEdit,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 38, height: 38,
              decoration: BoxDecoration(
                color: done ? Colors.green.shade100 : accentColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(done ? Icons.check_rounded : icon,
                  color: done ? Colors.green.shade700 : accentColor, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(child: Text(title,
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600,
                        decoration: done ? TextDecoration.lineThrough : null,
                        color: done ? Colors.grey : null))),
                if (badge != null)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(
                        color: const Color(0xFFEDE7F6),
                        borderRadius: BorderRadius.circular(20)),
                    child: Text(badge!, style: const TextStyle(fontSize: 9,
                        color: Color(0xFF4527A0), fontWeight: FontWeight.w600)),
                  ),
              ]),
              const SizedBox(height: 3),
              Row(children: [
                Icon(Icons.schedule_rounded, size: 11, color: Colors.grey.shade400),
                const SizedBox(width: 3),
                Text(time, style: TextStyle(fontSize: 11, color: Colors.grey.shade500)),
                if (notifyMin > 0) ...[
                  const SizedBox(width: 8),
                  Icon(Icons.notifications_active_rounded, size: 11, color: Colors.amber.shade600),
                  const SizedBox(width: 3),
                  Text('$notifyMin min',
                      style: TextStyle(fontSize: 11, color: Colors.amber.shade700)),
                ],
              ]),
            ])),
            IconButton(icon: Icon(Icons.edit_outlined, size: 17, color: Colors.grey.shade400),
                onPressed: onEdit, constraints: const BoxConstraints(),
                padding: const EdgeInsets.only(left: 8)),
          ]),
        ),
      ),
    );
  }
}

class _QuickHealthGrid extends StatelessWidget {
  final _RootScreenState state;
  const _QuickHealthGrid({required this.state});

  @override
  Widget build(BuildContext context) {
    final s = state;
    final items = [
      _QuickHealthItem('Vaccination', _vaxStatus(s), Icons.vaccines_rounded),
      _QuickHealthItem('Bath', s._healthStatus(s.lastBath, s.bathFreqDays), Icons.shower_rounded),
      _QuickHealthItem('Grooming', s._overallGroomingStatus, Icons.content_cut_rounded),
      _QuickHealthItem('Deworming', s._healthStatus(s.lastDeworming, s.dewormingFreqMonths*30), Icons.medication_rounded),
      _QuickHealthItem('Tick Prev.', s._healthStatus(s.lastTick, 30), Icons.shield_rounded),
    ];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Wrap(
          spacing: 8, runSpacing: 8,
          children: items.map((item) {
            Color bg, fg;
            IconData statusIcon;
            switch (item.status) {
              case HealthStatus.ok:
                bg = Colors.green.shade50; fg = Colors.green.shade700;
                statusIcon = Icons.check_circle_rounded;
              case HealthStatus.soon:
                bg = Colors.orange.shade50; fg = Colors.orange.shade700;
                statusIcon = Icons.schedule_rounded;
              case HealthStatus.overdue:
                bg = Colors.red.shade50; fg = Colors.red.shade700;
                statusIcon = Icons.warning_rounded;
              default:
                bg = Colors.grey.shade50; fg = Colors.grey.shade600;
                statusIcon = Icons.help_outline_rounded;
            }
            return Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(10)),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(statusIcon, size: 13, color: fg),
                const SizedBox(width: 5),
                Text(item.label, style: TextStyle(fontSize: 12, color: fg, fontWeight: FontWeight.w500)),
              ]),
            );
          }).toList(),
        ),
      ),
    );
  }

  HealthStatus _vaxStatus(_RootScreenState s) {
    final next = s._nextVax;
    if (s._allCoreDone) return HealthStatus.ok;
    if (next == null) return HealthStatus.unknown;
    final d = (next['date'] as DateTime).difference(DateTime.now()).inDays;
    if (d < 0) return HealthStatus.overdue;
    if (d <= 14) return HealthStatus.soon;
    return HealthStatus.ok;
  }
}

class _QuickHealthItem {
  final String label;
  final HealthStatus status;
  final IconData icon;
  const _QuickHealthItem(this.label, this.status, this.icon);
}

enum HealthStatus { ok, soon, overdue, unknown }

// ───────────────────────────────────────────────────────────────
// SUGGESTION CARD
// ───────────────────────────────────────────────────────────────

enum SugUrgency { ok, info, warn, urgent }

class _Suggestion {
  final String icon, title, body;
  final SugUrgency urgency;
  const _Suggestion({required this.icon, required this.title,
      required this.body, required this.urgency});
}

class _SuggestionCard extends StatelessWidget {
  final _Suggestion sug;
  const _SuggestionCard({required this.sug});

  @override
  Widget build(BuildContext context) {
    Color bg, border, textC;
    switch (sug.urgency) {
      case SugUrgency.urgent:
        bg = Colors.red.shade50; border = Colors.red.shade200;
        textC = Colors.red.shade800;
      case SugUrgency.warn:
        bg = Colors.orange.shade50; border = Colors.orange.shade200;
        textC = Colors.orange.shade800;
      case SugUrgency.ok:
        bg = Colors.green.shade50; border = Colors.green.shade200;
        textC = Colors.green.shade800;
      default:
        bg = Colors.blue.shade50; border = Colors.blue.shade200;
        textC = Colors.blue.shade800;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: bg, borderRadius: BorderRadius.circular(14),
        border: Border.all(color: border),
      ),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(sug.icon, style: const TextStyle(fontSize: 22)),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(sug.title,
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: textC)),
          const SizedBox(height: 4),
          Text(sug.body, style: TextStyle(fontSize: 12, color: textC.withOpacity(0.85),
              height: 1.4)),
        ])),
      ]),
    );
  }
}

// ───────────────────────────────────────────────────────────────
// HEALTH DETAIL CARD  (Bath, Grooming, Deworming, Tick)
// ───────────────────────────────────────────────────────────────

class _HealthDetailCard extends StatelessWidget {
  final IconData icon;
  final Color iconBg, iconColor;
  final String title, lastDate, product;
  final HealthStatus status;
  final int freqDays;
  final String Function(DateTime) fmtDate;
  final VoidCallback onTap;

  const _HealthDetailCard({
    required this.icon, required this.iconBg, required this.iconColor,
    required this.title, required this.status, required this.lastDate,
    required this.freqDays, required this.product, required this.fmtDate,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    Color pillBg, pillFg;
    String pillLabel;
    switch (status) {
      case HealthStatus.ok:
        pillBg = Colors.green.shade50; pillFg = Colors.green.shade700; pillLabel = 'Up to date';
      case HealthStatus.soon:
        pillBg = Colors.orange.shade50; pillFg = Colors.orange.shade700; pillLabel = 'Due soon';
      case HealthStatus.overdue:
        pillBg = Colors.red.shade50; pillFg = Colors.red.shade700; pillLabel = 'Overdue';
      default:
        pillBg = Colors.grey.shade100; pillFg = Colors.grey.shade600; pillLabel = 'Not set';
    }

    String subText = '';
    if (lastDate.isNotEmpty) {
      try {
        final last = DateTime.parse(lastDate);
        final next = last.add(Duration(days: freqDays));
        final daysLeft = next.difference(DateTime.now()).inDays;
        if (daysLeft < 0) {
          subText = 'Overdue by ${-daysLeft} days · Next: ${fmtDate(next)}';
        } else {
          subText = 'Next due: ${fmtDate(next)} (in $daysLeft days)';
        }
      } catch (_) {}
    } else {
      subText = 'Tap to log first entry';
    }

    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(children: [
            Container(width: 42, height: 42,
                decoration: BoxDecoration(color: iconBg, borderRadius: BorderRadius.circular(12)),
                child: Icon(icon, color: iconColor, size: 22)),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                if (product.isNotEmpty) ...[
                  const SizedBox(width: 6),
                  Text(product, style: TextStyle(fontSize: 11, color: Colors.grey.shade500)),
                ],
              ]),
              const SizedBox(height: 3),
              Text(subText, style: TextStyle(fontSize: 11, color: Colors.grey.shade500)),
            ])),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
              decoration: BoxDecoration(color: pillBg, borderRadius: BorderRadius.circular(20)),
              child: Text(pillLabel, style: TextStyle(fontSize: 11, color: pillFg,
                  fontWeight: FontWeight.w600)),
            ),
          ]),
        ),
      ),
    );
  }
}

// ───────────────────────────────────────────────────────────────
// VACCINATION SUMMARY CARD
// ───────────────────────────────────────────────────────────────

class _VaxSummaryCard extends StatelessWidget {
  final bool allCoreDone;
  final int coreDone, coreTotal;
  final Map<String,dynamic>? nextVaccine;
  final String Function(DateTime) fmtDate;
  final VoidCallback onTap;

  const _VaxSummaryCard({required this.allCoreDone, required this.coreDone,
      required this.coreTotal, required this.nextVaccine,
      required this.fmtDate, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        onTap: onTap, borderRadius: BorderRadius.circular(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          // Header
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: allCoreDone ? Colors.green.shade600 : kBrown,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
            ),
            child: Row(children: [
              Icon(allCoreDone ? Icons.verified_rounded : Icons.vaccines_rounded,
                  color: Colors.white, size: 20),
              const SizedBox(width: 10),
              Expanded(child: Text('Vaccination',
                  style: const TextStyle(color: Colors.white, fontSize: 15,
                      fontWeight: FontWeight.w600))),
              Text('$coreDone/$coreTotal core',
                  style: TextStyle(color: Colors.white.withOpacity(0.8), fontSize: 12)),
              const SizedBox(width: 8),
              const Icon(Icons.chevron_right_rounded, color: Colors.white, size: 20),
            ]),
          ),

          // Progress bar
          ClipRRect(
            child: LinearProgressIndicator(
              value: coreTotal == 0 ? 0 : coreDone / coreTotal,
              minHeight: 5,
              backgroundColor: Colors.grey.shade100,
              valueColor: AlwaysStoppedAnimation(allCoreDone ? Colors.green : kBrown),
            ),
          ),

          // Body
          Padding(
            padding: const EdgeInsets.all(14),
            child: allCoreDone
                ? Row(children: [
                    Icon(Icons.check_circle_rounded, color: Colors.green.shade600, size: 18),
                    const SizedBox(width: 8),
                    const Text('All core vaccinations up to date!',
                        style: TextStyle(fontWeight: FontWeight.w600, color: Colors.green)),
                  ])
                : nextVaccine != null
                    ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('Next due', style: TextStyle(fontSize: 11, color: Colors.grey.shade500)),
                        const SizedBox(height: 2),
                        Text('${nextVaccine!['name']}  ·  ${fmtDate(nextVaccine!['date'] as DateTime)}',
                            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                      ])
                    : Text('Set date of birth to generate schedule.',
                        style: TextStyle(fontSize: 13, color: Colors.grey.shade500)),
          ),
        ]),
      ),
    );
  }
}

// ───────────────────────────────────────────────────────────────
// RECORDS WIDGETS
// ───────────────────────────────────────────────────────────────

class _StatBox extends StatelessWidget {
  final String label, value;
  final IconData icon;
  final Color color;
  const _StatBox({required this.label, required this.value,
      required this.icon, required this.color});

  @override
  Widget build(BuildContext context) => Expanded(
    child: Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.07),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, color: color, size: 20),
        const SizedBox(height: 6),
        Text(value, style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: color)),
        Text(label, style: TextStyle(fontSize: 11, color: Colors.grey.shade500)),
      ]),
    ),
  );
}

class _WeightCard extends StatelessWidget {
  final _RootScreenState state;
  const _WeightCard({required this.state});

  @override
  Widget build(BuildContext context) {
    final s = state;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            const Text('Weight History', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
            TextButton.icon(
              onPressed: () => _logWeight(context, s),
              icon: const Icon(Icons.add, size: 16),
              label: const Text('Log'),
              style: TextButton.styleFrom(foregroundColor: kBrown,
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4)),
            ),
          ]),
          if (s.weightLog.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text('No weight entries yet.',
                  style: TextStyle(fontSize: 13, color: Colors.grey.shade400)),
            )
          else ...[
            const SizedBox(height: 10),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: s.weightLog.reversed.take(8).toList().reversed.map((w) => Padding(
                  padding: const EdgeInsets.only(right: 16),
                  child: Column(children: [
                    Text('${w.kg.toStringAsFixed(1)}kg',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                    const SizedBox(height: 4),
                    Text(_shortDate(w.date),
                        style: TextStyle(fontSize: 10, color: Colors.grey.shade500)),
                  ]),
                )).toList(),
              ),
            ),
          ],
        ]),
      ),
    );
  }

  String _shortDate(DateTime d) {
    const months = ['Jan','Feb','Mar','Apr','May','Jun',
                    'Jul','Aug','Sep','Oct','Nov','Dec'];
    return '${months[d.month-1]} ${d.day}';
  }

  Future<void> _logWeight(BuildContext context, _RootScreenState s) async {
    final ctrl = TextEditingController(
        text: s.weight > 0 ? s.weight.toStringAsFixed(1) : '');
    final result = await showDialog<double>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Log Weight'),
        content: TextField(
          controller: ctrl,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(labelText: 'Weight (kg)', suffixText: 'kg'),
          autofocus: true,
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              final v = double.tryParse(ctrl.text.trim());
              if (v != null && v > 0) Navigator.pop(context, v);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (result != null) {
      s.setState(() {
        s.weight = result;
        s.weightLog.add(WeightEntry(date: DateTime.now(), kg: result));
        s._addHistory('weight', 'Weight logged', '${result.toStringAsFixed(1)} kg');
      });
      await s._save();
    }
  }
}

class _HistoryTile extends StatelessWidget {
  final HistoryEvent event;
  const _HistoryTile({required this.event});

  @override
  Widget build(BuildContext context) {
    Color dot;
    IconData ico;
    switch (event.category) {
      case 'vaccine':   dot = Colors.green.shade400;  ico = Icons.vaccines_rounded;
      case 'bath':      dot = Colors.blue.shade400;   ico = Icons.shower_rounded;
      case 'grooming':  dot = Colors.pink.shade400;   ico = Icons.content_cut_rounded;
      case 'deworming': dot = Colors.orange.shade400; ico = Icons.medication_rounded;
      case 'tick':      dot = Colors.purple.shade400; ico = Icons.shield_rounded;
      case 'weight':    dot = Colors.teal.shade400;   ico = Icons.monitor_weight_rounded;
      default:          dot = Colors.grey.shade400;   ico = Icons.circle;
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Column(children: [
          Container(width: 32, height: 32,
              decoration: BoxDecoration(color: dot.withOpacity(0.15),
                  shape: BoxShape.circle),
              child: Icon(ico, size: 16, color: dot)),
          Container(width: 2, height: 30, color: Colors.grey.shade200),
        ]),
        const SizedBox(width: 10),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(event.title,
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
              if (event.note.isNotEmpty)
                Text(event.note,
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade500)),
              const SizedBox(height: 2),
              Text(_fmtFull(event.date),
                  style: TextStyle(fontSize: 11, color: Colors.grey.shade400)),
              const SizedBox(height: 10),
            ]),
          ),
        ),
      ]),
    );
  }

  String _fmtFull(DateTime d) {
    const months = ['Jan','Feb','Mar','Apr','May','Jun',
                    'Jul','Aug','Sep','Oct','Nov','Dec'];
    return '${months[d.month-1]} ${d.day}, ${d.year}';
  }
}

class _EmptyState extends StatelessWidget {
  final IconData icon;
  final String message;
  const _EmptyState({required this.icon, required this.message});
  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: Column(children: [
        Icon(icon, size: 48, color: Colors.grey.shade300),
        const SizedBox(height: 12),
        Text(message, textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: Colors.grey.shade400, height: 1.6)),
      ]),
    ),
  );
}

// ───────────────────────────────────────────────────────────────
// PROFILE WIDGETS
// ───────────────────────────────────────────────────────────────

class _InfoRow extends StatelessWidget {
  final String label, value;
  final bool last;
  const _InfoRow({required this.label, required this.value, this.last = false});
  @override
  Widget build(BuildContext context) => Column(children: [
    Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      child: Row(children: [
        Text(label, style: TextStyle(fontSize: 13, color: Colors.grey.shade500)),
        const Spacer(),
        Text(value, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
      ]),
    ),
    if (!last) Divider(height: 1, indent: 14, endIndent: 14, color: Colors.grey.shade100),
  ]);
}

class _SwitchRow extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color iconColor;
  final bool value;
  final ValueChanged<bool> onChanged;
  final bool last;

  const _SwitchRow({required this.label, required this.icon, required this.iconColor,
      required this.value, required this.onChanged, this.last = false});

  @override
  Widget build(BuildContext context) => Column(children: [
    Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      child: Row(children: [
        Container(width: 30, height: 30,
            decoration: BoxDecoration(color: iconColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8)),
            child: Icon(icon, size: 16, color: iconColor)),
        const SizedBox(width: 12),
        Expanded(child: Text(label, style: const TextStyle(fontSize: 13))),
        Switch.adaptive(value: value, onChanged: onChanged, activeColor: kBrown),
      ]),
    ),
    if (!last) Divider(height: 1, indent: 14, endIndent: 14, color: Colors.grey.shade100),
  ]);
}

// ───────────────────────────────────────────────────────────────
// VACCINATION DETAIL BOTTOM SHEET
// ───────────────────────────────────────────────────────────────

class _VaxSheet extends StatelessWidget {
  final List<Map<String,dynamic>> vaccines;
  final int coreDone, coreTotal;
  final bool allCoreDone;
  final String Function(DateTime) fmtDate;
  final Future<void> Function(Map<String,dynamic>) onMarkDone;
  final VoidCallback onReset;

  const _VaxSheet({required this.vaccines, required this.coreDone,
      required this.coreTotal, required this.allCoreDone, required this.fmtDate,
      required this.onMarkDone, required this.onReset});

  @override
  Widget build(BuildContext context) {
    final core = vaccines.where((v) => v['isCore'] == true).toList();
    final nonCore = vaccines.where((v) => v['isCore'] == false).toList();

    return Container(
      decoration: const BoxDecoration(
        color: kSurface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: DraggableScrollableSheet(
        expand: false, initialChildSize: 0.88, maxChildSize: 0.95, minChildSize: 0.5,
        builder: (_, scroll) => Column(children: [
          // Handle
          Container(margin: const EdgeInsets.only(top: 12, bottom: 4),
              width: 40, height: 4,
              decoration: BoxDecoration(color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2))),
          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 12, 4),
            child: Row(children: [
              const Icon(Icons.vaccines_rounded, color: kBrown),
              const SizedBox(width: 10),
              const Expanded(child: Text('Vaccination Record',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold))),
              IconButton(
                icon: const Icon(Icons.refresh_rounded),
                tooltip: 'Reset schedule',
                onPressed: () => showDialog(context: context, builder: (_) => AlertDialog(
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  title: const Text('Reset schedule?'),
                  content: const Text('This clears all progress and rebuilds from date of birth.'),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
                    TextButton(onPressed: () { Navigator.pop(context); onReset(); },
                        child: const Text('Reset', style: TextStyle(color: Colors.red))),
                  ],
                )),
              ),
            ]),
          ),
          // Progress
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              ClipRRect(borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: coreTotal == 0 ? 0 : coreDone / coreTotal, minHeight: 8,
                  backgroundColor: Colors.grey.shade200,
                  valueColor: AlwaysStoppedAnimation(allCoreDone ? Colors.green : kBrown),
                )),
              const SizedBox(height: 6),
              Text(allCoreDone ? '✅ All core vaccines up to date'
                  : '$coreDone of $coreTotal core vaccines done',
                style: TextStyle(fontSize: 12,
                    color: allCoreDone ? Colors.green.shade700 : Colors.grey.shade600,
                    fontWeight: allCoreDone ? FontWeight.w600 : FontWeight.normal)),
            ]),
          ),
          const Divider(height: 1),
          Expanded(child: ListView(controller: scroll,
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 32),
            children: [
              _vaxSectionLabel('Core Vaccines'),
              const SizedBox(height: 6),
              ...core.map((v) => _VaxTile(vaccine: v, fmtDate: fmtDate,
                  onMarkDone: () => onMarkDone(v))),
              const SizedBox(height: 14),
              _vaxSectionLabel('Lifestyle Vaccines (Recommended)'),
              Padding(
                padding: const EdgeInsets.only(top: 4, bottom: 8),
                child: Text('Ask your vet which are right for your dog.',
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade500)),
              ),
              ...nonCore.map((v) => _VaxTile(vaccine: v, fmtDate: fmtDate,
                  onMarkDone: () => onMarkDone(v))),
            ],
          )),
        ]),
      ),
    );
  }

  Widget _vaxSectionLabel(String t) => Padding(
    padding: const EdgeInsets.only(bottom: 4),
    child: Text(t, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700,
        color: kBrown, letterSpacing: 0.2)),
  );
}

class _VaxTile extends StatelessWidget {
  final Map<String,dynamic> vaccine;
  final String Function(DateTime) fmtDate;
  final VoidCallback onMarkDone;
  const _VaxTile({required this.vaccine, required this.fmtDate, required this.onMarkDone});

  @override
  Widget build(BuildContext context) {
    final bool done = vaccine['done'] as bool;
    final DateTime date = vaccine['date'] as DateTime;
    final now = DateTime.now();
    final int dl = date.difference(now).inDays;
    final bool overdue = !done && date.isBefore(now);
    final bool soon    = !done && !overdue && dl <= 14;
    final String note  = (vaccine['note'] as String?) ?? '';
    final int repeat   = (vaccine['repeatYears'] as int?) ?? 0;

    Color bg, border, statusColor;
    String statusLabel;
    IconData statusIcon;

    if (done) {
      bg = Colors.green.shade50; border = Colors.green.shade200;
      statusColor = Colors.green.shade700;
      statusLabel = 'Completed · ${fmtDate(date)}';
      statusIcon = Icons.check_circle_rounded;
    } else if (overdue) {
      bg = Colors.red.shade50; border = Colors.red.shade200;
      statusColor = Colors.red.shade700;
      final d = now.difference(date).inDays;
      statusLabel = 'Overdue by $d day${d==1?'':'s'} · ${fmtDate(date)}';
      statusIcon = Icons.warning_amber_rounded;
    } else if (soon) {
      bg = Colors.orange.shade50; border = Colors.orange.shade200;
      statusColor = Colors.orange.shade700;
      statusLabel = 'Due in $dl day${dl==1?'':'s'} · ${fmtDate(date)}';
      statusIcon = Icons.notifications_active_rounded;
    } else {
      bg = Colors.white; border = Colors.grey.shade200;
      statusColor = Colors.grey.shade500;
      statusLabel = 'Due on ${fmtDate(date)}';
      statusIcon = Icons.calendar_today_rounded;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12),
          border: Border.all(color: border)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(statusIcon, color: statusColor, size: 16),
          const SizedBox(width: 8),
          Expanded(child: Text(vaccine['name'] as String,
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600,
                  color: done ? Colors.green.shade800 : null))),
          if (done)
            Container(padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                decoration: BoxDecoration(color: Colors.green.shade100,
                    borderRadius: BorderRadius.circular(20)),
                child: Text('Done', style: TextStyle(fontSize: 10,
                    fontWeight: FontWeight.bold, color: Colors.green.shade800))),
        ]),
        const SizedBox(height: 4),
        Padding(
          padding: const EdgeInsets.only(left: 24),
          child: Text(statusLabel, style: TextStyle(fontSize: 11, color: statusColor)),
        ),
        if (note.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(left: 24, top: 4),
            child: Text(note, style: TextStyle(fontSize: 11, color: Colors.grey.shade500)),
          ),
        if (repeat > 0)
          Padding(
            padding: const EdgeInsets.only(left: 24, top: 3),
            child: Row(children: [
              Icon(Icons.autorenew_rounded, size: 11, color: Colors.grey.shade400),
              const SizedBox(width: 4),
              Text('Repeats every $repeat yr${repeat>1?'s':''}',
                  style: TextStyle(fontSize: 11, color: Colors.grey.shade400)),
            ]),
          ),
        if (!done) ...[
          const SizedBox(height: 10),
          Align(alignment: Alignment.centerRight,
            child: FilledButton.tonalIcon(
              onPressed: onMarkDone,
              icon: const Icon(Icons.check, size: 15),
              label: const Text('Mark as done', style: TextStyle(fontSize: 12)),
              style: FilledButton.styleFrom(
                backgroundColor: overdue ? Colors.red.shade100 : soon ? Colors.orange.shade100 : null,
                foregroundColor: overdue ? Colors.red.shade800 : soon ? Colors.orange.shade800 : null,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                minimumSize: Size.zero, tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
            ),
          ),
        ],
      ]),
    );
  }
}


// ───────────────────────────────────────────────────────────────
// GROOMING DETAIL CARD  (replaces old single-date grooming card)
// ───────────────────────────────────────────────────────────────

class _GroomingDetailCard extends StatelessWidget {
  final _RootScreenState state;
  const _GroomingDetailCard({required this.state});

  @override
  Widget build(BuildContext context) {
    final s = state;
    final overall = s._overallGroomingStatus;
    Color pillBg, pillFg;
    String pillLabel;
    switch (overall) {
      case HealthStatus.ok:
        pillBg = Colors.green.shade50; pillFg = Colors.green.shade700; pillLabel = 'Up to date';
      case HealthStatus.soon:
        pillBg = Colors.orange.shade50; pillFg = Colors.orange.shade700; pillLabel = 'Due soon';
      case HealthStatus.overdue:
        pillBg = Colors.red.shade50; pillFg = Colors.red.shade700; pillLabel = 'Overdue';
      default:
        pillBg = Colors.grey.shade100; pillFg = Colors.grey.shade600; pillLabel = 'Not set';
    }

    return Card(
      child: InkWell(
        onTap: () => s._openHealthCard('grooming'),
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            // Header row
            Row(children: [
              Container(width: 42, height: 42,
                  decoration: BoxDecoration(color: const Color(0xFFFCE4EC),
                      borderRadius: BorderRadius.circular(12)),
                  child: const Icon(Icons.content_cut_rounded,
                      color: Color(0xFFC62828), size: 22)),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Grooming',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                Text(
                  s.groomingLog.isEmpty
                      ? 'Tap to log first session'
                      : '${s.groomingLog.length} session${s.groomingLog.length == 1 ? '' : 's'} logged',
                  style: TextStyle(fontSize: 11, color: Colors.grey.shade500),
                ),
              ])),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(color: pillBg, borderRadius: BorderRadius.circular(20)),
                child: Text(pillLabel, style: TextStyle(fontSize: 11, color: pillFg,
                    fontWeight: FontWeight.w600)),
              ),
            ]),

            if (s.groomingLog.isNotEmpty) ...[
              const SizedBox(height: 10),
              const Divider(height: 1),
              const SizedBox(height: 10),
              // Per-type status rows
              ...kGroomingTypes
                  .where((t) => s.groomingLog.any((g) => g.type == t))
                  .map((type) {
                final last = s._lastGroomingDate(type);
                final freq = s._groomingFreq(type);
                final status = s._groomingStatus(type);
                final elapsed = last != null
                    ? DateTime.now().difference(last).inDays : null;
                final daysLeft = elapsed != null ? freq - elapsed : null;

                Color dotColor;
                String info;
                switch (status) {
                  case HealthStatus.ok:
                    dotColor = Colors.green; info = 'Next in $daysLeft days';
                  case HealthStatus.soon:
                    dotColor = Colors.orange; info = 'Due in $daysLeft days';
                  case HealthStatus.overdue:
                    dotColor = Colors.red;
                    info = 'Overdue by ${elapsed! - freq} days';
                  default:
                    dotColor = Colors.grey; info = 'Not logged';
                }

                return Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(children: [
                    Container(width: 8, height: 8,
                        decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle)),
                    const SizedBox(width: 10),
                    Expanded(child: Text(type,
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500))),
                    Text(info,
                        style: TextStyle(fontSize: 11, color: Colors.grey.shade500)),
                  ]),
                );
              }),
            ],
          ]),
        ),
      ),
    );
  }
}

// ───────────────────────────────────────────────────────────────
// GROOMING BOTTOM SHEET  (log session + set per-type frequency)
// ───────────────────────────────────────────────────────────────

class _GroomingSheet extends StatefulWidget {
  final List<GroomingEntry> groomingLog;
  final Map<String, int> groomingFreqDays;
  final String Function(DateTime) fmtDate;
  final Future<void> Function(GroomingEntry entry, Map<String, int> freqOverrides) onLogSession;

  const _GroomingSheet({
    required this.groomingLog,
    required this.groomingFreqDays,
    required this.fmtDate,
    required this.onLogSession,
  });

  @override
  State<_GroomingSheet> createState() => _GroomingSheetState();
}

class _GroomingSheetState extends State<_GroomingSheet> {
  // Tabs: 0=Log, 1=History, 2=Frequency
  int _tab = 0;

  // Multi-select services (at least one required)
  Set<String> _selectedServices = {kGroomingTypes[0]};
  String _selectedLocation = 'Salon';
  late TextEditingController _storeCtrl;   // store / salon name
  late TextEditingController _notesCtrl;   // extra notes
  DateTime _date = DateTime.now();
  late Map<String, int> _freqEdits;

  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _storeCtrl = TextEditingController();
    _notesCtrl = TextEditingController();
    _freqEdits = Map.from(widget.groomingFreqDays);
  }

  @override
  void dispose() {
    _storeCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
            colorScheme: Theme.of(ctx).colorScheme.copyWith(primary: kBrown)),
        child: child!,
      ),
    );
    if (picked != null) setState(() => _date = picked);
  }

  String _fmt(DateTime d) {
    const months = ['Jan','Feb','Mar','Apr','May','Jun',
                    'Jul','Aug','Sep','Oct','Nov','Dec'];
    return '${months[d.month-1]} ${d.day}, ${d.year}';
  }

  bool get _includesBath =>
      _selectedServices.any((s) => kBathIncludedServices.contains(s));

  void _save() async {
    if (_selectedServices.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select at least one service.')));
      return;
    }
    setState(() => _saving = true);
    final primaryType = _selectedServices.first;
    await widget.onLogSession(
      GroomingEntry(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        type: primaryType,
        services: _selectedServices.toList(),
        date: _date,
        location: _selectedLocation,
        storeName: _storeCtrl.text.trim(),
        notes: _notesCtrl.text.trim(),
      ),
      _freqEdits,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        decoration: const BoxDecoration(
          color: kSurface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.88,
          maxChildSize: 0.95,
          minChildSize: 0.5,
          builder: (_, scrollCtrl) => Column(children: [
            // Handle
            Container(margin: const EdgeInsets.only(top: 12, bottom: 4),
                width: 40, height: 4,
                decoration: BoxDecoration(color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2))),

            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
              child: Row(children: [
                Container(width: 36, height: 36,
                    decoration: BoxDecoration(
                        color: const Color(0xFFFCE4EC), shape: BoxShape.circle),
                    child: const Icon(Icons.content_cut_rounded,
                        color: Color(0xFFC62828), size: 20)),
                const SizedBox(width: 12),
                const Expanded(child: Text('Grooming',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold))),
              ]),
            ),

            // Tab bar
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
              child: Row(children: [
                _TabBtn(label: 'Log Session', active: _tab == 0,
                    onTap: () => setState(() => _tab = 0)),
                const SizedBox(width: 8),
                _TabBtn(label: 'History', active: _tab == 1,
                    onTap: () => setState(() => _tab = 1)),
                const SizedBox(width: 8),
                _TabBtn(label: 'Frequency', active: _tab == 2,
                    onTap: () => setState(() => _tab = 2)),
              ]),
            ),

            const Divider(height: 16),

            Expanded(
              child: ListView(
                controller: scrollCtrl,
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                children: _tab == 0
                    ? _buildLogTab()
                    : _tab == 1
                        ? _buildHistoryTab()
                        : _buildFreqTab(),
              ),
            ),

            if (_tab == 0)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: _saving ? null : _save,
                    style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14)),
                    child: _saving
                        ? const SizedBox(width: 20, height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                        : const Text('Save Session', style: TextStyle(fontSize: 16)),
                  ),
                ),
              ),
          ]),
        ),
      ),
    );
  }

  List<Widget> _buildLogTab() => [
    // ── Services (multi-select) ─────────────────────────
    const Text('Services',
        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.grey)),
    const SizedBox(height: 4),
    const Text('Select all that apply',
        style: TextStyle(fontSize: 11, color: Colors.grey)),
    const SizedBox(height: 8),
    Wrap(spacing: 8, runSpacing: 8, children: kGroomingTypes.map((t) {
      final sel = _selectedServices.contains(t);
      final isBathType = kBathIncludedServices.contains(t);
      return FilterChip(
        label: Text(t),
        selected: sel,
        onSelected: (v) => setState(() {
          if (v) {
            _selectedServices.add(t);
          } else {
            _selectedServices.remove(t);
          }
        }),
        selectedColor: isBathType ? Colors.blue.shade100 : kBrown.withOpacity(0.15),
        checkmarkColor: isBathType ? Colors.blue.shade800 : kBrown,
        labelStyle: TextStyle(
          color: sel
              ? (isBathType ? Colors.blue.shade800 : kBrown)
              : Colors.grey.shade700,
          fontWeight: sel ? FontWeight.w600 : FontWeight.normal,
          fontSize: 12,
        ),
        side: BorderSide(
          color: sel
              ? (isBathType ? Colors.blue.shade300 : kBrown)
              : Colors.grey.shade300,
        ),
      );
    }).toList()),

    // Bath auto-sync notice
    if (_includesBath) ...[
      const SizedBox(height: 10),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.blue.shade50,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.blue.shade200),
        ),
        child: Row(children: [
          Icon(Icons.shower_rounded, size: 15, color: Colors.blue.shade700),
          const SizedBox(width: 8),
          Expanded(child: Text(
            'Bath log will be automatically updated with this date.',
            style: TextStyle(fontSize: 11, color: Colors.blue.shade700),
          )),
        ]),
      ),
    ],

    const SizedBox(height: 16),

    // ── Date ────────────────────────────────────────────
    const Text('Date',
        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.grey)),
    const SizedBox(height: 8),
    InkWell(
      onTap: _pickDate,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(border: Border.all(color: Colors.grey.shade300),
            borderRadius: BorderRadius.circular(12), color: Colors.grey.shade50),
        child: Row(children: [
          const Icon(Icons.calendar_today_rounded, color: kBrown, size: 18),
          const SizedBox(width: 12),
          Text(_fmt(_date),
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
          const Spacer(),
          Icon(Icons.arrow_drop_down_rounded, color: Colors.grey.shade400),
        ]),
      ),
    ),

    const SizedBox(height: 16),

    // ── Location ─────────────────────────────────────────
    const Text('Location',
        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.grey)),
    const SizedBox(height: 8),
    Row(children: ['Salon', 'Home'].map((loc) {
      final sel = _selectedLocation == loc;
      return Padding(
        padding: const EdgeInsets.only(right: 8),
        child: ChoiceChip(
          label: Text(loc),
          selected: sel,
          onSelected: (_) => setState(() => _selectedLocation = loc),
          selectedColor: kBrown,
          labelStyle: TextStyle(color: sel ? Colors.white : null,
              fontWeight: sel ? FontWeight.w600 : FontWeight.normal),
          side: BorderSide(color: sel ? kBrown : Colors.grey.shade300),
        ),
      );
    }).toList()),

    // ── Store / Salon name (only shown for Salon) ────────
    if (_selectedLocation == 'Salon') ...[
      const SizedBox(height: 16),
      const Text('Store / Salon name',
          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.grey)),
      const SizedBox(height: 8),
      TextField(
        controller: _storeCtrl,
        decoration: InputDecoration(
          hintText: 'e.g. PetSmart Banjara Hills, Heads Up For Tails',
          prefixIcon: const Icon(Icons.store_rounded),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          filled: true,
          fillColor: Colors.grey.shade50,
        ),
        textCapitalization: TextCapitalization.words,
      ),
    ],

    const SizedBox(height: 16),

    // ── Notes ────────────────────────────────────────────
    const Text('Notes (groomer name, product used, etc.)',
        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.grey)),
    const SizedBox(height: 8),
    TextField(
      controller: _notesCtrl,
      decoration: InputDecoration(
        hintText: 'e.g. Used oatmeal shampoo · Rajesh (groomer)',
        prefixIcon: const Icon(Icons.edit_note_rounded),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        filled: true,
        fillColor: Colors.grey.shade50,
      ),
      textCapitalization: TextCapitalization.sentences,
      maxLines: 2,
    ),

    // ── Next due preview ─────────────────────────────────
    const SizedBox(height: 16),
    if (_selectedServices.isNotEmpty) ...[
      Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.green.shade50,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Colors.green.shade200),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(Icons.schedule_rounded, size: 14, color: Colors.green.shade700),
            const SizedBox(width: 6),
            Text('Next due reminders',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600,
                    color: Colors.green.shade700)),
          ]),
          const SizedBox(height: 8),
          ..._selectedServices.map((svc) {
            final freq = _freqEdits[svc] ?? kGroomingDefaultDays[svc] ?? 30;
            final nextDate = _date.add(Duration(days: freq));
            return Padding(
              padding: const EdgeInsets.only(bottom: 3),
              child: Row(children: [
                const SizedBox(width: 4),
                Expanded(child: Text('$svc: ${_fmt(nextDate)} ($freq days)',
                    style: TextStyle(fontSize: 11, color: Colors.green.shade700))),
              ]),
            );
          }),
        ]),
      ),
    ],
    const SizedBox(height: 8),
  ];

  List<Widget> _buildHistoryTab() {
    final filtered = widget.groomingLog;
    if (filtered.isEmpty) {
      return [const Center(
        child: Padding(
          padding: EdgeInsets.all(32),
          child: Column(children: [
            Icon(Icons.content_cut_rounded, size: 48, color: Color(0xFFEECECE)),
            SizedBox(height: 12),
            Text('No grooming sessions logged yet.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey, fontSize: 13)),
          ]),
        ),
      )];
    }
    return [
      ...filtered.map((g) => _GroomingHistoryTile(entry: g, fmtDate: widget.fmtDate)),
    ];
  }

  List<Widget> _buildFreqTab() => [
    const Text('Set how often each grooming type should happen. '
        'We\'ll remind you when it\'s due.',
        style: TextStyle(fontSize: 12, color: Colors.grey)),
    const SizedBox(height: 14),
    ...kGroomingTypes.map((type) {
      final currentDays = _freqEdits[type] ?? kGroomingDefaultDays[type] ?? 30;
      return Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text(type,
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600))),
            Text('Every $currentDays days',
                style: TextStyle(fontSize: 12, color: Colors.grey.shade500)),
          ]),
          Slider(
            value: currentDays.toDouble(),
            min: 1, max: 90,
            divisions: 89,
            activeColor: kBrown,
            onChanged: (v) => setState(() =>
                _freqEdits[type] = v.round()),
          ),
        ]),
      );
    }),
    Padding(
      padding: const EdgeInsets.only(top: 8),
      child: FilledButton(
        onPressed: () async {
          // Save freq overrides without logging a session
          await widget.onLogSession(
            GroomingEntry(
              id: 'freq_update_${DateTime.now().millisecondsSinceEpoch}',
              type: kGroomingTypes[0],
              services: const [],
              date: DateTime.now(),
              location: '',
              storeName: '',
              notes: '__freq_update_only__',
            ),
            _freqEdits,
          );
        },
        style: FilledButton.styleFrom(
            minimumSize: const Size(double.infinity, 48)),
        child: const Text('Save Frequency Settings'),
      ),
    ),
  ];
}

class _GroomingHistoryTile extends StatelessWidget {
  final GroomingEntry entry;
  final String Function(DateTime) fmtDate;
  const _GroomingHistoryTile({required this.entry, required this.fmtDate});

  @override
  Widget build(BuildContext context) {
    if (entry.notes == '__freq_update_only__') return const SizedBox.shrink();
    final svcLabel = entry.services.isNotEmpty
        ? entry.services.join(' · ')
        : entry.type;
    final locationLabel = entry.location == 'Salon' && entry.storeName.isNotEmpty
        ? entry.storeName
        : entry.location;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(width: 36, height: 36,
            decoration: BoxDecoration(
                color: const Color(0xFFFCE4EC), borderRadius: BorderRadius.circular(9)),
            child: const Icon(Icons.content_cut_rounded, color: Color(0xFFC62828), size: 18)),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(svcLabel,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
          const SizedBox(height: 3),
          Row(children: [
            Icon(Icons.place_rounded, size: 12, color: Colors.grey.shade400),
            const SizedBox(width: 3),
            Expanded(child: Text(locationLabel,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 11, color: Colors.grey.shade500))),
          ]),
          if (entry.notes.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(entry.notes,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 11, color: Colors.grey.shade400)),
          ],
          if (entry.includesBath) ...[
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text('Bath log updated',
                  style: TextStyle(fontSize: 10, color: Colors.blue.shade700,
                      fontWeight: FontWeight.w500)),
            ),
          ],
        ])),
        const SizedBox(width: 8),
        Text(fmtDate(entry.date),
            style: TextStyle(fontSize: 11, color: Colors.grey.shade400)),
      ]),
    );
  }
}

class _TabBtn extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;
  const _TabBtn({required this.label, required this.active, required this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
      decoration: BoxDecoration(
        color: active ? kBrown : Colors.grey.shade100,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(label,
          style: TextStyle(fontSize: 12,
              color: active ? Colors.white : Colors.grey.shade600,
              fontWeight: active ? FontWeight.w600 : FontWeight.normal)),
    ),
  );
}

// ───────────────────────────────────────────────────────────────
// BATH BOTTOM SHEET  (user-settable frequency + log date)
// ───────────────────────────────────────────────────────────────

class _BathSheet extends StatefulWidget {
  final String lastBath;
  final int freqDays;
  final String Function(DateTime) fmtDate;
  final Future<void> Function(String date, int freqDays) onSave;

  const _BathSheet({
    required this.lastBath,
    required this.freqDays,
    required this.fmtDate,
    required this.onSave,
  });

  @override
  State<_BathSheet> createState() => _BathSheetState();
}

class _BathSheetState extends State<_BathSheet> {
  late String _date;
  late int _freqDays;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _date = widget.lastBath;
    _freqDays = widget.freqDays;
  }

  Future<void> _pickDate() async {
    DateTime initial = DateTime.now();
    if (_date.isNotEmpty) {
      try { initial = DateTime.parse(_date); } catch (_) {}
    }
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
            colorScheme: Theme.of(ctx).colorScheme.copyWith(primary: kBrown)),
        child: child!,
      ),
    );
    if (picked != null) {
      setState(() => _date = picked.toIso8601String().split('T')[0]);
    }
  }

  String _freqLabel(int days) {
    if (days < 7) return 'Every $days days';
    if (days % 7 == 0) {
      final weeks = days ~/ 7;
      return 'Every $weeks week${weeks > 1 ? 's' : ''}';
    }
    return 'Every $days days';
  }

  String _recommendation() {
    // Breed-based recommendations
    return 'Most dogs do well with a bath every 2–4 weeks. '
        'Dogs with oily coats (Basset Hound, Labrador) may need it every 1–2 weeks. '
        'Dogs with dry coats (Husky, Malamute) every 4–6 weeks. '
        'Always use a dog-safe shampoo.';
  }

  @override
  Widget build(BuildContext context) {
    String nextStr = '';
    bool nextIsOverdue = false;
    bool nextIsToday = false;
    if (_date.isNotEmpty) {
      try {
        final next = DateTime.parse(_date).add(Duration(days: _freqDays));
        nextStr = widget.fmtDate(next);
        final now = DateTime.now();
        final today = DateTime(now.year, now.month, now.day);
        final nextDay = DateTime(next.year, next.month, next.day);
        nextIsOverdue = nextDay.isBefore(today);
        nextIsToday   = nextDay.isAtSameMomentAs(today);
      } catch (_) {}
    }

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        decoration: const BoxDecoration(
          color: kSurface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(margin: const EdgeInsets.only(top: 12, bottom: 4),
              width: 40, height: 4,
              decoration: BoxDecoration(color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2))),

          Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 6),
            child: Row(children: [
              Container(width: 36, height: 36,
                  decoration: BoxDecoration(
                      color: const Color(0xFFE3F2FD), shape: BoxShape.circle),
                  child: const Icon(Icons.shower_rounded,
                      color: Color(0xFF1565C0), size: 20)),
              const SizedBox(width: 12),
              const Expanded(child: Text('Bath Log',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold))),
            ]),
          ),

          const Divider(),

          SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              // Last bath date
              const Text('Date of last session',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.grey)),
              const SizedBox(height: 8),
              InkWell(
                onTap: _pickDate,
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(border: Border.all(color: Colors.grey.shade300),
                      borderRadius: BorderRadius.circular(12), color: Colors.grey.shade50),
                  child: Row(children: [
                    const Icon(Icons.calendar_today_rounded, color: kBrown, size: 18),
                    const SizedBox(width: 12),
                    Text(_date.isNotEmpty ? _date : 'Select date',
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500,
                            color: _date.isNotEmpty ? null : Colors.grey)),
                    const Spacer(),
                    Icon(Icons.arrow_drop_down_rounded, color: Colors.grey.shade400),
                  ]),
                ),
              ),

              // Next due preview — smart colour: green=future, orange=today, red=overdue
              if (nextStr.isNotEmpty) ...[
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: nextIsOverdue
                        ? Colors.red.shade50
                        : nextIsToday
                            ? Colors.orange.shade50
                            : Colors.green.shade50,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: nextIsOverdue
                          ? Colors.red.shade200
                          : nextIsToday
                              ? Colors.orange.shade200
                              : Colors.green.shade200,
                    ),
                  ),
                  child: Row(children: [
                    Icon(
                      nextIsOverdue
                          ? Icons.warning_amber_rounded
                          : nextIsToday
                              ? Icons.notification_important_rounded
                              : Icons.check_circle_outline_rounded,
                      size: 16,
                      color: nextIsOverdue
                          ? Colors.red.shade700
                          : nextIsToday
                              ? Colors.orange.shade700
                              : Colors.green.shade700,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        nextIsOverdue
                            ? 'Next bath was due on $nextStr — already overdue!'
                            : nextIsToday
                                ? 'Next bath is due today ($nextStr)'
                                : 'Next due: $nextStr',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: nextIsOverdue
                              ? Colors.red.shade700
                              : nextIsToday
                                  ? Colors.orange.shade700
                                  : Colors.green.shade700,
                        ),
                      ),
                    ),
                  ]),
                ),
              ],

              const SizedBox(height: 20),

              // Frequency slider
              Row(children: [
                Expanded(child: Text('Bath frequency',
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.grey))),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                  decoration: BoxDecoration(color: kBrown.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(20)),
                  child: Text(_freqLabel(_freqDays),
                      style: const TextStyle(fontSize: 12, color: kBrown,
                          fontWeight: FontWeight.w600)),
                ),
              ]),
              Slider(
                value: _freqDays.toDouble(),
                min: 7, max: 56,
                divisions: 49,
                activeColor: kBrown,
                label: _freqLabel(_freqDays),
                onChanged: (v) => setState(() => _freqDays = v.round()),
              ),
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Text('1 week', style: TextStyle(fontSize: 10, color: Colors.grey.shade400)),
                Text('8 weeks', style: TextStyle(fontSize: 10, color: Colors.grey.shade400)),
              ]),

              const SizedBox(height: 16),

              // Recommendation card
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFE3F2FD),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFBBDEFB)),
                ),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Row(children: [
                    Icon(Icons.lightbulb_rounded, size: 14, color: Color(0xFF1565C0)),
                    SizedBox(width: 6),
                    Text('Recommendation',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600,
                            color: Color(0xFF1565C0))),
                  ]),
                  const SizedBox(height: 6),
                  Text(_recommendation(),
                      style: TextStyle(fontSize: 11, color: Colors.blue.shade800, height: 1.5)),
                ]),
              ),

              const SizedBox(height: 20),

              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _saving || _date.isEmpty ? null : () async {
                    setState(() => _saving = true);
                    await widget.onSave(_date, _freqDays);
                  },
                  style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
                  child: _saving
                      ? const SizedBox(width: 20, height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Text('Save', style: TextStyle(fontSize: 16)),
                ),
              ),
              const SizedBox(height: 8),
            ]),
          ),
        ]),
      ),
    );
  }
}

// ───────────────────────────────────────────────────────────────
// HEALTH CARD SHEET  (Bath / Grooming / Deworming / Tick)
// ───────────────────────────────────────────────────────────────

class _HealthCardSheet extends StatefulWidget {
  final String type, lastDate, product;
  final int freqDays;
  final String Function(DateTime) fmtDate;
  final Future<void> Function(String date, String product) onSave;

  const _HealthCardSheet({required this.type, required this.lastDate,
      required this.product, required this.freqDays, required this.fmtDate,
      required this.onSave});

  @override
  State<_HealthCardSheet> createState() => _HealthCardSheetState();
}

class _HealthCardSheetState extends State<_HealthCardSheet> {
  late String _date;
  late TextEditingController _productCtrl;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _date = widget.lastDate.isNotEmpty ? widget.lastDate : '';
    _productCtrl = TextEditingController(text: widget.product);
  }

  @override
  void dispose() { _productCtrl.dispose(); super.dispose(); }

  bool get _hasProduct => ['grooming','deworming','tick'].contains(widget.type);

  String _typeName() {
    switch(widget.type) {
      case 'bath':      return 'Bath';
      case 'grooming':  return 'Grooming';
      case 'deworming': return 'Deworming';
      case 'tick':      return 'Tick Prevention';
      default:          return widget.type;
    }
  }

  IconData _typeIcon() {
    switch(widget.type) {
      case 'bath':      return Icons.shower_rounded;
      case 'grooming':  return Icons.content_cut_rounded;
      case 'deworming': return Icons.medication_rounded;
      case 'tick':      return Icons.shield_rounded;
      default:          return Icons.health_and_safety_rounded;
    }
  }

  Future<void> _pickDate() async {
    DateTime initial = DateTime.now();
    if (_date.isNotEmpty) {
      try { initial = DateTime.parse(_date); } catch (_) {}
    }
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: Theme.of(ctx).colorScheme.copyWith(primary: kBrown),
        ),
        child: child!,
      ),
    );
    if (picked != null) {
      setState(() => _date = picked.toIso8601String().split('T')[0]);
    }
  }

  @override
  Widget build(BuildContext context) {
    String nextStr = '';
    if (_date.isNotEmpty) {
      try {
        final next = DateTime.parse(_date).add(Duration(days: widget.freqDays));
        nextStr = 'Next due: ${widget.fmtDate(next)}';
      } catch (_) {}
    }

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        decoration: const BoxDecoration(
          color: kSurface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(margin: const EdgeInsets.only(top: 12, bottom: 4),
              width: 40, height: 4,
              decoration: BoxDecoration(color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2))),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 6),
            child: Row(children: [
              Icon(_typeIcon(), color: kBrown),
              const SizedBox(width: 10),
              Text('${_typeName()} Log',
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ]),
          ),
          const Divider(),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              // Date
              const Text('Date of last session',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600,
                      color: Colors.grey)),
              const SizedBox(height: 8),
              InkWell(
                onTap: _pickDate,
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey.shade300),
                    borderRadius: BorderRadius.circular(12),
                    color: Colors.grey.shade50,
                  ),
                  child: Row(children: [
                    const Icon(Icons.calendar_today_rounded, color: kBrown, size: 18),
                    const SizedBox(width: 12),
                    Text(_date.isNotEmpty ? _date : 'Select date',
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500,
                            color: _date.isNotEmpty ? null : Colors.grey)),
                    const Spacer(),
                    Icon(Icons.arrow_drop_down_rounded, color: Colors.grey.shade400),
                  ]),
                ),
              ),

              if (nextStr.isNotEmpty) ...[
                const SizedBox(height: 8),
                Row(children: [
                  Icon(Icons.schedule_rounded, size: 14, color: Colors.green.shade600),
                  const SizedBox(width: 6),
                  Text(nextStr, style: TextStyle(fontSize: 12, color: Colors.green.shade700,
                      fontWeight: FontWeight.w500)),
                ]),
              ],

              if (_hasProduct) ...[
                const SizedBox(height: 16),
                const Text('Product / notes',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600,
                        color: Colors.grey)),
                const SizedBox(height: 8),
                TextField(
                  controller: _productCtrl,
                  decoration: InputDecoration(
                    hintText: widget.type == 'grooming' ? 'e.g. PetSmart salon'
                        : widget.type == 'deworming' ? 'e.g. Milbemax'
                        : 'e.g. NexGard',
                    prefixIcon: const Icon(Icons.edit_note_rounded),
                  ),
                  textCapitalization: TextCapitalization.words,
                ),
              ],

              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _saving || _date.isEmpty ? null : () async {
                    setState(() => _saving = true);
                    await widget.onSave(_date, _productCtrl.text.trim());
                  },
                  style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
                  child: _saving
                      ? const SizedBox(width: 20, height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Text('Save', style: TextStyle(fontSize: 16)),
                ),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}

// ───────────────────────────────────────────────────────────────
// MEAL ADD/EDIT SHEET
// ───────────────────────────────────────────────────────────────

class _MealSheet extends StatefulWidget {
  final MealEntry? existing;
  const _MealSheet({this.existing});
  @override
  State<_MealSheet> createState() => _MealSheetState();
}

class _MealSheetState extends State<_MealSheet> {
  late TextEditingController _nameCtrl;
  late String _time;
  late int _notify;
  final _notifyOpts = [0, 5, 10, 15, 30];

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _nameCtrl = TextEditingController(text: e?.name ?? '');
    final now = TimeOfDay.now();
    _time = e?.time ?? '${now.hour.toString().padLeft(2,'0')}:${now.minute.toString().padLeft(2,'0')}';
    _notify = e?.notifyMinutes ?? 10;
  }

  @override
  void dispose() { _nameCtrl.dispose(); super.dispose(); }

  Future<void> _pickTime() async {
    final p = _time.split(':');
    final picked = await showTimePicker(context: context,
        initialTime: TimeOfDay(hour: int.parse(p[0]), minute: int.parse(p[1])));
    if (picked != null) setState(() =>
        _time = '${picked.hour.toString().padLeft(2,'0')}:${picked.minute.toString().padLeft(2,'0')}');
  }

  @override
  Widget build(BuildContext context) => _SheetShell(
    title: widget.existing != null ? 'Edit Meal' : 'Add Meal',
    icon: Icons.restaurant_rounded, iconColor: const Color(0xFFE65100),
    onSave: () {
      if (_nameCtrl.text.trim().isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Please enter a meal name.')));
        return;
      }
      Navigator.pop(context, MealEntry(
        id: widget.existing?.id ?? DateTime.now().millisecondsSinceEpoch.toString(),
        name: _nameCtrl.text.trim(), time: _time, notifyMinutes: _notify,
        done: widget.existing?.done ?? false,
      ));
    },
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      TextField(controller: _nameCtrl, autofocus: true,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(labelText: 'Meal name',
              hintText: 'e.g. Morning kibble, Evening wet food')),
      const SizedBox(height: 14),
      const Text('Time', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600,
          color: Colors.grey)),
      const SizedBox(height: 8),
      _TimePicker(time: _time, onTap: _pickTime),
      const SizedBox(height: 14),
      const Text('Reminder', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600,
          color: Colors.grey)),
      const SizedBox(height: 8),
      _NotifyChips(options: _notifyOpts, selected: _notify,
          onChanged: (v) => setState(() => _notify = v)),
    ]),
  );
}

// ───────────────────────────────────────────────────────────────
// WALK ADD/EDIT SHEET
// ───────────────────────────────────────────────────────────────

class _WalkSheet extends StatefulWidget {
  final WalkEntry? existing;
  const _WalkSheet({this.existing});
  @override
  State<_WalkSheet> createState() => _WalkSheetState();
}

class _WalkSheetState extends State<_WalkSheet> {
  late TextEditingController _nameCtrl;
  late String _type, _time;
  late int _notify;
  final _notifyOpts = [0, 5, 10, 15, 30];

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _nameCtrl = TextEditingController(text: e?.name ?? '');
    _type = e?.type ?? kWalkTypes[0];
    final now = TimeOfDay.now();
    _time = e?.time ?? '${now.hour.toString().padLeft(2,'0')}:${now.minute.toString().padLeft(2,'0')}';
    _notify = e?.notifyMinutes ?? 10;
  }

  @override
  void dispose() { _nameCtrl.dispose(); super.dispose(); }

  Future<void> _pickTime() async {
    final p = _time.split(':');
    final picked = await showTimePicker(context: context,
        initialTime: TimeOfDay(hour: int.parse(p[0]), minute: int.parse(p[1])));
    if (picked != null) setState(() =>
        _time = '${picked.hour.toString().padLeft(2,'0')}:${picked.minute.toString().padLeft(2,'0')}');
  }

  @override
  Widget build(BuildContext context) => _SheetShell(
    title: widget.existing != null ? 'Edit Walk' : 'Add Walk',
    icon: Icons.directions_walk_rounded, iconColor: const Color(0xFF00695C),
    onSave: () {
      if (_nameCtrl.text.trim().isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Please enter a walk name.')));
        return;
      }
      Navigator.pop(context, WalkEntry(
        id: widget.existing?.id ?? DateTime.now().millisecondsSinceEpoch.toString(),
        name: _nameCtrl.text.trim(), type: _type, time: _time,
        notifyMinutes: _notify, done: widget.existing?.done ?? false,
      ));
    },
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      TextField(controller: _nameCtrl, autofocus: true,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(labelText: 'Walk name',
              hintText: 'e.g. Park run, Quick potty')),
      const SizedBox(height: 14),
      const Text('Walk type', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600,
          color: Colors.grey)),
      const SizedBox(height: 8),
      Wrap(spacing: 8, runSpacing: 8, children: kWalkTypes.map((t) {
        final sel = _type == t;
        return ChoiceChip(
          label: Text(t),
          selected: sel,
          onSelected: (_) => setState(() => _type = t),
          selectedColor: kBrown,
          labelStyle: TextStyle(color: sel ? Colors.white : null,
              fontWeight: sel ? FontWeight.w600 : FontWeight.normal),
          side: BorderSide(color: sel ? kBrown : Colors.grey.shade300),
        );
      }).toList()),
      const SizedBox(height: 14),
      const Text('Time', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600,
          color: Colors.grey)),
      const SizedBox(height: 8),
      _TimePicker(time: _time, onTap: _pickTime),
      const SizedBox(height: 14),
      const Text('Reminder', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600,
          color: Colors.grey)),
      const SizedBox(height: 8),
      _NotifyChips(options: _notifyOpts, selected: _notify,
          onChanged: (v) => setState(() => _notify = v)),
    ]),
  );
}

// ───────────────────────────────────────────────────────────────
// SHARED SHEET SHELL
// ───────────────────────────────────────────────────────────────

class _SheetShell extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color iconColor;
  final VoidCallback onSave;
  final Widget child;

  const _SheetShell({required this.title, required this.icon,
      required this.iconColor, required this.onSave, required this.child});

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
    child: Container(
      decoration: const BoxDecoration(
        color: kSurface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(margin: const EdgeInsets.only(top: 12, bottom: 4),
            width: 40, height: 4,
            decoration: BoxDecoration(color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2))),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 12),
          child: Row(children: [
            Container(width: 36, height: 36,
                decoration: BoxDecoration(color: iconColor.withOpacity(0.12),
                    shape: BoxShape.circle),
                child: Icon(icon, color: iconColor, size: 20)),
            const SizedBox(width: 12),
            Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          ]),
        ),
        const Divider(height: 1),
        SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
          child: child,
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: SizedBox(width: double.infinity,
            child: FilledButton(
              onPressed: onSave,
              style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
              child: const Text('Save', style: TextStyle(fontSize: 16)),
            ),
          ),
        ),
      ]),
    ),
  );
}

// ───────────────────────────────────────────────────────────────
// SMALL SHARED WIDGETS
// ───────────────────────────────────────────────────────────────

class _TimePicker extends StatelessWidget {
  final String time;
  final VoidCallback onTap;
  const _TimePicker({required this.time, required this.onTap});

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap, borderRadius: BorderRadius.circular(12),
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(border: Border.all(color: Colors.grey.shade300),
          borderRadius: BorderRadius.circular(12), color: Colors.grey.shade50),
      child: Row(children: [
        const Icon(Icons.access_time_rounded, color: kBrown, size: 18),
        const SizedBox(width: 12),
        Text(time, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
        const Spacer(),
        Icon(Icons.arrow_drop_down_rounded, color: Colors.grey.shade400),
      ]),
    ),
  );
}

class _NotifyChips extends StatelessWidget {
  final List<int> options;
  final int selected;
  final ValueChanged<int> onChanged;
  const _NotifyChips({required this.options, required this.selected,
      required this.onChanged});

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8, runSpacing: 6,
    children: options.map((v) {
      final sel = selected == v;
      return ChoiceChip(
        avatar: Icon(v == 0 ? Icons.notifications_off_rounded
            : Icons.notifications_active_rounded,
            size: 14, color: sel ? Colors.white : Colors.grey.shade500),
        label: Text(v == 0 ? 'Off' : '${v}m before'),
        selected: sel, onSelected: (_) => onChanged(v),
        selectedColor: kBrown,
        labelStyle: TextStyle(color: sel ? Colors.white : null,
            fontWeight: sel ? FontWeight.w600 : FontWeight.normal),
        side: BorderSide(color: sel ? kBrown : Colors.grey.shade300),
      );
    }).toList(),
  );
}

// ───────────────────────────────────────────────────────────────
// EDIT DOG SCREEN
// ───────────────────────────────────────────────────────────────

class EditDogScreen extends StatefulWidget {
  final String name, gender, breed, vetName, microchip;
  final DateTime? dob;
  final double weight;

  const EditDogScreen({super.key, required this.name, required this.gender,
      required this.breed, required this.dob, required this.vetName,
      required this.microchip, required this.weight});

  @override
  State<EditDogScreen> createState() => _EditDogScreenState();
}

class _EditDogScreenState extends State<EditDogScreen> {
  late TextEditingController _name, _breed, _vet, _chip, _weight;
  String _gender = 'Male';
  DateTime? _dob;

  @override
  void initState() {
    super.initState();
    _name   = TextEditingController(text: widget.name);
    _breed  = TextEditingController(text: widget.breed);
    _vet    = TextEditingController(text: widget.vetName);
    _chip   = TextEditingController(text: widget.microchip);
    _weight = TextEditingController(
        text: widget.weight > 0 ? widget.weight.toStringAsFixed(1) : '');
    _gender = widget.gender;
    _dob    = widget.dob;
  }

  @override
  void dispose() {
    for (final c in [_name,_breed,_vet,_chip,_weight]) c.dispose();
    super.dispose();
  }

  String _fmt(DateTime d) =>
      '${d.year.toString().padLeft(4,'0')}-${d.month.toString().padLeft(2,'0')}-${d.day.toString().padLeft(2,'0')}';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Edit Profile')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        TextField(controller: _name,
            decoration: const InputDecoration(labelText: 'Name', prefixIcon: Icon(Icons.pets)),
            textCapitalization: TextCapitalization.words),
        const SizedBox(height: 12),
        TextField(controller: _breed,
            decoration: const InputDecoration(labelText: 'Breed', prefixIcon: Icon(Icons.category_rounded)),
            textCapitalization: TextCapitalization.words),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          value: _gender,
          decoration: const InputDecoration(labelText: 'Gender', prefixIcon: Icon(Icons.male_rounded)),
          onChanged: (v) => setState(() => _gender = v!),
          items: ['Male','Female'].map((e) =>
              DropdownMenuItem(value: e, child: Text(e))).toList(),
        ),
        const SizedBox(height: 12),
        InkWell(
          onTap: () async {
            final p = await showDatePicker(context: context,
                initialDate: _dob ?? DateTime.now(),
                firstDate: DateTime(2015), lastDate: DateTime.now(),
                builder: (ctx,child) => Theme(data: Theme.of(ctx).copyWith(
                    colorScheme: Theme.of(ctx).colorScheme.copyWith(primary: kBrown)),
                    child: child!));
            if (p != null) setState(() => _dob = p);
          },
          child: InputDecorator(
            decoration: const InputDecoration(labelText: 'Date of Birth',
                prefixIcon: Icon(Icons.calendar_today_rounded)),
            child: Text(_dob != null ? _fmt(_dob!) : 'Not set',
                style: TextStyle(color: _dob != null ? null : Colors.grey)),
          ),
        ),
        const SizedBox(height: 12),
        TextField(controller: _weight,
            decoration: const InputDecoration(labelText: 'Weight (kg)',
                prefixIcon: Icon(Icons.monitor_weight_rounded), suffixText: 'kg'),
            keyboardType: const TextInputType.numberWithOptions(decimal: true)),
        const SizedBox(height: 12),
        TextField(controller: _vet,
            decoration: const InputDecoration(labelText: 'Vet / Clinic',
                prefixIcon: Icon(Icons.local_hospital_rounded)),
            textCapitalization: TextCapitalization.words),
        const SizedBox(height: 12),
        TextField(controller: _chip,
            decoration: const InputDecoration(labelText: 'Microchip number',
                prefixIcon: Icon(Icons.qr_code_rounded))),
        const SizedBox(height: 24),
        FilledButton(
          onPressed: () {
            if (_name.text.trim().isEmpty) {
              ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Name cannot be empty.')));
              return;
            }
            Navigator.pop(context, {
              'name': _name.text.trim(), 'breed': _breed.text.trim(),
              'gender': _gender, 'dob': _dob,
              'vetName': _vet.text.trim(), 'microchip': _chip.text.trim(),
              'weight': double.tryParse(_weight.text.trim()) ?? 0.0,
            });
          },
          style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
          child: const Text('Save Changes', style: TextStyle(fontSize: 16)),
        ),
      ]),
    );
  }
}

// ───────────────────────────────────────────────────────────────
// ONBOARDING SCREEN — First launch setup
// ───────────────────────────────────────────────────────────────

class _OnboardingScreen extends StatefulWidget {
  final Function(String name, String breed, String gender, DateTime? dob) onComplete;
  const _OnboardingScreen({required this.onComplete});

  @override
  State<_OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<_OnboardingScreen> {
  final _nameCtrl = TextEditingController();
  final _breedCtrl = TextEditingController();
  String _gender = 'Male';
  DateTime? _dob;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _breedCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDOB() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now().subtract(const Duration(days: 365)),
      firstDate: DateTime(2015),
      lastDate: DateTime.now(),
    );
    if (picked != null) setState(() => _dob = picked);
  }

  String _fmtDate(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  void _continue() {
    if (_nameCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter your dog\'s name')),
      );
      return;
    }
    widget.onComplete(
      _nameCtrl.text.trim(),
      _breedCtrl.text.trim().isEmpty ? 'Unknown' : _breedCtrl.text.trim(),
      _gender,
      _dob,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 40),
              
              // Logo
              Container(
                width: 100,
                height: 100,
                decoration: BoxDecoration(
                  color: Colors.brown.shade100,
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.pets, size: 50, color: Colors.brown.shade700),
              ),
              
              const SizedBox(height: 24),
              
              const Text(
                'Welcome to\nPawPulse',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  height: 1.2,
                ),
              ),
              
              const SizedBox(height: 12),
              
              Text(
                'Let\'s get started by adding your dog',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.grey.shade600,
                ),
              ),
              
              const SizedBox(height: 48),
              
              // Name field
              TextField(
                controller: _nameCtrl,
                autofocus: true,
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(
                  labelText: 'Dog\'s name *',
                  hintText: 'e.g. Archie',
                  prefixIcon: const Icon(Icons.pets),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  filled: true,
                  fillColor: Colors.grey.shade50,
                ),
              ),
              
              const SizedBox(height: 16),
              
              // Breed field
              TextField(
                controller: _breedCtrl,
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(
                  labelText: 'Breed (optional)',
                  hintText: 'e.g. Golden Retriever',
                  prefixIcon: const Icon(Icons.category_outlined),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  filled: true,
                  fillColor: Colors.grey.shade50,
                ),
              ),
              
              const SizedBox(height: 16),
              
              // Gender selector
              Text('Gender', style: TextStyle(fontSize: 14, color: Colors.grey.shade600)),
              const SizedBox(height: 8),
              Row(
                children: ['Male', 'Female'].map((g) {
                  final selected = _gender == g;
                  return Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(right: g == 'Male' ? 8 : 0),
                      child: OutlinedButton(
                        onPressed: () => setState(() => _gender = g),
                        style: OutlinedButton.styleFrom(
                          backgroundColor: selected ? Colors.brown.shade50 : null,
                          side: BorderSide(
                            color: selected ? Colors.brown.shade400 : Colors.grey.shade300,
                            width: selected ? 2 : 1,
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        child: Text(
                          g,
                          style: TextStyle(
                            color: selected ? Colors.brown.shade700 : Colors.grey.shade600,
                            fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              
              const SizedBox(height: 16),
              
              // DOB picker
              Text('Date of birth (optional)', style: TextStyle(fontSize: 14, color: Colors.grey.shade600)),
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed: _pickDOB,
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
                  side: BorderSide(color: Colors.grey.shade300),
                  backgroundColor: Colors.grey.shade50,
                ),
                child: Row(
                  children: [
                    const Icon(Icons.calendar_today, size: 18),
                    const SizedBox(width: 12),
                    Text(
                      _dob == null ? 'Select date of birth' : _fmtDate(_dob!),
                      style: TextStyle(
                        fontSize: 15,
                        color: _dob == null ? Colors.grey.shade500 : Colors.black,
                      ),
                    ),
                  ],
                ),
              ),
              
              const SizedBox(height: 40),
              
              // Continue button
              FilledButton(
                onPressed: _continue,
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.brown.shade600,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: const Text(
                  'Continue',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

