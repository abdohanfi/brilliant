import 'package:flutter/material.dart';
import 'store.dart';
import 'auth_service.dart';
import 'notification_service.dart';

Future<void> main() async { WidgetsFlutterBinding.ensureInitialized(); await NotificationService.init(); runApp(const BrilliantApp()); }
const gold=Color(0xFF2F80ED);
const ink=Color(0xFF10141C);

class BrilliantApp extends StatefulWidget { const BrilliantApp({super.key}); @override State<BrilliantApp> createState()=>_BrilliantAppState(); }
class _BrilliantAppState extends State<BrilliantApp> {
  final store=AcademyStore();
  @override void initState(){super.initState(); store.load();}
  @override Widget build(BuildContext context)=>AnimatedBuilder(animation:store,builder:(context,_)=>MaterialApp(
    title:'Brilliant Archery',debugShowCheckedModeBanner:false,
    theme:ThemeData(useMaterial3:true,brightness:Brightness.dark,scaffoldBackgroundColor:ink,
      colorScheme:ColorScheme.fromSeed(seedColor:gold,brightness:Brightness.dark),
      appBarTheme:const AppBarTheme(backgroundColor:ink),
      cardTheme:CardThemeData(color:const Color(0xFF1A2230),shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(18))),
      inputDecorationTheme:InputDecorationTheme(border:OutlineInputBorder(borderRadius:BorderRadius.circular(12)),contentPadding:const EdgeInsets.symmetric(horizontal:12,vertical:12))),
    home:store.ready?AuthGate(store:store):const Scaffold(body:Center(child:CircularProgressIndicator())),
  ));
}
void flash(BuildContext context,String message){ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(message)));}
Future<void> action(BuildContext c,Future<void> Function() f) async {try{await f();if(c.mounted)flash(c,'Saved successfully');}catch(e){if(c.mounted)flash(c,e.toString().replaceAll('Bad state: ',''));}}
String fmtDate(String d){final x=parseDay(d);return '${x.day}/${x.month}/${x.year}';}
String weekday(int n)=>const ['','Monday','Tuesday','Wednesday','Thursday','Friday','Saturday','Sunday'][n];
String displayTime(String t){final a=t.split(':');final h=int.parse(a[0]);return '${h%12==0?12:h%12}:${a[1]} ${h>=12?'PM':'AM'}';}


class AuthGate extends StatefulWidget {
  final AcademyStore store;
  const AuthGate({super.key, required this.store});
  @override State<AuthGate> createState()=>_AuthGateState();
}
class _AuthGateState extends State<AuthGate> {
  bool? configured;
  bool authenticated=false;

  @override
  void initState(){
    super.initState();
    _check();
  }

  Future<void> _check() async {
    final value = await AuthService.isConfigured();
    if (mounted) setState(() => configured = value);
  }

  @override
  Widget build(BuildContext c){
    if(authenticated) return Shell(store:widget.store);
    if(configured==null) return const Scaffold(body:Center(child:CircularProgressIndicator()));
    return configured!
        ? LoginPage(onSuccess:()=>setState(()=>authenticated=true))
        : SetupPage(onSuccess:()=>setState((){configured=true;authenticated=true;}));
  }
}

class LoginPage extends StatefulWidget {
  final VoidCallback onSuccess;
  const LoginPage({super.key, required this.onSuccess});
  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final user = TextEditingController();
  final pass = TextEditingController();
  bool busy = false;
  bool hidden = true;

