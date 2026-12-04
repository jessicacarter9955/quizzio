import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:file_picker/file_picker.dart';
import 'package:excel/excel.dart' as xls;

void main() => runApp(const RadQuizApp());
const pink=Color(0xffef6391);
const blue=Color(0xff5264df);
const mint=Color(0xffe6f8f6);
const langs={'en':'🇺🇸 English (US)','it':'🇮🇹 Italiano','es':'🇪🇸 Español','fr':'🇫🇷 Français','de':'🇩🇪 Deutsch'};
const strings=<String,List<String>>{
 'play':["Let's Play","Giochiamo","¡A jugar!","Jouons !","Los geht’s!"],
 'subtitle':['Be the first!','Arriva primo!','¡Sé el primero!','Sois le premier !','Sei der Erste!'],
 'review':['Review mode','Ripasso','Repaso','Révision','Wiederholung'],
 'exam':['Exam practice','Simulazione esame','Simulacro','Examen blanc','Probeprüfung'],
 'duel':['Challenge a classmate','Sfida un compagno','Reta a un compañero','Défie un camarade','Fordere jemanden heraus'],
 'rank':['Leaderboard','Classifica','Clasificación','Classement','Rangliste'],
 'today':['Today','Oggi','Hoy','Aujourd’hui','Heute'],
 'week':['Week','Settimana','Semana','Semaine','Woche'],
 'all':['All Time','Sempre','Histórico','Tout le temps','Gesamt'],
 'continue':['Continue with','Continua con','Continuar con','Continuer avec','Weiter mit'],
 'apple':['Continue with Apple','Continua con Apple','Continuar con Apple','Continuer avec Apple','Weiter mit Apple'],
 'google':['Continue with Google','Continua con Google','Continuar con Google','Continuer avec Google','Weiter mit Google'],
 'facebook':['Continue with Facebook','Continua con Facebook','Continuar con Facebook','Continuer avec Facebook','Weiter mit Facebook'],
 'phone':['or sign in via phone number','oppure accedi con il numero di telefono','o entra con tu teléfono','ou via ton numéro de téléphone','oder mit Telefonnummer anmelden'],
 'terms':['By continuing, you enter the practice app','Continuando accedi all’app di studio','Al continuar accedes a la app de estudio','En continuant, vous accédez à l’application','Weiter zur Lern-App'],
 'language':['App Language','Lingua app','Idioma de la app','Langue de l’application','App-Sprache'],
 'profile':['Profile','Profilo','Perfil','Profil','Profil'],
 'import':['Import question pack','Importa domande','Importar preguntas','Importer des questions','Fragen importieren'],
 'logout':['Sign out','Esci','Cerrar sesión','Déconnexion','Abmelden'],
 'next':['Next','Avanti','Siguiente','Suivant','Weiter'],
 'finish':['Finish','Termina','Finalizar','Terminer','Beenden'],
 'score':['Score','Punteggio','Puntuación','Score','Punktzahl'],
 'correct':['Correct answer','Risposta corretta','Respuesta correcta','Bonne réponse','Richtige Antwort'],
 'back':['Back to home','Torna alla home','Volver al inicio','Retour à l’accueil','Zur Startseite'],
 'empty':['No completed sessions yet','Nessuna sessione completata','Sin sesiones completadas','Aucune session terminée','Noch keine abgeschlossenen Runden'],
 'local':['Local practice scores only','Solo punteggi locali','Solo resultados locales','Scores locaux uniquement','Nur lokale Ergebnisse'],
 'you':['You','Tu','Tú','Toi','Du'],
 'pending':['Online challenges are not connected yet.','Sfide online non ancora collegate.','Retos en línea aún no conectados.','Défis en ligne non connectés.','Online-Duelle noch nicht verbunden.'],
 'level':['Level','Livello','Nivel','Niveau','Stufe'],
 'packs':['Question packs','Pacchetti domande','Paquetes de preguntas','Lots de questions','Fragenpakete'],
 'error':['Invalid question pack','Pacchetto non valido','Paquete no válido','Lot non valide','Ungültiges Fragenpaket'],
 'questions':['questions','domande','preguntas','questions','Fragen'],
 'saved':['Imported','Importato','Importado','Importé','Importiert'],
 'favorites':['Review incorrect answers','Ripassa gli errori','Repasar errores','Revoir les erreurs','Fehler wiederholen'],
 'none':['No incorrect answers yet','Nessun errore ancora','Aún sin errores','Aucune erreur','Noch keine Fehler'],
};
String xlsxToJson(List<int> bytes){
 final table=xls.Excel.decodeBytes(bytes).tables['Questions'];
 if(table==null||table.rows.length<2)throw const FormatException('Missing Questions sheet');
 String cell(xls.Data? d){final v=d?.value;if(v is xls.FormulaCellValue)throw const FormatException('Formulas not supported');return v==null?'':v is xls.TextCellValue?v.value.toString():v.toString();}
 final headers=table.rows.first.map(cell).toList();
 const required=['question_id','question','option_a','option_b','option_c','option_d','correct_option'];
 if(required.any((k)=>headers.where((h)=>h==k).length!=1))throw const FormatException('Invalid headers');
 final rows=<Map<String,String>>[];
 for(final row in table.rows.skip(1)){
 final values=row.map(cell).toList();
 if(values.every((v)=>v.trim().isEmpty))continue;
 rows.add({for(int i=0;i<headers.length;i++)if(headers[i].isNotEmpty)headers[i]:i<values.length?values[i]:''});
 }
 return jsonEncode({'schema_version':1,'questions':rows});
}
class Q {
 final String id,question,explanation; final List<String> options; final int answer;
 const Q(this.id,this.question,this.options,this.answer,this.explanation);
 factory Q.fromJson(Map<String,dynamic> x){
 final a=['A','B','C','D'].indexOf((x['correct_option']??'').toString().toUpperCase());
 final id=x['question_id']?.toString()??'';
 final question=x['question']?.toString()??'';
 final o=['a','b','c','d'].map((k)=>x['option_$k']?.toString()??'').toList();
 if(a<0||id.trim().isEmpty||question.trim().isEmpty||o.any((v)=>v.trim().isEmpty)||o.toSet().length!=4) throw const FormatException('Invalid question');
 return Q(id,question,o,a,x['explanation']?.toString()??'');
 }
}
const starter=[
 Q('a1','Which bone is located in the thigh?',['Femur','Humerus','Radius','Ulna'],0,'The femur is the thigh bone.'),
 Q('a2','Which anatomical plane divides the body into left and right portions?',['Coronal','Sagittal','Transverse','Oblique'],1,'The sagittal plane separates left and right portions.'),
 Q('a3','Which structure connects the upper limb to the trunk?',['Patella','Tibia','Pectoral girdle','Pelvic girdle'],2,'The pectoral girdle connects the upper limb to the trunk.'),
];
class RadQuizApp extends StatefulWidget {
 const RadQuizApp({super.key});
 @override State<RadQuizApp> createState()=>_RadQuizAppState();
}
class _RadQuizAppState extends State<RadQuizApp>{
 String lang='en';
 bool signed=false;
 int tab=2,period=0;
 List<Q> questions=[...starter],wrong=[];
 List<Map<String,dynamic>> scores=[];
 String? rawPack;
 @override void initState(){super.initState();load();}
 Future<void> load()async{
 final p=await SharedPreferences.getInstance();if(!mounted)return;
 setState((){
 lang=langs.containsKey(p.getString('rad.locale'))?p.getString('rad.locale')!:'en';
 rawPack=p.getString('rad.pack');
 try{if(rawPack!=null)questions=decodePack(rawPack!);}catch(_){}
 try{scores=(jsonDecode(p.getString('rad.scores')??'[]') as List).map((e)=>Map<String,dynamic>.from(e as Map)).toList();}catch(_){}
 final ids=p.getStringList('rad.wrong')??[];wrong=questions.where((q)=>ids.contains(q.id)).toList();
 });
 }
 String t(String key)=>strings[key]?[langs.keys.toList().indexOf(lang)]??key;
 List<Q> decodePack(String raw){
 final d=jsonDecode(raw);final rows=d is List?d:(d as Map)['questions'];
 if(rows is! List||rows.isEmpty)throw const FormatException('Empty pack');
 final qs=rows.map((e)=>Q.fromJson(Map<String,dynamic>.from(e as Map))).toList();
 if(qs.map((q)=>q.id).toSet().length!=qs.length)throw const FormatException('Duplicate ID');
 return qs;
 }
 Future<void> importPack(BuildContext c)async{
 try{
 final f=await FilePicker.platform.pickFiles(type:FileType.custom,allowedExtensions:['json','xlsx'],withData:true);
 if(f==null)return;final Uint8List? bytes=f.files.single.bytes;
 if(bytes==null)throw const FormatException('Missing bytes');
 final raw=f.files.single.extension?.toLowerCase()=='xlsx'?xlsxToJson(bytes):utf8.decode(bytes);final qs=decodePack(raw);final p=await SharedPreferences.getInstance();
 await p.setString('rad.pack',raw);await p.remove('rad.wrong');
 if(!mounted)return;setState((){questions=qs;wrong=[];rawPack=raw;});
 if(c.mounted)ScaffoldMessenger.of(c).showSnackBar(SnackBar(content:Text('${t("saved")}: ${qs.length}')));
 }catch(_){if(c.mounted)ScaffoldMessenger.of(c).showSnackBar(SnackBar(content:Text(t('error'))));}
 }
 Future<void> saveLocale(String v)async{setState(()=>lang=v);final p=await SharedPreferences.getInstance();await p.setString('rad.locale',v);}
 Future<void> start(BuildContext c,bool exam,{List<Q>? subset})async{
 final qs=subset??questions;if(qs.isEmpty){ScaffoldMessenger.of(c).showSnackBar(SnackBar(content:Text(t('none'))));return;}
 final result=await Navigator.of(c).push<Map<String,dynamic>>(MaterialPageRoute(builder:(_)=>QuizScreen(qs:qs,exam:exam,t:t)));
 if(result==null||!mounted)return;
 final missed=result['wrong'] as List<Q>;
 setState((){final attempted=qs.map((q)=>q.id).toSet();wrong=[...wrong.where((q)=>!attempted.contains(q.id)),...missed];scores.add({'score':result['score'],'total':qs.length,'date':DateTime.now().toIso8601String()});});
 final p=await SharedPreferences.getInstance();await p.setString('rad.scores',jsonEncode(scores));await p.setStringList('rad.wrong',wrong.map((q)=>q.id).toList());
 }
 @override Widget build(BuildContext context)=>MaterialApp(title:'RadQuiz',debugShowCheckedModeBanner:false,
 locale:lang=='en'?const Locale('en','US'):Locale(lang),supportedLocales:const [Locale('en','US'),Locale('it'),Locale('es'),Locale('fr'),Locale('de')],
 localizationsDelegates:GlobalMaterialLocalizations.delegates,
 theme:ThemeData(useMaterial3:true,colorScheme:ColorScheme.fromSeed(seedColor:pink),scaffoldBackgroundColor:Colors.white,fontFamily:'Poppins'),
 home:Builder(builder:(c)=>AnnotatedRegion<SystemUiOverlayStyle>(value:SystemUiOverlayStyle(statusBarColor:Colors.transparent,statusBarIconBrightness:signed?Brightness.dark:Brightness.light,systemNavigationBarColor:signed?Colors.white:const Color(0xff5366db),systemNavigationBarIconBrightness:signed?Brightness.dark:Brightness.light,systemStatusBarContrastEnforced:false,systemNavigationBarContrastEnforced:false),child:signed?shell(c):login(c))));
 Widget login(BuildContext c)=>Scaffold(body:Container(decoration:const BoxDecoration(gradient:LinearGradient(begin:Alignment.topCenter,end:Alignment.bottomCenter,colors:[Color(0xff378ff3),Color(0xff467ff0),Color(0xff5870ec)])),child:SafeArea(child:LayoutBuilder(builder:(c,b){
 final h=b.maxHeight<690?690.0:b.maxHeight;
 return SingleChildScrollView(child:SizedBox(height:h,width:b.maxWidth,child:Stack(alignment:Alignment.center,children:[
 Positioned(top:0,left:0,right:0,height:h*(485/844),child:Image.asset('assets/images/radquiz_reference_login_art.webp',fit:BoxFit.fill,filterQuality:FilterQuality.high,excludeFromSemantics:true)),
 Positioned(top:h*.5824,left:26,right:25,child:Column(children:[
 Text(t('continue'),style:const TextStyle(color:Colors.white,fontSize:18,fontWeight:FontWeight.w500)),const SizedBox(height:15),
 auth('apple',Icons.apple,Colors.black),auth('google',Icons.g_mobiledata,Colors.blue),auth('facebook',Icons.facebook,Colors.blue),
 SizedBox(height:32,child:TextButton(onPressed:enter,style:TextButton.styleFrom(padding:EdgeInsets.zero),child:Text(t('phone'),style:const TextStyle(color:Color(0xffe4eeff),fontSize:12)))),
 ])),
 Positioned(bottom:36,left:16,right:16,child:Text(t('terms'),textAlign:TextAlign.center,style:const TextStyle(color:Color(0xffd5e5ff),fontSize:10))),
 ])));
 }))));
 void enter()=>setState(()=>signed=true);
 Widget auth(String key,IconData icon,Color color)=>Padding(padding:const EdgeInsets.only(bottom:14),child:SizedBox(width:double.infinity,height:49,child:FilledButton(onPressed:enter,style:FilledButton.styleFrom(backgroundColor:Colors.white,foregroundColor:Colors.black,shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(15))),child:Row(children:[if(key=='google')const SizedBox(width:23,height:23,child:CustomPaint(painter:GoogleMark()))else Icon(icon,color:color,size:23),Expanded(child:Text(t(key),textAlign:TextAlign.center,style:const TextStyle(fontWeight:FontWeight.w600,fontSize:16))),const SizedBox(width:23)]))));
 Widget shell(BuildContext c)=>Scaffold(body:SafeArea(child:switch(tab){0=>profile(c),1=>packs(c),3=>rank(),4=>favorites(c),_=>home(c)}),bottomNavigationBar:Container(decoration:const BoxDecoration(border:Border(top:BorderSide(color:Color(0xfff1f1f1)))),height:(tab==2?48.0:78.0)+MediaQuery.paddingOf(c).bottom,child:SafeArea(top:false,child:Row(mainAxisAlignment:MainAxisAlignment.spaceAround,children:List.generate(5,(i)=>IconButton(tooltip:t(['profile','packs','play','rank','favorites'][i]),onPressed:()=>setState(()=>tab=i),icon:i==2?Container(width:42,height:42,decoration:const BoxDecoration(shape:BoxShape.circle,gradient:LinearGradient(colors:[Color(0xff9ca6e9),Color(0xfff899aa)])),child:const Icon(Icons.play_arrow_rounded,color:Colors.white)):Icon([Icons.person,Icons.library_books_outlined,Icons.play_arrow,Icons.emoji_events,Icons.favorite][i],color:tab==i?const Color(0xff333333):const Color(0xffc7c7d2))))))));
 Widget home(BuildContext c)=>ListView(padding:const EdgeInsets.fromLTRB(24,57,24,24),children:[
 Row(mainAxisAlignment:MainAxisAlignment.end,children:[roundAction(Icons.favorite,()=>setState(()=>tab=4)),const SizedBox(width:12),roundAction(Icons.person,()=>setState(()=>tab=0))]),const SizedBox(height:10),
 Text(t('play'),style:const TextStyle(color:pink,fontSize:27,fontWeight:FontWeight.w600)),Text(t('subtitle'),style:const TextStyle(color:Colors.grey,fontSize:16)),const SizedBox(height:48),
 level(1,'review',[pink,const Color(0xffef8b67)],Icons.menu_book_rounded,'📚',()=>start(c,false)),
 level(2,'exam',[blue,const Color(0xff00bdeb)],Icons.play_arrow_rounded,'🩻',()=>start(c,true)),
 level(3,'duel',[const Color(0xffa38ad7),const Color(0xfff7b7e7)],Icons.people_alt_outlined,'🏆',()=>showDialog<void>(context:c,builder:(d)=>AlertDialog(title:Text(t('duel')),content:Text(t('pending')),actions:[TextButton(onPressed:()=>Navigator.pop(d),child:Text(MaterialLocalizations.of(d).okButtonLabel))]))),
 ]);
 Widget level(int n,String key,List<Color> colors,IconData icon,String art,VoidCallback onTap)=>Padding(padding:const EdgeInsets.only(bottom:65),child:Stack(clipBehavior:Clip.none,children:[
 Container(decoration:BoxDecoration(gradient:LinearGradient(colors:colors),borderRadius:BorderRadius.circular(25),boxShadow:const [BoxShadow(color:Color(0x32000000),offset:Offset(0,10),blurRadius:15,spreadRadius:-3)]),height:150,width:double.infinity,child:Material(type:MaterialType.transparency,child:InkWell(onTap:onTap,borderRadius:BorderRadius.circular(25),child:Padding(padding:const EdgeInsets.fromLTRB(19,17,19,15),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Container(width:35,height:35,decoration:BoxDecoration(border:Border.all(color:Colors.white54),borderRadius:BorderRadius.circular(12)),child:Icon(icon,color:Colors.white,size:21)),const Spacer(),Text('${t("level")} $n',maxLines:1,style:const TextStyle(color:Colors.white70,fontSize:15,height:1.15)),SizedBox(height:32,width:double.infinity,child:FittedBox(fit:BoxFit.scaleDown,alignment:Alignment.centerLeft,child:Text(t(key),maxLines:1,style:const TextStyle(color:Colors.white,fontSize:24,fontWeight:FontWeight.w600))))]))))),
 Positioned(top:-36,right:19,child:IgnorePointer(child:SizedBox(width:104,height:100,child:CustomPaint(painter:RadCardArt(n)))))]));
 Widget roundAction(IconData icon,VoidCallback onTap)=>InkWell(onTap:onTap,borderRadius:BorderRadius.circular(30),child:Container(width:34,height:34,decoration:BoxDecoration(shape:BoxShape.circle,border:Border.all(color:const Color(0xffededed))),child:Icon(icon,color:const Color(0xff00b7df),size:19)));
 Widget avatar(int index,double size)=>ClipOval(child:SizedBox(width:size,height:size,child:Stack(clipBehavior:Clip.hardEdge,children:[Positioned(left:-(index%4)*size,top:-(index~/4)*size,width:size*4,height:size*2,child:Image.asset('assets/images/radquiz_reference_avatars.jpg',fit:BoxFit.fill,filterQuality:FilterQuality.high))])));
 Widget rank(){
 final now=DateTime.now();final filtered=scores.where((s){final d=DateTime.tryParse(s['date'].toString());return d!=null&&(period==2||(period==0?d.year==now.year&&d.month==now.month&&d.day==now.day:now.difference(d).inDays<7));}).toList();
 final points=filtered.fold<int>(0,(a,s)=>a+(s['score'] as int)*100);
 final factor=[1,3,7][period];
 final sample=[('Sophia',2550*factor,1),('Dylan',2420*factor,0),('Austin',2110*factor,2),('Amelia',1970*factor,4),('Liliana',1965*factor,5),('Thomas',1840*factor,6),('Ariana',1802*factor,7)];
 final user=(t('you'),points,3);
 final standings=[...sample,user]..sort((a,b)=>b.$2.compareTo(a.$2));
 final userRank=standings.indexOf(user)+1;
 return ListView(padding:const EdgeInsets.fromLTRB(24,47,24,14),children:[
 Text(t('rank'),textAlign:TextAlign.center,style:const TextStyle(fontSize:23,fontWeight:FontWeight.w600)),const SizedBox(height:15),
 Row(children:List.generate(3,(i)=>Expanded(child:Padding(padding:const EdgeInsets.symmetric(horizontal:5),child:InkWell(onTap:()=>setState(()=>period=i),borderRadius:BorderRadius.circular(24),child:Container(height:35,alignment:Alignment.center,decoration:BoxDecoration(borderRadius:BorderRadius.circular(24),gradient:period==i?const LinearGradient(colors:[Color(0xfff56d90),Color(0xffff7eae)]):null,border:Border.all(color:period==i?Colors.transparent:const Color(0xffeeeeee),width:1.6)),child:Text(t(['today','week','all'][i]),maxLines:1,style:TextStyle(fontSize:12,fontWeight:FontWeight.w500,color:period==i?Colors.white:Colors.black)))))))),
 const SizedBox(height:22),
 Row(crossAxisAlignment:CrossAxisAlignment.center,mainAxisAlignment:MainAxisAlignment.spaceBetween,children:[podium(2,standings[1],const Color(0xffaaaab0),67),podium(1,standings[0],const Color(0xfff0b900),108),podium(3,standings[2],const Color(0xffad8650),67)]),
 const SizedBox(height:22),
 rankRow(userRank,user,true),
 const SizedBox(height:9),
 ...standings.asMap().entries.where((e)=>e.key>=3&&e.value!=user).map((e)=>Padding(padding:const EdgeInsets.only(bottom:10),child:rankRow(e.key+1,e.value,false))),
 Text(['Practice ranking • sample classmates','Classifica di prova • compagni di esempio','Clasificación de práctica • ejemplos','Classement de pratique • exemples','Übungsrangliste • Beispielprofile'][langs.keys.toList().indexOf(lang)],textAlign:TextAlign.center,style:const TextStyle(color:Colors.grey,fontSize:10)),
 ]);
 }
 Widget rankRow(int n,(String,int,int) entry,bool isYou)=>Container(height:68,padding:const EdgeInsets.symmetric(horizontal:12),decoration:BoxDecoration(color:isYou?Colors.white:mint,borderRadius:BorderRadius.circular(19),border:isYou?Border.all(color:const Color(0xffededed),width:2):null),child:Row(children:[SizedBox(width:23,child:Column(mainAxisAlignment:MainAxisAlignment.center,children:[Text('$n',style:const TextStyle(fontSize:13,fontWeight:FontWeight.w600)),Icon(n.isEven?Icons.arrow_drop_down:Icons.arrow_drop_up,color:n.isEven?const Color(0xffee8e72):const Color(0xffedc413),size:21)])),const SizedBox(width:9),avatar(entry.$3,46),const SizedBox(width:12),Expanded(child:Text(entry.$1,maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(fontSize:13,fontWeight:FontWeight.w500))),Container(width:66,height:26,alignment:Alignment.center,decoration:BoxDecoration(color:const Color(0xffd8e4e3),borderRadius:BorderRadius.circular(20)),child:Text('${entry.$2}',style:const TextStyle(fontSize:12)))]));
 Widget podium(int n,(String,int,int) entry,Color color,double size)=>Column(mainAxisSize:MainAxisSize.min,children:[
 if(n==1)const SizedBox(width:32,height:30,child:CustomPaint(painter:RankCrown()))else const SizedBox(height:30),
 Stack(alignment:Alignment.bottomCenter,clipBehavior:Clip.none,children:[Container(width:size+8,height:size+8,padding:const EdgeInsets.all(4),decoration:BoxDecoration(shape:BoxShape.circle,border:Border.all(color:color,width:3)),child:avatar(entry.$3,size)),Positioned(bottom:-11,child:Container(width:31,height:31,alignment:Alignment.center,decoration:BoxDecoration(shape:BoxShape.circle,gradient:LinearGradient(begin:Alignment.topLeft,end:Alignment.bottomRight,colors:[color.withValues(alpha:.66),color])),child:Text('$n',style:const TextStyle(color:Colors.white,fontSize:14,fontWeight:FontWeight.w600))))]),
 const SizedBox(height:18),Text(entry.$1,style:const TextStyle(fontSize:12,fontWeight:FontWeight.w600))]);
 Widget profile(BuildContext c)=>ListView(padding:const EdgeInsets.all(24),children:[Text(t('profile'),style:const TextStyle(fontSize:24,fontWeight:FontWeight.bold)),const SizedBox(height:20),ListTile(title:Text(t('language')),leading:const Icon(Icons.language),trailing:DropdownButton<String>(value:lang,items:langs.entries.map((e)=>DropdownMenuItem(value:e.key,child:Text(e.value))).toList(),onChanged:(v){if(v!=null)saveLocale(v);})),ListTile(leading:const Icon(Icons.logout),title:Text(t('logout')),onTap:()=>setState((){signed=false;tab=2;}))]);
 Widget packs(BuildContext c)=>ListView(padding:const EdgeInsets.all(24),children:[Text(t('packs'),style:const TextStyle(fontSize:24,fontWeight:FontWeight.bold)),ListTile(title:Text('${questions.length} ${t("questions")}'),leading:const Icon(Icons.library_books)),FilledButton.icon(onPressed:()=>importPack(c),icon:const Icon(Icons.upload_file),label:Text('${t("import")} (JSON / XLSX)'))]);
 Widget favorites(BuildContext c)=>ListView(padding:const EdgeInsets.all(24),children:[Text(t('favorites'),style:const TextStyle(fontSize:24,fontWeight:FontWeight.bold)),if(wrong.isEmpty)Text(t('none'))else ...wrong.map((q)=>ListTile(title:Text(q.question))),if(wrong.isNotEmpty)FilledButton(onPressed:()=>start(c,false,subset:List.of(wrong)),child:Text(t('review')))]);
}
class QuizScreen extends StatefulWidget{
 final List<Q> qs;final bool exam;final String Function(String) t;
 const QuizScreen({super.key,required this.qs,required this.exam,required this.t});
 @override State<QuizScreen> createState()=>_QuizScreenState();
}
class _QuizScreenState extends State<QuizScreen>{
 int index=0;bool finished=false;final answers=<int,int>{};
 String t(String k)=>widget.t(k);
 @override Widget build(BuildContext context){
 final q=widget.qs[index];final selected=answers[index];final score=answers.entries.where((e)=>widget.qs[e.key].answer==e.value).length;
 return Scaffold(backgroundColor:finished?Colors.white:const Color(0xff5366de),appBar:AppBar(backgroundColor:finished?Colors.white:const Color(0xff388fe8),foregroundColor:finished?Colors.black:Colors.white,title:Text(t(widget.exam?'exam':'review'))),body:DecoratedBox(decoration:BoxDecoration(gradient:finished?null:const LinearGradient(begin:Alignment.topCenter,end:Alignment.bottomCenter,colors:[Color(0xff388fe8),Color(0xff5863d8)])),child:SafeArea(child:Padding(padding:const EdgeInsets.all(24),child:finished?ListView(children:[Text('${t("score")}: $score / ${widget.qs.length}',style:const TextStyle(fontSize:28,fontWeight:FontWeight.bold)),...widget.qs.asMap().entries.map((e)=>ListTile(title:Text(e.value.question),subtitle:Text('${t("correct")}: ${e.value.options[e.value.answer]}\n${e.value.explanation}'),leading:Icon(answers[e.key]==e.value.answer?Icons.check_circle:Icons.cancel,color:answers[e.key]==e.value.answer?Colors.green:Colors.red))),FilledButton(onPressed:()=>Navigator.pop(context,{'score':score,'wrong':widget.qs.asMap().entries.where((e)=>answers[e.key]!=e.value.answer).map((e)=>e.value).toList()}),child:Text(t('back')))]):ListView(children:[LinearProgressIndicator(value:(index+1)/widget.qs.length),const SizedBox(height:20),Text('${index+1} / ${widget.qs.length}',style:const TextStyle(color:Colors.white70,fontSize:14)),const SizedBox(height:12),Text(q.question,style:const TextStyle(color:Colors.white,fontSize:24,fontWeight:FontWeight.w600)),const SizedBox(height:20),...List.generate(4,(i)=>Padding(padding:const EdgeInsets.only(bottom:12),child:OutlinedButton(onPressed:!widget.exam&&selected!=null?null:()=>setState(()=>answers[index]=i),style:OutlinedButton.styleFrom(backgroundColor:!widget.exam&&selected!=null&&i==q.answer?const Color(0xffd5c51b):selected==i?(!widget.exam?Colors.red.shade100:Colors.blue.shade100):Colors.white,disabledBackgroundColor:!widget.exam&&selected!=null&&i==q.answer?const Color(0xffd5c51b):Colors.white,foregroundColor:blue,disabledForegroundColor:blue,side:BorderSide.none,shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(13)),padding:const EdgeInsets.all(18)),child:Text(q.options[i])))),if(!widget.exam&&selected!=null)Text(q.explanation,style:const TextStyle(color:Colors.white)),const SizedBox(height:18),FilledButton(onPressed:selected==null?null:()=>setState((){if(index==widget.qs.length-1){finished=true;}else{index++;}}),style:FilledButton.styleFrom(backgroundColor:Colors.white,foregroundColor:blue,disabledBackgroundColor:Colors.white38),child:Text(t(index==widget.qs.length-1?'finish':'next')))])))));
 }
}

