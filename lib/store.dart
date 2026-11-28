import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'notification_service.dart';

String dayKey(DateTime d) => '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
DateTime parseDay(String s) => DateTime.parse('${s}T12:00:00');
String uid() => DateTime.now().microsecondsSinceEpoch.toString();

class AcademyStore extends ChangeNotifier {
  Map<String, dynamic> data = {};
  File? _file;
  bool ready = false;

  List<Map<String, dynamic>> rows(String key) =>
      (data[key] as List<dynamic>? ?? []).map((e) => Map<String, dynamic>.from(e as Map)).toList();

  Future<void> load() async {
    final dir = await getApplicationDocumentsDirectory();
    _file = File('${dir.path}/brilliant_archery.json');
    if (await _file!.exists()) {
      try { data = Map<String, dynamic>.from(jsonDecode(await _file!.readAsString()) as Map); }
      catch (_) { data = {}; }
    }
    if (data.isEmpty) {
      data = {
        'branches': <dynamic>[
          <String, dynamic>{'id':'maadi','name':'Maadi Branch','days':<dynamic>[3,6],'times':<dynamic>['17:00','16:00']}
        ],
        'players': <dynamic>[],
        'sessions': <dynamic>[],
        'attendance': <dynamic>[],
        'subscriptions': <dynamic>[],
        'payments': <dynamic>[],
        'competitions': <dynamic>[],
        'entries': <dynamic>[],
        'makeups': <dynamic>[],
        'scores': <dynamic>[],
        'paymentNotifiedCycles': <dynamic>[],
      };
      await save();
    }
    // Normalize every collection to List<dynamic>. Dart keeps the runtime
    // generic type of list literals, so a default List<Map<String, Object>>
    // can reject a later Map<String, dynamic> when adding a new record.
    // Re-wrapping the collections prevents that runtime subtype error.
    const collectionKeys = <String>[
      'branches', 'players', 'sessions', 'attendance', 'subscriptions',
      'payments', 'competitions', 'entries', 'makeups', 'scores',
      'paymentNotifiedCycles',
    ];
    for (final key in collectionKeys) {
      final value = data[key];
      data[key] = value is List ? List<dynamic>.from(value) : <dynamic>[];
    }
    ready = true;
    await syncPaymentNotifications();
    notifyListeners();
  }


  Future<void> _persistWithoutNotify() async {
    final encoded = jsonEncode(data);
    final temp = File('${_file!.path}.tmp');
    await temp.writeAsString(encoded, flush:true);
    if (await _file!.exists()) await _file!.delete();
    await temp.rename(_file!.path);
  }

  Future<void> syncPaymentNotifications() async {
    final notified = Set<String>.from((data['paymentNotifiedCycles'] as List<dynamic>? ?? []).map((e)=>e.toString()));
    bool changed = false;
    for (final player in rows('players').where((p)=>p['active']==true)) {
      final playerId = player['id'] as String;
      final cycle = activeCycle(playerId);
      if (cycle == null) continue;
      final cycleId = cycle['id'] as String;
      if (due(playerId) && !notified.contains(cycleId)) {
        await NotificationService.showPaymentDue(player['name'].toString(), cycleId);
        notified.add(cycleId);
        changed = true;
      }
    }
    if (changed) {
      data['paymentNotifiedCycles'] = notified.toList();
      await _persistWithoutNotify();
    }
  }

  Future<void> save() async {
    final encoded = jsonEncode(data);
    final temp = File('${_file!.path}.tmp');
    await temp.writeAsString(encoded, flush:true);
    if (await _file!.exists()) await _file!.delete();
    await temp.rename(_file!.path);
    notifyListeners();
  }

  Future<void> add(String collection, Map<String,dynamic> row) async {
    (data[collection] as List).add(row);
    await save();
  }
  Future<void> update(String collection, String id, Map<String,dynamic> fields) async {
    final list = data[collection] as List;
    final index = list.indexWhere((e)=>e['id']==id);
    if (index<0) return;
    list[index] = {...Map<String,dynamic>.from(list[index] as Map), ...fields};
    await save();
  }
  Map<String,dynamic>? find(String collection, String id) {
    for (final item in rows(collection)) { if(item['id']==id) return item; }
    return null;
  }
  String branchName(String id) => find('branches',id)?['name']?.toString() ?? 'Unknown';
  String playerName(String id) => find('players',id)?['name']?.toString() ?? 'Unknown';