  @override
  void dispose() {
    user.dispose();
    pass.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext c) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 430),
              child: Column(
                children: [
                  const Icon(Icons.track_changes, size: 72, color: gold),
                  const SizedBox(height: 14),
                  const Text('Brilliant Archery', style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 6),
                  const Text('Captain login', style: TextStyle(color: Colors.white70)),
                  const SizedBox(height: 28),
                  TextField(
                    controller: user,
                    decoration: const InputDecoration(labelText: 'Username', prefixIcon: Icon(Icons.person_outline)),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: pass,
                    obscureText: hidden,
                    decoration: InputDecoration(
                      labelText: 'Password',
                      prefixIcon: const Icon(Icons.lock_outline),
                      suffixIcon: IconButton(
                        icon: Icon(hidden ? Icons.visibility : Icons.visibility_off),
                        onPressed: () => setState(() => hidden = !hidden),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: busy
                          ? null
                          : () async {
                              setState(() => busy = true);
                              try {
                                await AuthService.login(user.text.trim(), pass.text);
                                if (mounted) widget.onSuccess();
                              } catch (e) {
                                if (mounted) flash(c, e.toString().replaceFirst('Exception: ', ''));
                              } finally {
                                if (mounted) setState(() => busy = false);
                              }
                            },
                      child: Text(busy ? 'Signing in...' : 'Login'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class SetupPage extends StatefulWidget {
  final VoidCallback onSuccess;
  const SetupPage({super.key, required this.onSuccess});
  @override
  State<SetupPage> createState() => _SetupPageState();
}

class _SetupPageState extends State<SetupPage> {
  final user = TextEditingController();
  final pass = TextEditingController();
  final confirm = TextEditingController();
  bool busy = false;
  bool hidden = true;

  @override
  void dispose() {
    user.dispose();
    pass.dispose();
    confirm.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext c) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 430),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Icon(Icons.admin_panel_settings, size: 72, color: gold),
                  const SizedBox(height: 14),
                  const Text(
                    'First-time captain setup',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Create the captain username and password for this device. They are stored locally on the phone and no internet connection or backend is required. Keep them somewhere safe because there is no password recovery.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white70),
                  ),
                  const SizedBox(height: 24),
                  TextField(controller: user, decoration: const InputDecoration(labelText: 'Username')),
                  const SizedBox(height: 12),
                  TextField(
                    controller: pass,
                    obscureText: hidden,
                    decoration: InputDecoration(
                      labelText: 'Password',
                      suffixIcon: IconButton(
                        icon: Icon(hidden ? Icons.visibility : Icons.visibility_off),
                        onPressed: () => setState(() => hidden = !hidden),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: confirm,
                    obscureText: true,
                    decoration: const InputDecoration(labelText: 'Confirm password'),
                  ),
                  const SizedBox(height: 18),
                  FilledButton(
                    onPressed: busy
                        ? null
                        : () async {
                            if (user.text.trim().length < 3 || pass.text.length < 6) {
                              flash(c, 'Username must be at least 3 characters and password at least 6');
                              return;
                            }
                            if (pass.text != confirm.text) {
                              flash(c, 'Passwords do not match');
                              return;
                            }
                            setState(() => busy = true);
                            try {
                              await AuthService.setup(user.text.trim(), pass.text);
                              if (mounted) widget.onSuccess();
                            } catch (e) {
                              if (mounted) flash(c, e.toString().replaceFirst('Exception: ', ''));
                            } finally {
                              if (mounted) setState(() => busy = false);
                            }
                          },
                    child: Text(busy ? 'Creating account...' : 'Create captain account'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class Shell extends StatefulWidget { final AcademyStore store; const Shell({super.key,required this.store});@override State<Shell> createState()=>_ShellState();}
class _ShellState extends State<Shell> {
  int page=0;
  @override Widget build(BuildContext context){final screens=[HomePage(widget.store),BranchesPage(widget.store),PlayersPage(widget.store),SessionsPage(widget.store),MorePage(widget.store)];return Scaffold(
    appBar:AppBar(title:Row(children:[const Icon(Icons.track_changes,color:gold),const SizedBox(width:10),Text(['Overview','Branches','Players','Sessions','More'][page],style:const TextStyle(fontWeight:FontWeight.bold))]),actions:[IconButton(icon:const Icon(Icons.notifications_outlined),onPressed:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>AlertsPage(widget.store))))]),
    body:SafeArea(child:screens[page]),
    bottomNavigationBar:NavigationBar(selectedIndex:page,onDestinationSelected:(v)=>setState(()=>page=v),destinations:const [
      NavigationDestination(icon:Icon(Icons.dashboard_outlined),label:'Home'),
      NavigationDestination(icon:Icon(Icons.place_outlined),label:'Branches'),
      NavigationDestination(icon:Icon(Icons.people_outline),label:'Players'),
      NavigationDestination(icon:Icon(Icons.calendar_month_outlined),label:'Sessions'),
      NavigationDestination(icon:Icon(Icons.menu),label:'More'),
    ]),
  );}
}
Widget section(String title,{Widget? trailing})=>Padding(padding:const EdgeInsets.only(top:12,bottom:8),child:Row(children:[Expanded(child:Text(title,style:const TextStyle(fontSize:18,fontWeight:FontWeight.bold))),if(trailing!=null)trailing]));
Widget tile(String title,String subtitle,{IconData icon=Icons.chevron_right,VoidCallback? onTap,Widget? trailing})=>Card(child:ListTile(title:Text(title),subtitle:Text(subtitle),leading:Icon(icon,color:gold),trailing:trailing??const Icon(Icons.chevron_right),onTap:onTap));
Widget stat(String name,String value,IconData icon)=>Card(child:Padding(padding:const EdgeInsets.all(15),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Icon(icon,color:gold),const SizedBox(height:10),Text(value,style:const TextStyle(fontSize:25,fontWeight:FontWeight.bold)),Text(name,style:const TextStyle(color:Colors.white70))])));
Widget padded(Widget child)=>Padding(padding:const EdgeInsets.all(12),child:child);
void go(BuildContext c,Widget p)=>Navigator.push(c,MaterialPageRoute(builder:(_)=>p));

class HomePage extends StatelessWidget {final AcademyStore s;const HomePage(this.s,{super.key});@override Widget build(BuildContext c){final players=s.rows('players');final paid=s.rows('payments').fold<double>(0,(a,p)=>a+(p['amount'] as num).toDouble()); final pending=s.rows('makeups').where((x)=>x['status']=='pending').length;return ListView(padding:const EdgeInsets.all(12),children:[
  const Text('BRILLIANT ARCHERY',style:TextStyle(color:gold,letterSpacing:2,fontSize:12,fontWeight:FontWeight.bold)),const SizedBox(height:5),const Text('Academy dashboard',style:TextStyle(fontSize:25,fontWeight:FontWeight.bold)),const SizedBox(height:14),
  GridView.count(crossAxisCount:2,shrinkWrap:true,physics:const NeverScrollableScrollPhysics(),childAspectRatio:1.5,children:[stat('Branches','${s.rows('branches').length}',Icons.place),stat('Active players','${players.where((p)=>p['active']==true).length}',Icons.people),stat('Renewals due','${s.dueCount()}',Icons.payments),stat('Makeups pending','$pending',Icons.event_repeat)]),
  section('Payments'),tile('Total recorded','EGP ${paid.toStringAsFixed(0)}',icon:Icons.account_balance_wallet,onTap:()=>go(c,PaymentsPage(s))),
  section('Attention required'),...players.where((p)=>s.due(p['id'] as String)).map((p)=>tile(p['name'].toString(),'8/8 sessions — renewal due',icon:Icons.warning_amber,onTap:()=>go(c,PlayerDetail(s,p['id'] as String)))),
  if(s.dueCount()==0) const Card(child:Padding(padding:EdgeInsets.all(16),child:Text('No subscriptions have reached 8/8 yet.'))),
  section('Upcoming competitions'),...s.rows('competitions').where((e)=>e['status']!='finished').map((e)=>tile(e['name'].toString(),fmtDate(e['date'] as String),icon:Icons.emoji_events,onTap:()=>go(c,CompetitionDetail(s,e['id'] as String)))),
  if(s.rows('competitions').isEmpty) const Card(child:Padding(padding:EdgeInsets.all(16),child:Text('No competitions scheduled.'))),
]);}}

class BranchesPage extends StatelessWidget { final AcademyStore s;const BranchesPage(this.s,{super.key});@override Widget build(BuildContext c)=>ListView(padding:const EdgeInsets.all(12),children:[section('Academy branches',trailing:FilledButton.icon(onPressed:()=>go(c,BranchEditor(s)),icon:const Icon(Icons.add),label:const Text('Add'))),...s.rows('branches').map((b){final d=List<int>.from(b['days']);final t=List<String>.from(b['times']);return tile(b['name'] as String,'${weekday(d[0])} ${displayTime(t[0])} · ${weekday(d[1])} ${displayTime(t[1])}',icon:Icons.location_on,onTap:()=>go(c,BranchEditor(s,existing:b)));})]);}
class BranchEditor extends StatefulWidget {final AcademyStore s;final Map<String,dynamic>? existing;const BranchEditor(this.s,{super.key,this.existing});@override State<BranchEditor> createState()=>_BranchEditorState();}
class _BranchEditorState extends State<BranchEditor>{late final name=TextEditingController(text:widget.existing?['name']??'');late int d1=widget.existing==null?3:(widget.existing!['days'] as List)[0] as int;late int d2=widget.existing==null?6:(widget.existing!['days'] as List)[1] as int;late String t1=widget.existing==null?'17:00':(widget.existing!['times'] as List)[0] as String;late String t2=widget.existing==null?'16:00':(widget.existing!['times'] as List)[1] as String;
@override void dispose(){name.dispose();super.dispose();}
Widget selector(String title,int day,String time,void Function(int) setDay,void Function(String) setTime)=>Column(crossAxisAlignment:CrossAxisAlignment.start,children:[section(title),DropdownButtonFormField<int>(value:day,items:[1,2,3,4,5,6,7].map((e)=>DropdownMenuItem(value:e,child:Text(weekday(e)))).toList(),onChanged:(v){if(v!=null)setState(()=>setDay(v));}),const SizedBox(height:10),DropdownButtonFormField<String>(value:time,items:[for(int h=8;h<=22;h++)for(final m in ['00','30'])'$h'.padLeft(2,'0')+':'+m].map((v)=>DropdownMenuItem(value:v,child:Text(displayTime(v)))).toList(),onChanged:(v){if(v!=null)setState(()=>setTime(v));})]);
@override Widget build(BuildContext c)=>Scaffold(appBar:AppBar(title:Text(widget.existing==null?'Add branch':'Edit branch')),body:ListView(padding:const EdgeInsets.all(16),children:[TextField(controller:name,decoration:const InputDecoration(labelText:'Branch name')),selector('First weekly training',d1,t1,(v)=>d1=v,(v)=>t1=v),selector('Second weekly training',d2,t2,(v)=>d2=v,(v)=>t2=v),const SizedBox(height:24),FilledButton(onPressed:()async{if(name.text.trim().isEmpty||d1==d2){flash(c,'Enter a name and select two different days');return;}final row={'name':name.text.trim(),'days':[d1,d2],'times':[t1,t2]};await action(c,()async{if(widget.existing==null){await widget.s.add('branches',{'id':uid(),...row});}else{await widget.s.update('branches',widget.existing!['id'] as String,row);}});if(c.mounted)Navigator.pop(c);},child:const Text('Save branch'))]));
}

class PlayersPage extends StatefulWidget{final AcademyStore s;const PlayersPage(this.s,{super.key});@override State<PlayersPage> createState()=>_PlayersPageState();}
class _PlayersPageState extends State<PlayersPage>{String query='';String branch='all';@override Widget build(BuildContext c){final branches=widget.s.rows('branches');final players=widget.s.rows('players').where((p)=>p['name'].toString().toLowerCase().contains(query.toLowerCase())&&(branch=='all'||p['branchId']==branch)).toList();return ListView(padding:const EdgeInsets.all(12),children:[section('Players',trailing:FilledButton.icon(icon:const Icon(Icons.person_add),label:const Text('Add'),onPressed:()=>go(c,PlayerEditor(widget.s)))),TextField(decoration:const InputDecoration(labelText:'Search by name',prefixIcon:Icon(Icons.search)),onChanged:(v)=>setState(()=>query=v)),const SizedBox(height:10),DropdownButtonFormField<String>(value:branch,items:[const DropdownMenuItem(value:'all',child:Text('All branches')),...branches.map((b)=>DropdownMenuItem(value:b['id'] as String,child:Text(b['name'] as String)))],onChanged:(v)=>setState(()=>branch=v??'all')),...players.map((p){final cycle=widget.s.activeCycle(p['id'] as String);final n=cycle==null?0:widget.s.credits(cycle['id'] as String);return tile(p['name'] as String,'${widget.s.branchName(p['branchId'] as String)} · $n/8 · ${p['active']==true?'Active':'Inactive'}',icon:Icons.person,onTap:()=>go(c,PlayerDetail(widget.s,p['id'] as String)));}),if(players.isEmpty)const Padding(padding:EdgeInsets.all(24),child:Text('No players yet. Add your first player.'))]);}}

class PlayerEditor extends StatefulWidget{final AcademyStore s;final Map<String,dynamic>? existing;const PlayerEditor(this.s,{super.key,this.existing});@override State<PlayerEditor> createState()=>_PlayerEditorState();}
class _PlayerEditorState extends State<PlayerEditor>{late final name=TextEditingController(text:widget.existing?['name']??'');late final phone=TextEditingController(text:widget.existing?['phone']??'');late final fee=TextEditingController(text:widget.existing?['fee'].toString()??'1200');late String branch=widget.existing?['branchId']??widget.s.rows('branches').first['id'] as String;late DateTime joined=widget.existing==null?DateTime.now():parseDay(widget.existing!['joined'] as String);late bool active=widget.existing?['active']??true;
@override void dispose(){name.dispose();phone.dispose();fee.dispose();super.dispose();}
@override Widget build(BuildContext c)=>Scaffold(appBar:AppBar(title:Text(widget.existing==null?'Add player':'Edit player')),body:ListView(padding:const EdgeInsets.all(16),children:[TextField(controller:name,decoration:const InputDecoration(labelText:'Full name')),const SizedBox(height:12),TextField(controller:phone,keyboardType:TextInputType.phone,decoration:const InputDecoration(labelText:'Phone or guardian phone')),const SizedBox(height:12),DropdownButtonFormField<String>(value:branch,decoration:const InputDecoration(labelText:'Branch'),items:widget.s.rows('branches').map((b)=>DropdownMenuItem(value:b['id'] as String,child:Text(b['name'] as String))).toList(),onChanged:(v)=>setState(()=>branch=v??branch)),const SizedBox(height:12),TextField(controller:fee,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'Fee per 8 sessions (EGP)')),const SizedBox(height:12),ListTile(title:const Text('Join date'),subtitle:Text(fmtDate(dayKey(joined))),trailing:const Icon(Icons.date_range),onTap:()async{final d=await showDatePicker(context:c,initialDate:joined,firstDate:DateTime(2020),lastDate:DateTime(2040));if(d!=null)setState(()=>joined=d);}),SwitchListTile(title:const Text('Active player'),value:active,onChanged:(v)=>setState(()=>active=v)),const SizedBox(height:20),FilledButton(onPressed:()async{final amount=double.tryParse(fee.text);if(name.text.trim().isEmpty||amount==null||amount<0){flash(c,'Enter a valid name and fee');return;}final row={'name':name.text.trim(),'phone':phone.text.trim(),'branchId':branch,'joined':dayKey(joined),'fee':amount,'active':active};await action(c,()async{if(widget.existing==null){final id=uid();await widget.s.add('players',{'id':id,...row});await widget.s.createCycle(id,amount);}else{await widget.s.update('players',widget.existing!['id'] as String,row);}});if(c.mounted)Navigator.pop(c);},child:const Text('Save player'))]));
}

class PlayerDetail extends StatelessWidget{final AcademyStore s;final String playerId;const PlayerDetail(this.s,this.playerId,{super.key});@override Widget build(BuildContext c){final player=s.find('players',playerId);if(player==null)return const Scaffold(body:Center(child:Text('Player not found')));final cycle=s.activeCycle(playerId);final n=cycle==null?0:s.credits(cycle['id'] as String);final used=cycle==null?0:s.excusesUsed(cycle['id'] as String);final entries=s.rows('entries').where((x)=>x['playerId']==playerId&&x['medal']!='None').toList();final golds=entries.where((e)=>e['medal']=='Gold').length;final silvers=entries.where((e)=>e['medal']=='Silver').length;final bronzes=entries.where((e)=>e['medal']=='Bronze').length;final makeups=s.rows('makeups').where((x)=>x['playerId']==playerId&&x['status']=='pending').toList();final scores=s.rows('scores').where((x)=>x['playerId']==playerId).toList().reversed.toList();return Scaffold(appBar:AppBar(title:Text(player['name'] as String),actions:[IconButton(icon:const Icon(Icons.edit),onPressed:()=>go(c,PlayerEditor(s,existing:player)))]),body:ListView(padding:const EdgeInsets.all(12),children:[
  Card(child:Padding(padding:const EdgeInsets.all(16),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(s.branchName(player['branchId'] as String),style:const TextStyle(color:gold)),Text('Joined ${fmtDate(player['joined'] as String)}'),Text(player['phone'] as String),const SizedBox(height:12),Text('Subscription ${cycle?['number']??1} · $n / 8 credited sessions',style:const TextStyle(fontSize:18,fontWeight:FontWeight.bold)),const SizedBox(height:10),LinearProgressIndicator(value:n/8,minHeight:10,color:gold),const SizedBox(height:12),Text(n>=8?'RENEWAL DUE':'${8-n} credits remaining'),Text('Personal excuses: $used / 1'),Text('Pending makeups: ${makeups.length}'),Text('Current cycle: ${cycle?['paid']==true?'Paid':'Unpaid'}'),]))),
  if(cycle!=null && cycle['paid']!=true) FilledButton.icon(icon:const Icon(Icons.payments),label:Text('Record payment · EGP ${cycle['fee']}'),onPressed:()=>paymentDialog(c,s,playerId)),
  if(n>=8) FilledButton.icon(icon:const Icon(Icons.restart_alt),label:const Text('Start next 8-session cycle'),onPressed:()=>confirmNextCycle(c,s,player)),
  section('Score tracking',trailing:FilledButton.icon(onPressed:()=>go(c,ScoreEntryPage(s,playerId)),icon:const Icon(Icons.add),label:const Text('Add score'))),
  ...scores.take(8).map((x)=>tile('${x['total']} / ${x['maxTotal']}','${fmtDate(x['date'] as String)} · ${x['rounds']} rounds × ${x['arrowsPerRound']} arrows · ${(x['percentage'] as num).toStringAsFixed(1)}%',icon:Icons.gps_fixed)),
  if(scores.isEmpty)const Text('No score sessions recorded yet.'),
  section('Medal collection'),Row(children:[Expanded(child:stat('Gold','$golds',Icons.workspace_premium)),Expanded(child:stat('Silver','$silvers',Icons.military_tech)),Expanded(child:stat('Bronze','$bronzes',Icons.emoji_events))]),
  section('Pending makeup sessions'),...makeups.map((m)=>tile(m['reason']=='personal'?'Approved excuse':'Competition replacement','Created ${fmtDate(m['created'] as String)}',icon:Icons.event_repeat,trailing:TextButton(onPressed:()=>action(c,()=>s.completeMakeup(m['id'] as String)),child:const Text('Complete')))),
  if(makeups.isEmpty)const Text('No pending makeups'),
  section('Attendance history'),...s.rows('attendance').where((e)=>e['playerId']==playerId).toList().reversed.take(30).map((e)=>tile(e['status'].toString(),'${fmtDate(e['date'] as String)} · ${e['source']??'regular'}',icon:e['status']=='present'?Icons.check_circle:Icons.info_outline)),
  section('Medal history'),...entries.map((e){final event=s.find('competitions',e['competitionId'] as String);return tile(event?['name']?.toString()??'Competition','${e['medal']} · ${event?['date']??''}',icon:Icons.military_tech);}),
]));}}


class ScoreEntryPage extends StatefulWidget{
  final AcademyStore s;final String playerId;
  const ScoreEntryPage(this.s,this.playerId,{super.key});
  @override State<ScoreEntryPage> createState()=>_ScoreEntryPageState();
}
class _ScoreEntryPageState extends State<ScoreEntryPage>{
  int rounds=6;int arrowsPerRound=3;int maxPerArrow=10;
  List<TextEditingController> controllers=[];
  @override void initState(){super.initState();_resetControllers();}
  void _resetControllers(){for(final c in controllers){c.dispose();}controllers=List.generate(rounds*arrowsPerRound,(_)=>TextEditingController());}
  @override void dispose(){for(final c in controllers){c.dispose();}super.dispose();}
  int get total=>controllers.fold(0,(sum,c)=>sum+(int.tryParse(c.text)??0));
  int get maxTotal=>rounds*arrowsPerRound*maxPerArrow;
  @override Widget build(BuildContext c)=>Scaffold(appBar:AppBar(title:Text('Score · ${widget.s.playerName(widget.playerId)}')),body:ListView(padding:const EdgeInsets.all(16),children:[Row(children:[Expanded(child:DropdownButtonFormField<int>(value:rounds,decoration:const InputDecoration(labelText:'Rounds'),items:[3,4,5,6,8,10,12].map((v)=>DropdownMenuItem(value:v,child:Text('$v'))).toList(),onChanged:(v){if(v!=null)setState((){rounds=v;_resetControllers();});})),const SizedBox(width:10),Expanded(child:DropdownButtonFormField<int>(value:arrowsPerRound,decoration:const InputDecoration(labelText:'Arrows / round'),items:[3,6].map((v)=>DropdownMenuItem(value:v,child:Text('$v'))).toList(),onChanged:(v){if(v!=null)setState((){arrowsPerRound=v;_resetControllers();});}))]),const SizedBox(height:12),DropdownButtonFormField<int>(value:maxPerArrow,decoration:const InputDecoration(labelText:'Maximum per arrow'),items:[10].map((v)=>DropdownMenuItem(value:v,child:Text('$v'))).toList(),onChanged:(v){if(v!=null)setState(()=>maxPerArrow=v);}),const SizedBox(height:18),for(int r=0;r<rounds;r++)Card(child:Padding(padding:const EdgeInsets.all(12),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text('Round ${r+1}',style:const TextStyle(fontWeight:FontWeight.bold)),const SizedBox(height:8),Wrap(spacing:8,runSpacing:8,children:[for(int a=0;a<arrowsPerRound;a++)SizedBox(width:88,child:TextField(controller:controllers[r*arrowsPerRound+a],keyboardType:TextInputType.number,onChanged:(_)=>setState((){}),decoration:InputDecoration(labelText:'Arrow ${a+1}')))]),const SizedBox(height:8),Text('Round total: ${List.generate(arrowsPerRound,(a)=>int.tryParse(controllers[r*arrowsPerRound+a].text)??0).fold(0,(x,y)=>x+y)} / ${arrowsPerRound*maxPerArrow}',style:const TextStyle(color:gold))]))),const SizedBox(height:10),Card(child:Padding(padding:const EdgeInsets.all(16),child:Column(children:[Text('$total / $maxTotal',style:const TextStyle(fontSize:30,fontWeight:FontWeight.bold,color:gold)),Text(maxTotal==0?'0%':'${(total*100/maxTotal).toStringAsFixed(1)}%')]))),const SizedBox(height:14),FilledButton.icon(onPressed:()async{for(final ctrl in controllers){final v=int.tryParse(ctrl.text);if(v==null||v<0||v>maxPerArrow){flash(c,'Each arrow must be between 0 and $maxPerArrow');return;}}final values=controllers.map((e)=>int.parse(e.text)).toList();await action(c,()=>widget.s.add('scores',{'id':uid(),'playerId':widget.playerId,'date':dayKey(DateTime.now()),'rounds':rounds,'arrowsPerRound':arrowsPerRound,'maxPerArrow':maxPerArrow,'values':values,'total':total,'maxTotal':maxTotal,'percentage':maxTotal==0?0:total*100/maxTotal}));if(c.mounted)Navigator.pop(c);},icon:const Icon(Icons.save),label:const Text('Save score session'))]));
}