class RadCardArt extends CustomPainter {
 final int kind;
 RadCardArt(this.kind);
 @override void paint(Canvas canvas, Size size) {
  canvas.save();canvas.scale(size.width/86,size.height/83);
  final shadow=Paint()..color=const Color(0x33000000)..maskFilter=const MaskFilter.blur(BlurStyle.normal,4);
  canvas.drawOval(const Rect.fromLTWH(8,67,70,10),shadow);
  void box(Rect rect, Color a,Color b,double radius){
   canvas.drawRRect(RRect.fromRectAndRadius(rect,Radius.circular(radius)),Paint()..shader=LinearGradient(begin:Alignment.topLeft,end:Alignment.bottomRight,colors:[a,b]).createShader(rect));
  }
  if(kind==1){
   for(int i=0;i<3;i++){
    canvas.save();canvas.translate(42,59-i*17.0);canvas.rotate(i.isEven?-.10:.12);
    final col=[const Color(0xff16c6df),const Color(0xffffb72b),const Color(0xfff45a91)][i];
    box(const Rect.fromLTWH(-30,-9,60,19),col,const Color(0xff263c7a),4);
    box(const Rect.fromLTWH(-25,-5,49,10),const Color(0xfffffff0),const Color(0xffded8cb),2);
    canvas.drawLine(const Offset(-20,-1),const Offset(20,-1),Paint()..color=const Color(0xffc2b9ae)..strokeWidth=1);
    canvas.restore();
   }
  } else if(kind==2){
   canvas.save();canvas.translate(43,38);canvas.rotate(.15);
   box(const Rect.fromLTWH(-28,-33,56,66),const Color(0xffb7e5ff),const Color(0xff29438a),7);
   box(const Rect.fromLTWH(-23,-28,46,56),const Color(0xff314978),const Color(0xff12203a),4);
   final bone=Paint()..color=const Color(0xffd7efff)..strokeWidth=3.0..strokeCap=StrokeCap.round;
   canvas.drawLine(const Offset(0,-20),const Offset(0,21),bone);
   for(int i=0;i<5;i++){
    double y=-17+i*7.0;
    for(final d in [-1,1]){final path=Path()..moveTo(0,y)..quadraticBezierTo(16.0*d,y-7,18.0*d,y+1)..quadraticBezierTo(17.0*d,y+6,3.0*d,y+7);canvas.drawPath(path,Paint()..color=const Color(0xffb2ddfb)..style=PaintingStyle.stroke..strokeWidth=2);}
   }canvas.restore();
  } else {
   final gold=Paint()..shader=const LinearGradient(colors:[Color(0xfffff193),Color(0xfff1a111)]).createShader(const Rect.fromLTWH(10,8,66,65));
   for(final d in [-1,1]){
    final p=Path()..moveTo(43+20.0*d,18)..cubicTo(43+41.0*d,13,43+37.0*d,43,43+12.0*d,43);
    canvas.drawPath(p,Paint()..color=const Color(0xffe6a51a)..style=PaintingStyle.stroke..strokeWidth=7);
   }
   final cup=Path()..moveTo(18,10)..lineTo(68,10)..lineTo(64,31)..quadraticBezierTo(60,49,47,50)..lineTo(47,64)..lineTo(61,67)..lineTo(61,73)..lineTo(25,73)..lineTo(25,67)..lineTo(39,64)..lineTo(39,50)..quadraticBezierTo(25,49,22,31)..close();
   canvas.drawPath(cup,gold);canvas.drawCircle(const Offset(43,28),10,Paint()..color=const Color(0xffffe485));canvas.drawCircle(const Offset(43,28),5,Paint()..color=const Color(0xfff3b326));
  }
  canvas.restore();
 }
 @override bool shouldRepaint(covariant RadCardArt oldDelegate)=>oldDelegate.kind!=kind;
}