  List<Map<String,dynamic>> _scheduledSessionsBetween(
    String branchId,
    DateTime start,
    DateTime end,
  ) {
    final branch = find('branches', branchId);
    if (branch == null) return [];

    final days = List<int>.from((branch['days'] as List?) ?? const []);
    final times = List<String>.from((branch['times'] as List?) ?? const []);
    if (days.isEmpty || times.isEmpty) return [];

    final scheduleCount = days.length < times.length ? days.length : times.length;
    final sessions = rows('sessions')
        .where((e) => e['branchId'] == branchId)
        .toList();

    for (var d = DateTime(start.year, start.month, start.day);
        !d.isAfter(end);
        d = d.add(const Duration(days: 1))) {
      for (var i = 0; i < scheduleCount; i++) {
        if (days[i] != d.weekday) continue;
        final time = times[i];
        final key = '${branchId}_${dayKey(d)}_$time';
        if (!sessions.any((e) => e['id'] == key)) {
          sessions.add({
            'id': key,
            'branchId': branchId,
            'date': dayKey(d),
            'time': time,
            'type': 'regular',
            'status': 'scheduled',
          });
        }
      }
    }

    sessions.sort((a, b) =>
        ('${a['date']} ${a['time']}').compareTo('${b['date']} ${b['time']}'));
    return sessions;
  }

  List<Map<String,dynamic>> branchSessions(
    String branchId, {
    int daysAhead = 35,
    int daysBack = 28,
  }) {
    final today = DateTime.now();
    final start = DateTime(today.year, today.month, today.day)
        .subtract(Duration(days: daysBack));
    final end = DateTime(today.year, today.month, today.day)
        .add(Duration(days: daysAhead));
    return _scheduledSessionsBetween(branchId, start, end)
        .where((e) {
          final d = parseDay(e['date'] as String);
          return !d.isBefore(start) && !d.isAfter(end);
        })
        .toList();
  }

  List<Map<String,dynamic>> branchSessionsForMonth(
    String branchId,
    DateTime month,
  ) {
    final start = DateTime(month.year, month.month, 1);
    final end = DateTime(month.year, month.month + 1, 0);
    return _scheduledSessionsBetween(branchId, start, end)
        .where((e) {
          final d = parseDay(e['date'] as String);
          return d.year == month.year && d.month == month.month;
        })
        .toList();
  }

  Map<String,dynamic>? activeCycle(String playerId) {
    final cycles=rows('subscriptions').where((e)=>e['playerId']==playerId).toList();
    if(cycles.isEmpty) return null;
    cycles.sort((a,b)=>(a['number'] as int).compareTo(b['number'] as int));
    return cycles.last;
  }

  int credits(String cycleId) => rows('attendance').where((e)=>e['cycleId']==cycleId && e['status']=='present').length;
  int excusesUsed(String cycleId) => rows('attendance').where((e)=>e['cycleId']==cycleId && e['status']=='excused').length;
  int makeupPending(String playerId) => rows('makeups').where((e)=>e['playerId']==playerId && e['status']=='pending').length;
  int pendingForCycle(String cycleId) => rows('makeups').where((m)=>m['cycleId']==cycleId && m['status']=='pending').length;
  bool due(String playerId) {
    final c=activeCycle(playerId);
    return c!=null && credits(c['id'] as String)>=8 && pendingForCycle(c['id'] as String)==0;
  }
  int dueCount()=>rows('players').where((p)=>p['active']==true && due(p['id'] as String)).length;

  Future<void> createCycle(String playerId, double fee, {bool paid=false}) async {
    final old=activeCycle(playerId);
    if(old!=null && (credits(old['id'] as String)<8 || pendingForCycle(old['id'] as String)>0)) throw StateError('Current cycle or its makeups are not finished');
    final id=uid();
    await add('subscriptions', {'id':id,'playerId':playerId,'number':old==null?1:(old['number'] as int)+1,'fee':fee,'created':dayKey(DateTime.now()),'paid':paid});
    if(paid) await add('payments', {'id':uid(),'cycleId':id,'playerId':playerId,'amount':fee,'method':'Cash','date':dayKey(DateTime.now())});
  }