Future<void> paymentDialog(BuildContext c,AcademyStore s,String playerId)async{String method='Cash';await showDialog(context:c,builder:(ctx)=>StatefulBuilder(builder:(ctx,set)=>AlertDialog(title:const Text('Record payment'),content:DropdownButtonFormField<String>(value:method,items:['Cash','InstaPay','Bank transfer','Other'].map((v)=>DropdownMenuItem(value:v,child:Text(v))).toList(),onChanged:(v)=>set(()=>method=v??method)),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Cancel')),FilledButton(onPressed:()async{await action(c,()=>s.recordPayment(playerId,method));if(ctx.mounted)Navigator.pop(ctx);},child:const Text('Confirm'))])));}
Future<void> confirmNextCycle(BuildContext c,AcademyStore s,Map<String,dynamic> p)async{final yes=await showDialog<bool>(context:c,builder:(ctx)=>AlertDialog(title:const Text('Start next subscription?'),content:const Text('A new unpaid eight-session subscription will open. Record the payment separately.'),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Cancel')),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Continue'))]));if(yes==true&&c.mounted)await action(c,()=>s.createCycle(p['id'] as String,(p['fee'] as num).toDouble()));}

class SessionsPage extends StatefulWidget {
  final AcademyStore s;
  const SessionsPage(this.s, {super.key});
  @override
  State<SessionsPage> createState() => _SessionsPageState();
}

class _SessionsPageState extends State<SessionsPage> {
  String? branch;
  DateTime month = DateTime(DateTime.now().year, DateTime.now().month, 1);
  DateTime? selectedDay;

  static const _monthNames = <String>[
    'January', 'February', 'March', 'April', 'May', 'June',
    'July', 'August', 'September', 'October', 'November', 'December'
  ];

  void _moveMonth(int delta) {
    setState(() {
      month = DateTime(month.year, month.month + delta, 1);
      selectedDay = null;
    });
  }

  @override
  Widget build(BuildContext c) {
    final branches = widget.s.rows('branches');
    if (branches.isEmpty) {
      return const Center(child: Text('Create a branch first'));
    }

    branch ??= branches.first['id'] as String;
    if (!branches.any((b) => b['id'] == branch)) {
      branch = branches.first['id'] as String;
    }

    final sessions = widget.s.branchSessionsForMonth(branch!, month);
    final byDate = <String, List<Map<String, dynamic>>>{};
    for (final session in sessions) {
      final date = session['date'] as String;
      byDate.putIfAbsent(date, () => <Map<String, dynamic>>[]).add(session);
    }

    final firstDay = DateTime(month.year, month.month, 1);
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    final leadingBlanks = firstDay.weekday - 1; // Monday-first calendar.
    final totalCells = ((leadingBlanks + daysInMonth + 6) ~/ 7) * 7;
    final today = DateTime.now();
    final selectedKey = selectedDay == null ? null : dayKey(selectedDay!);
    final selectedSessions = selectedKey == null
        ? <Map<String, dynamic>>[]
        : (byDate[selectedKey] ?? <Map<String, dynamic>>[]);

    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
      children: [
        section('Monthly training calendar'),
        DropdownButtonFormField<String>(
          value: branch,
          decoration: const InputDecoration(labelText: 'Branch'),
          items: branches
              .map((b) => DropdownMenuItem<String>(
                    value: b['id'] as String,
                    child: Text(b['name'] as String),
                  ))
              .toList(),
          onChanged: (v) => setState(() {
            branch = v;
            selectedDay = null;
          }),
        ),
        const SizedBox(height: 14),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                Row(
                  children: [
                    IconButton(
                      tooltip: 'Previous month',
                      onPressed: () => _moveMonth(-1),
                      icon: const Icon(Icons.chevron_left),
                    ),
                    Expanded(
                      child: Text(
                        '${_monthNames[month.month - 1]} ${month.year}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Next month',
                      onPressed: () => _moveMonth(1),
                      icon: const Icon(Icons.chevron_right),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    for (final label in const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'])
                      Expanded(
                        child: Text(
                          label,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white60,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: totalCells,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 7,
                    mainAxisSpacing: 5,
                    crossAxisSpacing: 5,
                    childAspectRatio: 0.82,
                  ),
                  itemBuilder: (context, index) {
                    final dayNumber = index - leadingBlanks + 1;
                    if (dayNumber < 1 || dayNumber > daysInMonth) {
                      return const SizedBox.shrink();
                    }

                    final date = DateTime(month.year, month.month, dayNumber);
                    final key = dayKey(date);
                    final daySessions = byDate[key] ?? <Map<String, dynamic>>[];
                    final hasSession = daySessions.isNotEmpty;
                    final isToday = date.year == today.year &&
                        date.month == today.month &&
                        date.day == today.day;
                    final isSelected = selectedKey == key;

                    return InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: hasSession
                          ? () => setState(() => selectedDay = date)
                          : null,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 150),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? gold.withValues(alpha: 0.22)
                              : hasSession
                                  ? gold.withValues(alpha: 0.08)
                                  : Colors.white.withValues(alpha: 0.025),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isSelected || isToday
                                ? gold
                                : Colors.white.withValues(alpha: 0.06),
                            width: isSelected || isToday ? 1.5 : 1,
                          ),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              '$dayNumber',
                              style: TextStyle(
                                fontWeight: hasSession || isToday
                                    ? FontWeight.bold
                                    : FontWeight.normal,
                                color: isToday ? gold : Colors.white,
                              ),
                            ),
                            const SizedBox(height: 4),
                            if (hasSession)
                              Container(
                                width: 6,
                                height: 6,
                                decoration: const BoxDecoration(
                                  color: gold,
                                  shape: BoxShape.circle,
                                ),
                              ),
                            if (daySessions.length > 1) ...[
                              const SizedBox(height: 2),
                              Text(
                                '${daySessions.length}',
                                style: const TextStyle(
                                  color: Colors.white60,
                                  fontSize: 9,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        if (sessions.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 20),
            child: Center(child: Text('No training sessions this month.')),
          )
        else if (selectedDay == null) ...[
          Text(
            '${sessions.length} scheduled session${sessions.length == 1 ? '' : 's'} this month',
            style: const TextStyle(color: Colors.white70),
          ),
          const SizedBox(height: 8),
          ...sessions.map((session) => _sessionTile(c, session)),
        ] else ...[
          Row(
            children: [
              Expanded(
                child: Text(
                  'Sessions on ${fmtDate(selectedKey!)}',
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              TextButton(
                onPressed: () => setState(() => selectedDay = null),
                child: const Text('Show month'),
              ),
            ],
          ),
          if (selectedSessions.isEmpty)
            const Text('No session on this day.')
          else
            ...selectedSessions.map((session) => _sessionTile(c, session)),
        ],
      ],
    );
  }

  Widget _sessionTile(BuildContext c, Map<String, dynamic> session) {
    final count = widget.s
        .rows('attendance')
        .where((a) => a['sessionId'] == session['id'])
        .length;
    return tile(
      '${weekday(parseDay(session['date'] as String).weekday)}, ${fmtDate(session['date'] as String)} · ${displayTime(session['time'] as String)}',
      '$count player records · ${session['status']}',
      icon: Icons.calendar_today,
      onTap: () => go(c, AttendancePage(widget.s, session)),
    );
  }
}

class AttendancePage extends StatefulWidget{final AcademyStore s;final Map<String,dynamic> session;const AttendancePage(this.s,this.session,{super.key});@override State<AttendancePage> createState()=>_AttendancePageState();}
class _AttendancePageState extends State<AttendancePage>{@override Widget build(BuildContext c){final players=widget.s.rows('players').where((p)=>p['branchId']==widget.session['branchId']&&p['active']==true&&(p['joined'] as String).compareTo(widget.session['date'] as String)<=0).toList();final recorded=widget.s.rows('attendance').where((a)=>a['sessionId']==widget.session['id']).toList();return Scaffold(appBar:AppBar(title:Text('${fmtDate(widget.session['date'] as String)} · ${displayTime(widget.session['time'] as String)}')),body:ListView(padding:const EdgeInsets.all(12),children:[Text('${players.length} eligible players · ${recorded.length} recorded'),const SizedBox(height:8),...players.map((p){final existing=recorded.where((a)=>a['playerId']==p['id']).toList();final cycle=widget.s.activeCycle(p['id'] as String);final credit=cycle==null?0:widget.s.credits(cycle['id'] as String);return Card(child:Padding(padding:const EdgeInsets.all(12),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(p['name'] as String,style:const TextStyle(fontWeight:FontWeight.bold)),Text('$credit / 8 sessions'),if(existing.isNotEmpty)Text('Recorded: ${existing.first['status']}',style:const TextStyle(color:gold))else Wrap(spacing:6,runSpacing:6,children:[for(final option in [('Present','present'),('Absent','absent'),('Excused','excused')]) OutlinedButton(onPressed:()=>action(c,()=>widget.s.registerAttendance(p['id'] as String,widget.session,option.$2)),child:Text(option.$1))])])));})]));}}

class MorePage extends StatelessWidget{final AcademyStore s;const MorePage(this.s,{super.key});@override Widget build(BuildContext c)=>ListView(padding:const EdgeInsets.all(12),children:[tile('Payments','History, collections and renewals',icon:Icons.payments,onTap:()=>go(c,PaymentsPage(s))),tile('Competitions','Schedule events, attendance and medals',icon:Icons.emoji_events,onTap:()=>go(c,CompetitionsPage(s))),tile('Makeup sessions','Outstanding and completed replacements',icon:Icons.event_repeat,onTap:()=>go(c,MakeupsPage(s))),tile('Reports','Branch revenue and attendance totals',icon:Icons.bar_chart,onTap:()=>go(c,ReportsPage(s))),tile('Notifications','Payment due and pending reminders',icon:Icons.notifications,onTap:()=>go(c,AlertsPage(s))),const SizedBox(height:18),const Divider(),const SizedBox(height:12),Center(child:Column(children:[const Text('Made by',style:TextStyle(color:Colors.white54,fontSize:12)),const SizedBox(height:8),Image.asset('assets/hanafy_logo.png',height:56,fit:BoxFit.contain),const SizedBox(height:6),const Text('HANAFY',style:TextStyle(fontWeight:FontWeight.bold,letterSpacing:2,color:Colors.white70))]))]);}

class PaymentsPage extends StatelessWidget{final AcademyStore s;const PaymentsPage(this.s,{super.key});@override Widget build(BuildContext c){final payments=s.rows('payments').reversed.toList();return Scaffold(appBar:AppBar(title:const Text('Payments')),body:ListView(padding:const EdgeInsets.all(12),children:[section('Renewals due'),...s.rows('players').where((p)=>p['active']==true&&s.due(p['id'] as String)).map((p)=>tile(p['name'] as String,'8/8 completed · Next cycle due',icon:Icons.warning,onTap:()=>go(c,PlayerDetail(s,p['id'] as String)))),section('Payment history'),...payments.map((p)=>tile(s.playerName(p['playerId'] as String),'EGP ${p['amount']} · ${p['method']} · ${fmtDate(p['date'] as String)}',icon:Icons.receipt_long)),if(payments.isEmpty)const Text('No payments recorded.')]));}}

class CompetitionsPage extends StatelessWidget{final AcademyStore s;const CompetitionsPage(this.s,{super.key});@override Widget build(BuildContext c)=>Scaffold(appBar:AppBar(title:const Text('Competitions')),body:ListView(padding:const EdgeInsets.all(12),children:[FilledButton.icon(onPressed:()=>go(c,CompetitionEditor(s)),icon:const Icon(Icons.add),label:const Text('Add competition')),section('Events'),...s.rows('competitions').reversed.map((e)=>tile(e['name'] as String,'${fmtDate(e['date'] as String)} · ${s.branchName(e['branchId'] as String)} · ${e['status']}',icon:Icons.emoji_events,onTap:()=>go(c,CompetitionDetail(s,e['id'] as String))))]));}
class CompetitionEditor extends StatefulWidget{final AcademyStore s;const CompetitionEditor(this.s,{super.key});@override State<CompetitionEditor> createState()=>_CompetitionEditorState();}
class _CompetitionEditorState extends State<CompetitionEditor>{final name=TextEditingController();DateTime date=DateTime.now();String? branch;String? sessionId;@override void dispose(){name.dispose();super.dispose();}@override Widget build(BuildContext c){final branches=widget.s.rows('branches');branch??=branches.first['id'] as String;final slots=widget.s.branchSessions(branch!,daysBack:0,daysAhead:160).where((x)=>x['date']==dayKey(date)).toList();if(!slots.any((x)=>x['id']==sessionId))sessionId=slots.isEmpty?null:slots.first['id'] as String;return Scaffold(appBar:AppBar(title:const Text('Create competition')),body:ListView(padding:const EdgeInsets.all(16),children:[TextField(controller:name,decoration:const InputDecoration(labelText:'Competition name')),const SizedBox(height:12),DropdownButtonFormField<String>(value:branch,items:branches.map((b)=>DropdownMenuItem(value:b['id'] as String,child:Text(b['name'] as String))).toList(),onChanged:(v)=>setState(()=>branch=v)),ListTile(title:const Text('Competition date'),subtitle:Text(fmtDate(dayKey(date))),trailing:const Icon(Icons.date_range),onTap:()async{final v=await showDatePicker(context:c,initialDate:date,firstDate:DateTime(2020),lastDate:DateTime(2040));if(v!=null)setState(()=>date=v);}),const SizedBox(height:8),if(slots.isEmpty)const Text('Choose a regular branch training day so the competition can replace one scheduled session.',style:TextStyle(color:Colors.orangeAccent))else DropdownButtonFormField<String>(value:sessionId,decoration:const InputDecoration(labelText:'Replaced training slot'),items:slots.map((x)=>DropdownMenuItem(value:x['id'] as String,child:Text(displayTime(x['time'] as String)))).toList(),onChanged:(v)=>setState(()=>sessionId=v)),const SizedBox(height:20),FilledButton(onPressed:sessionId==null?null:()async{if(name.text.trim().isEmpty){flash(c,'Enter a competition name');return;}await action(c,()=>widget.s.add('competitions',{'id':uid(),'name':name.text.trim(),'date':dayKey(date),'branchId':branch,'sessionId':sessionId,'status':'scheduled'}));if(c.mounted)Navigator.pop(c);},child:const Text('Create'))]));}}

class CompetitionDetail extends StatelessWidget{final AcademyStore s;final String eventId;const CompetitionDetail(this.s,this.eventId,{super.key});@override Widget build(BuildContext c){final event=s.find('competitions',eventId);if(event==null)return const Scaffold(body:Center(child:Text('Missing competition')));final players=s.rows('players').where((p)=>p['branchId']==event['branchId']&&p['active']==true&&(p['joined'] as String).compareTo(event['date'] as String)<=0).toList();final entries=s.rows('entries').where((e)=>e['competitionId']==eventId).toList();final finished=event['status']=='finished';return Scaffold(appBar:AppBar(title:Text(event['name'] as String)),body:ListView(padding:const EdgeInsets.all(12),children:[Text('${fmtDate(event['date'] as String)} · ${s.branchName(event['branchId'] as String)}'),const SizedBox(height:8),const Text('Select competitors, record whether they attended, and assign a medal. Finishing the event credits participating attendees and creates makeups for others.'),if(!finished)Padding(padding:const EdgeInsets.symmetric(vertical:14),child:FilledButton.icon(onPressed:()async{final yes=await showDialog<bool>(context:c,builder:(ctx)=>AlertDialog(title:const Text('Finish competition?'),content:const Text('This permanently records competition attendance and creates makeup obligations for all eligible nonparticipants. Review entries first.'),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Cancel')),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Finish'))]));if(yes==true&&c.mounted)await action(c,()=>s.finishCompetition(eventId));},icon:const Icon(Icons.flag),label:const Text('Finish competition & process credits'))),section('Player results'),...players.map((p){final entry=entries.where((x)=>x['playerId']==p['id']).toList();final e=entry.isEmpty?null:entry.first;return tile(p['name'] as String,e==null?'Not registered': '${e['attended']==true?'Attended':'Not attended'} · ${e['medal']}',icon:Icons.military_tech,onTap:finished?null:()=>competitionEntryDialog(c,s,eventId,p['id'] as String,e));})]));}}
Future<void> competitionEntryDialog(BuildContext c,AcademyStore s,String eventId,String playerId,Map<String,dynamic>? existing) async {bool attended=existing?['attended']==true;String medal=existing?['medal']?.toString()??'None';final rank=TextEditingController(text:existing?['rank']?.toString()??'');await showDialog(context:c,builder:(ctx)=>StatefulBuilder(builder:(ctx,set)=>AlertDialog(title:Text(s.playerName(playerId)),content:Column(mainAxisSize:MainAxisSize.min,children:[SwitchListTile(title:const Text('Attended competition'),value:attended,onChanged:(v)=>set(()=>attended=v)),DropdownButtonFormField<String>(value:medal,decoration:const InputDecoration(labelText:'Medal'),items:['None','Gold','Silver','Bronze'].map((m)=>DropdownMenuItem(value:m,child:Text(m))).toList(),onChanged:(v)=>set(()=>medal=v??'None')),const SizedBox(height:10),TextField(controller:rank,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'Rank (optional)'))]),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Cancel')),FilledButton(onPressed:()async{if(!attended&&medal!='None'){flash(c,'A medal requires attended participation');return;}await action(c,()async{final row={'competitionId':eventId,'playerId':playerId,'attended':attended,'medal':medal,'rank':rank.text};if(existing==null){await s.add('entries',{'id':uid(),...row});}else{await s.update('entries',existing['id'] as String,row);}});if(ctx.mounted)Navigator.pop(ctx);},child:const Text('Save'))])));rank.dispose();}

class MakeupsPage extends StatelessWidget{final AcademyStore s;const MakeupsPage(this.s,{super.key});@override Widget build(BuildContext c){final ms=s.rows('makeups');return Scaffold(appBar:AppBar(title:const Text('Makeup sessions')),body:ListView(padding:const EdgeInsets.all(12),children:[section('Pending'),...ms.where((m)=>m['status']=='pending').map((m)=>tile(s.playerName(m['playerId'] as String),'${m['reason']} · Created ${fmtDate(m['created'] as String)}',icon:Icons.event_repeat,trailing:TextButton(onPressed:()=>action(c,()=>s.completeMakeup(m['id'] as String)),child:const Text('Complete')))),section('Completed'),...ms.where((m)=>m['status']=='completed').map((m)=>tile(s.playerName(m['playerId'] as String),'Completed ${fmtDate(m['completed'] as String)}',icon:Icons.check_circle)),if(ms.isEmpty)const Text('No makeup records.')]));}}
class ReportsPage extends StatelessWidget{final AcademyStore s;const ReportsPage(this.s,{super.key});@override Widget build(BuildContext c)=>Scaffold(appBar:AppBar(title:const Text('Reports')),body:ListView(padding:const EdgeInsets.all(12),children:[for(final b in s.rows('branches')) Builder(builder:(c){final ps=s.rows('players').where((p)=>p['branchId']==b['id']).toList();final ids=ps.map((p)=>p['id']).toSet();final payments=s.rows('payments').where((p)=>ids.contains(p['playerId']));final total=payments.fold<double>(0,(a,p)=>a+(p['amount'] as num).toDouble());return Card(child:Padding(padding:const EdgeInsets.all(16),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(b['name'] as String,style:const TextStyle(fontSize:18,fontWeight:FontWeight.bold)),Text('Active players: ${ps.where((p)=>p['active']==true).length}'),Text('Payments collected (all time): EGP ${total.toStringAsFixed(2)}'),Text('Renewals due: ${ps.where((p)=>s.due(p['id'] as String)).length}'),Text('Pending makeups: ${s.rows('makeups').where((m)=>ids.contains(m['playerId'])&&m['status']=='pending').length}')])));})]));}
class AlertsPage extends StatelessWidget{final AcademyStore s;const AlertsPage(this.s,{super.key});@override Widget build(BuildContext c){final due=s.rows('players').where((p)=>s.due(p['id'] as String)).toList();final makeups=s.rows('makeups').where((m)=>m['status']=='pending').toList();return Scaffold(appBar:AppBar(title:const Text('In-app alerts')),body:ListView(padding:const EdgeInsets.all(12),children:[section('Renewal alerts'),...due.map((p)=>tile(p['name'] as String,'Eight credited sessions reached',icon:Icons.notifications_active,onTap:()=>go(c,PlayerDetail(s,p['id'] as String)))),section('Makeup reminders'),...makeups.map((m)=>tile(s.playerName(m['playerId'] as String),'Pending ${m['reason']} replacement',icon:Icons.calendar_today,onTap:()=>go(c,PlayerDetail(s,m['playerId'] as String)))),if(due.isEmpty&&makeups.isEmpty)const Text('No active alerts. Payment due reminders are also delivered as local device notifications when permission is granted.')]));}}