class GoogleMark extends CustomPainter {
 const GoogleMark();
 @override void paint(Canvas canvas, Size size){
 final c=Offset(size.width/2,size.height/2),r=size.width*.30;
 final rect=Rect.fromCircle(center:c,radius:r);
 final p=Paint()..style=PaintingStyle.stroke..strokeWidth=size.width*.16..strokeCap=StrokeCap.butt;
 const colors=[Color(0xff4285f4),Color(0xff34a853),Color(0xfffbbc05),Color(0xffea4335)];
 const starts=[-.1,.77,2.38,3.55], sweeps=[.9,1.63,1.2,2.02];
 for(int i=0;i<4;i++){p.color=colors[i];canvas.drawArc(rect,starts[i],sweeps[i],false,p);}
 p.color=colors[0];canvas.drawLine(c,Offset(c.dx+r,c.dy),p);
 }
 @override bool shouldRepaint(covariant GoogleMark oldDelegate)=>false;
}

class RankCrown extends CustomPainter {
 const RankCrown();
 @override void paint(Canvas canvas, Size size){
 final w=size.width,h=size.height;
 final path=Path()..moveTo(w*.1,h*.28)..lineTo(w*.34,h*.51)..lineTo(w*.5,h*.12)..lineTo(w*.67,h*.51)..lineTo(w*.9,h*.28)..lineTo(w*.78,h*.78)..lineTo(w*.22,h*.78)..close();
 canvas.drawPath(path,Paint()..color=const Color(0xffa5ca41));
 canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(w*.22,h*.82,w*.56,h*.08),const Radius.circular(2)),Paint()..color=const Color(0xff87a92f));
 }
 @override bool shouldRepaint(covariant RankCrown oldDelegate)=>false;
}