  Future<void> recordPayment(String playerId, String method) async {
    final cycle=activeCycle(playerId);
    if(cycle==null) throw StateError('No subscription');
    if(cycle['paid']==true) throw StateError('This cycle is already paid');
    await add('payments',{'id':uid(),'cycleId':cycle['id'],'playerId':playerId,'amount':cycle['fee'],'method':method,'date':dayKey(DateTime.now())});
    await update('subscriptions',cycle['id'] as String,{'paid':true});
  }

  Future<void> registerAttendance(String playerId, Map<String,dynamic> session, String status) async {
    final player=find('players',playerId);
    if(player==null || player['active']!=true) throw StateError('Inactive player');
    if(session['branchId']!=player['branchId']) throw StateError('Wrong branch');
    if((session['date'] as String).compareTo(player['joined'] as String)<0) throw StateError('Before join date');
    final cycle=activeCycle(playerId);
    if(cycle==null) throw StateError('No subscription');
    final cycleId=cycle['id'] as String;
    if(credits(cycleId)>=8) throw StateError('Eight sessions completed. Renew first.');
    final existing=rows('attendance').where((e)=>e['playerId']==playerId&&e['sessionId']==session['id']).toList();
    if(existing.isNotEmpty) throw StateError('Attendance already recorded; use corrections in a future version');
    if(status=='excused'&&excusesUsed(cycleId)>=1) throw StateError('Personal excuse already used');
    if(status=='present' && credits(cycleId)+pendingForCycle(cycleId)>=8) throw StateError('Complete pending makeup sessions before the final credit');
    if(status=='excused'||status=='competition_makeup') {
      await add('makeups',{'id':uid(),'playerId':playerId,'cycleId':cycleId,'sourceSessionId':session['id'],'reason':status=='excused'?'personal':'competition','status':'pending','created':dayKey(DateTime.now())});
    }
    await add('attendance',{'id':uid(),'playerId':playerId,'cycleId':cycleId,'sessionId':session['id'],'date':session['date'],'status':status});
    await syncPaymentNotifications();
  }

  Future<void> completeMakeup(String makeupId) async {
    final m=find('makeups',makeupId);
    if(m==null||m['status']!='pending') return;
    if(credits(m['cycleId'] as String)>=8) throw StateError('Cycle already completed');
    final synthetic='makeup_$makeupId';
    if(rows('attendance').any((e)=>e['sessionId']==synthetic)) throw StateError('Already credited');
    await add('attendance',{'id':uid(),'playerId':m['playerId'],'cycleId':m['cycleId'],'sessionId':synthetic,'date':dayKey(DateTime.now()),'status':'present','source':'makeup'});
    await update('makeups',makeupId,{'status':'completed','completed':dayKey(DateTime.now())});
    await syncPaymentNotifications();
  }

  Future<void> finishCompetition(String id) async {
    final event=find('competitions',id);
    if(event==null) return;
    if(event['status']=='finished') throw StateError('Competition already finished');
    final entries=rows('entries').where((e)=>e['competitionId']==id).toList();
    // Competition credit is tied to one affected regular training session.
    final slotId=event['sessionId'] as String;
    final affected=rows('players').where((p)=>p['branchId']==event['branchId']&&p['active']==true&&(p['joined'] as String).compareTo(event['date'] as String)<=0).toList();
    for(final player in affected) {
      final cycle=activeCycle(player['id'] as String);
      if(cycle==null||credits(cycle['id'] as String)>=8) continue;
      if(rows('attendance').any((a)=>a['playerId']==player['id'] && a['sessionId']==slotId)) continue;
      final entry=entries.where((e)=>e['playerId']==player['id']).toList();
      final attended=entry.isNotEmpty && entry.first['attended']==true;
      if(attended) {
        if(credits(cycle['id'] as String)+pendingForCycle(cycle['id'] as String)>=8) continue;
        await add('attendance',{'id':uid(),'playerId':player['id'],'cycleId':cycle['id'],'sessionId':slotId,'date':event['date'],'status':'present','source':'competition'});
      } else {
        await add('attendance',{'id':uid(),'playerId':player['id'],'cycleId':cycle['id'],'sessionId':slotId,'date':event['date'],'status':'competition_makeup'});
        await add('makeups',{'id':uid(),'playerId':player['id'],'cycleId':cycle['id'],'sourceSessionId':slotId,'reason':'competition','status':'pending','created':dayKey(DateTime.now())});
      }
    }
    await update('competitions',id,{'status':'finished'});
    await save();
    await syncPaymentNotifications();
  }
}
