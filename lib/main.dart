import 'dart:async';
import 'radiology_online.dart';
import 'radiology_study_cloud.dart';
import 'radiology_invites.dart';
import 'radiology_auth.dart';
import 'radiology_theme.dart';
import 'radiology_choice.dart';
import 'radiology_avatar.dart';
import 'package:app_links/app_links.dart';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:file_picker/file_picker.dart';
import 'package:excel/excel.dart' as xls;
import 'package:share_plus/share_plus.dart';
part 'radiology_question_bank.dart';
part 'radiology_collections.dart';
part 'radiology_stats_widgets.dart';
part 'radiology_sample_classroom.dart';

void main() => runApp(const RadQuizApp(enableLinks:true));
const pink=Color(0xffef6391);
const blue=Color(0xff5264df);
const mint=Color(0xffeef4ff);
const langs={'en':'🇺🇸 English (US)','it':'🇮🇹 Italiano','es':'🇪🇸 Español','fr':'🇫🇷 Français','de':'🇩🇪 Deutsch'};
const strings=<String,List<String>>{
 'play':["Let's Play","Giochiamo","¡A jugar!","Jouons !","Los geht’s!"],
 'subtitle':['Be the first!','Arriva primo!','¡Sé el primero!','Sois le premier !','Sei der Erste!'],
 'review':['Review mode','Ripasso','Repaso','Révision','Wiederholung'],
 'exam':['Exam practice','Simulazione esame','Simulacro','Examen blanc','Probeprüfung'],
 'duel':['Competitive','Competizione','Competición','Compétition','Wettbewerb'],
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
 'library':['Saved questions','Domande salvate','Preguntas guardadas','Questions enregistrées','Gespeicherte Fragen'],
 'save':['Save question','Salva domanda','Guardar pregunta','Enregistrer la question','Frage speichern'],
 'unsave':['Remove saved question','Rimuovi domanda salvata','Quitar pregunta guardada','Retirer la question','Frage entfernen'],
 'nosaved':['No saved questions yet','Nessuna domanda salvata','Sin preguntas guardadas','Aucune question enregistrée','Keine gespeicherten Fragen'],
 'mistakes':['Incorrect answers','Risposte sbagliate','Respuestas incorrectas','Réponses incorrectes','Falsche Antworten'],
 'practice':['Start quiz','Inizia quiz','Iniciar quiz','Commencer','Quiz starten'],
 'setup':['Quiz settings','Impostazioni quiz','Ajustes del quiz','Réglages du quiz','Quiz-Einstellungen'],
 'timed':['Time limit','Limite di tempo','Límite de tiempo','Limite de temps','Zeitlimit'],
 'perquestion':['Seconds per question','Secondi per domanda','Segundos por pregunta','Secondes par question','Sekunden pro Frage'],
 'count':['Number of questions','Numero di domande','Número de preguntas','Nombre de questions','Anzahl der Fragen'],
 'allquestions':['All questions','Tutte le domande','Todas las preguntas','Toutes les questions','Alle Fragen'],
 'reviewdesc':['Learn at your pace. Get the correct answer and explanation after each response.','Studia al tuo ritmo. Soluzioni e spiegazioni dopo ogni risposta.','Estudia a tu ritmo con soluciones inmediatas.','Apprenez à votre rythme avec correction immédiate.','Lerne in deinem Tempo mit sofortiger Erklärung.'],
 'examdesc':['Practice for your final exam. Answers and explanations appear only after submission.','Simula l’esame finale. Soluzioni e spiegazioni solo alla consegna.','Simula el examen. Soluciones solo al finalizar.','Simulez l’examen. Corrections uniquement à la fin.','Simuliere die Prüfung. Lösungen erst am Ende.'],
 'dueldesc':['Two classmates, one device. Same questions and time limit. Most correct answers wins; fastest time breaks ties.','Due compagni, un dispositivo. Stesse domande e tempo. Vince chi risponde meglio, a parità chi è più veloce.','Dos compañeros, un dispositivo. Gana quien acierte más; desempata el tiempo.','Deux étudiants, un appareil. Le score prime, puis le temps.','Zwei Lernende, ein Gerät. Richtige Antworten entscheiden, dann die Zeit.'],
 'competitive':['Competitive','Competizione','Competición','Compétition','Wettbewerb'],
 'mode':['Mode','Modalità','Modo','Mode','Modus'],
 'skip':['Skip question','Salta domanda','Saltar pregunta','Passer la question','Frage überspringen'],
 'timeout':['Time is up','Tempo scaduto','Tiempo agotado','Temps écoulé','Zeit abgelaufen'],
 'results':['Quiz results','Risultati quiz','Resultados','Résultats','Quiz-Ergebnis'],
 'player1':['Player 1','Giocatore 1','Jugador 1','Joueur 1','Spieler 1'],
 'player2':['Player 2','Giocatore 2','Jugador 2','Joueur 2','Spieler 2'],
 'handoff':['Pass the phone to Player 2','Passa il telefono al giocatore 2','Pasa el teléfono al jugador 2','Passez le téléphone au joueur 2','Gib das Gerät an Spieler 2'],
 'ready':['Ready to play','Pronto a giocare','Listo para jugar','Prêt à jouer','Spielbereit'],
 'winner':['Winner','Vincitore','Ganador','Vainqueur','Gewinner'],
 'tie':['Tie','Pareggio','Empate','Égalité','Unentschieden'],
 'elapsed':['Time','Tempo','Tiempo','Temps','Zeit'],
 'youranswer':['Your answer','La tua risposta','Tu respuesta','Votre réponse','Deine Antwort'],
 'unanswered':['Unanswered','Non risposta','Sin respuesta','Sans réponse','Unbeantwortet'],
 'history':['Practice history','Storico sessioni','Historial','Historique','Verlauf'],
 'create':['Create question','Crea domanda','Crear pregunta','Créer une question','Frage erstellen'],
 'question':['Question','Domanda','Pregunta','Question','Frage'],
 'option':['Option','Opzione','Opción','Option','Option'],
 'explanation':['Explanation','Spiegazione','Explicación','Explication','Erklärung'],
 'add':['Add to question bank','Aggiungi al database','Añadir al banco','Ajouter à la banque','Zur Sammlung hinzufügen'],
 'invalid':['Complete all fields with distinct answers.','Compila i campi con risposte distinte.','Completa los campos con respuestas distintas.','Complétez les champs avec des réponses distinctes.','Fülle alle Felder mit unterschiedlichen Antworten aus.'],
 'cancel':['Cancel','Annulla','Cancelar','Annuler','Abbrechen'],
 'stats':['Statistics','Statistiche','Estadísticas','Statistiques','Statistik'],
 'cloud':['Online account and backup','Account online e backup','Cuenta y copia de seguridad','Compte et sauvegarde','Online-Konto und Sicherung'],
 'categoryStats':['By topic','Per argomento','Por tema','Par thème','Nach Thema'],
 'due':['Review due','Ripasso in scadenza','Repaso pendiente','Révision due','Fällige Wiederholung'],
 'weak':['Most missed','Più sbagliate','Más falladas','Les plus ratées','Häufigste Fehler'],
 'accuracy':['Accuracy','Accuratezza','Precisión','Précision','Genauigkeit'],
 'attempts':['Attempts','Tentativi','Intentos','Tentatives','Versuche'],
 'errors':['Errors','Errori','Errores','Erreurs','Fehler'],
 'retained':['Retained','Consolidate','Retenidas','Retenues','Gefestigt'],
 'new':['New','Nuove','Nuevas','Nouvelles','Neu'],
 'learning':['Learning','Da imparare','Aprendiendo','Apprentissage','Lernen'],
 'developing':['Developing','In sviluppo','En desarrollo','En cours','Entwicklung'],
 'consolidating':['Consolidating','Consolidamento','Consolidando','Consolidation','Festigung'],
 'online':['Online challenge','Sfida online','Reto en línea','Défi en ligne','Online-Duell'],
 'smart':['Smart review','Ripasso intelligente','Repaso inteligente','Révision intelligente','Intelligente Wiederholung'],
 'onlinepending':['Local competition only. Online classmates and invite links are not connected.','Competizione locale. Sfide online e inviti non collegati.','Competición local. Sin invitaciones en línea.','Compétition locale. Invitations en ligne indisponibles.','Lokaler Wettbewerb. Online-Einladungen nicht verbunden.'],
};
String xlsxToJson(List<int> bytes){
 final table=xls.Excel.decodeBytes(bytes).tables['Questions'];
 if(table==null||table.rows.length<2)throw const FormatException('Missing Questions sheet');
 String cell(xls.Data? d){final v=d?.value;if(v is xls.FormulaCellValue)throw const FormatException('Formulas not supported');return v==null?'':v is xls.TextCellValue?v.value.toString():v.toString();}
 final headers=table.rows.first.map(cell).toList();
 const required=['question_id','question','option_a','option_b','correct_option'];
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
 final String id,question,explanation,category; final List<String> options; final int answer;
 String get bookmarkKey=>jsonEncode([id,question,options,answer]);
 Map<String,dynamic> toJson()=>{'question_id':id,'question':question,'option_a':options[0],'option_b':options[1],if(options.length>2)'option_c':options[2],if(options.length>3)'option_d':options[3],'correct_option':['A','B','C','D'][answer],'explanation':explanation,'category':category};
 const Q(this.id,this.question,this.options,this.answer,this.explanation,{this.category='General'});
 factory Q.fromJson(Map<String,dynamic> x){
 final a=['A','B','C','D'].indexOf((x['correct_option']??'').toString().toUpperCase());
 final id=x['question_id']?.toString()??'';
 final question=x['question']?.toString()??'';
 final o=['a','b','c','d'].map((k)=>x['option_$k']?.toString().trim()??'').toList();
 while(o.isNotEmpty&&o.last.isEmpty){o.removeLast();}
 if(a<0||a>=o.length||o.length<2||o.length>4||id.trim().isEmpty||question.trim().isEmpty||o.any((v)=>v.isEmpty)||o.map((v)=>v.toLowerCase()).toSet().length!=o.length) throw const FormatException('Invalid question');
 return Q(id,question,o,a,x['explanation']?.toString()??'',category:x['category']?.toString().trim().isNotEmpty==true?x['category'].toString():'General');
 }
}
const starter=[
 Q('a1','Which bone is located in the thigh?',['Femur','Humerus','Radius','Ulna'],0,'The femur is the thigh bone.'),
 Q('a2','Which anatomical plane divides the body into left and right portions?',['Coronal','Sagittal','Transverse','Oblique'],1,'The sagittal plane separates left and right portions.'),
 Q('a3','Which structure connects the upper limb to the trunk?',['Patella','Tibia','Pectoral girdle','Pelvic girdle'],2,'The pectoral girdle connects the upper limb to the trunk.'),
];
class RadQuizApp extends StatefulWidget {
 final bool enableLinks;
 const RadQuizApp({super.key,this.enableLinks=false});
 @override State<RadQuizApp> createState()=>_RadQuizAppState();
}
class _RadQuizAppState extends State<RadQuizApp>{
 String lang='en';
 bool signed=false;
 final cloud=StudyCloud();String? studyOwner;String cloudStatus='On this device';Map<String,dynamic>? classroom;Timer? syncDebounce;bool switchingStudy=false;
 int tab=2,period=0;
 List<Q> questions=[...defaultQuestions],wrong=[],bookmarks=[];
 List<StudyQuiz> collections=[];int questionPage=0,libraryPage=0;
 int libraryTab=0;
 Map<String,Recall> recall={};
 final navKey=GlobalKey<NavigatorState>();StreamSubscription<Uri>? links;String? lastLink;
 List<Map<String,dynamic>> scores=[];
 String? rawPack;
 @override void initState(){super.initState();load();if(widget.enableLinks){links=AppLinks().uriLinkStream.listen((uri){if(parseInviteCode(uri.toString())!=null&&uri.toString()!=lastLink){lastLink=uri.toString();WidgetsBinding.instance.addPostFrameCallback((_) {if(mounted)navKey.currentState?.push<void>(MaterialPageRoute(builder:(_)=>onlineScreen(initialInvite:uri.toString())));});}},onError:(_){ });}}
 @override void dispose(){links?.cancel();syncDebounce?.cancel();cloud.close();super.dispose();}
 Future<void> load()async{
 final p=await SharedPreferences.getInstance();if(!mounted)return;
 setState((){
 lang=langs.containsKey(p.getString('rad.locale'))?p.getString('rad.locale')!:'en';
 rawPack=p.getString('rad.pack');
 try{if(rawPack!=null){final old=decodePack(rawPack!);final ids=old.map((q)=>q.id).toSet();questions=[...old,...defaultQuestions.where((q)=>!ids.contains(q.id))];}}catch(_){}
 try{scores=(jsonDecode(p.getString('rad.scores')??'[]') as List).map((e)=>Map<String,dynamic>.from(e as Map)).toList();}catch(_){}
 try{final rows=jsonDecode(p.getString('rad.recall')??'{}') as Map;recall=rows.map((k,v)=>MapEntry(k.toString(),Recall.fromJson(Map<String,dynamic>.from(v as Map))));}catch(_){}
 try{collections=(jsonDecode(p.getString('rad.quizzes')??'[]') as List).map((v)=>StudyQuiz.fromJson(Map<String,dynamic>.from(v as Map))).toList();}catch(_){}
 final ids=p.getStringList('rad.wrong')??[];wrong=questions.where((q)=>ids.contains(q.id)).toList();
 try{final rows=jsonDecode(p.getString('rad.bookmarks')??'[]') as List;bookmarks=rows.map((e)=>Q.fromJson(Map<String,dynamic>.from(e as Map))).toList();}catch(_){}
 });
 if(widget.enableLinks)unawaited(loadCloudCatalogue());
 }
 String t(String key)=>strings[key]?[langs.keys.toList().indexOf(lang)]??key;
 List<Q> decodePack(String raw){
 final d=jsonDecode(raw);final rows=d is List?d:(d as Map)['questions'];
 if(rows is! List||rows.isEmpty)throw const FormatException('Empty pack');
 final qs=rows.map((e)=>Q.fromJson(Map<String,dynamic>.from(e as Map))).toList();
 if(qs.map((q)=>q.id).toSet().length!=qs.length)throw const FormatException('Duplicate ID');
 return qs;
 }
 Future<void> loadCloudCatalogue()async{
 try{final remote=await cloud.publicRead('radiology_trivia_catalogue');final sample=await cloud.publicRead('radiology_trivia_sample_classroom');if(!mounted)return;final bank=decodePack(jsonEncode(remote));setState((){questions=mergeQuestions(bank,questions);classroom=sample;});}catch(_){/* Offline bank is bundled; never claim cloud loaded. */}
 }
 String localKey(String key)=>studyOwner==null?key:'rad.account.$studyOwner.$key';
 Map<String,dynamic> emptyStudy()=>{'schema_version':1,'questions':defaultQuestions.map((q)=>q.toJson()).toList(),'bookmarks':[],'wrong':[],'scores':[],'recall':{},'quizzes':[]};
 Future<void> saveScopedSnapshot()async{
 final owner=studyOwner;if(owner==null)return;final p=await SharedPreferences.getInstance();await p.setString('rad.account.$owner.snapshot',jsonEncode(exportProgress()));
 }
 Future<void> setStudyAccount(String? owner,String? token)async{
 if(owner==studyOwner&&owner!=null){cloud.token=token;await flushStudy();return;}
 syncDebounce?.cancel();switchingStudy=true;
 try{
 final p=await SharedPreferences.getInstance();
 if(studyOwner==null){await p.setString('rad.guest.snapshot',jsonEncode(exportProgress()));}else{await saveScopedSnapshot();await flushStudy();}
 if(owner==null){cloud.reset();studyOwner=null;final raw=p.getString('rad.guest.snapshot');await restoreProgress(raw==null?emptyStudy():Map<String,dynamic>.from(jsonDecode(raw) as Map));if(mounted)setState(()=>cloudStatus='On this device');return;}
 final state=await cloud.connect(owner,token!);
 studyOwner=owner;
 final cached=p.getString('rad.account.$owner.snapshot');
 final pending=p.getBool('rad.account.$owner.pending')??false;
 final savedRevision=p.getInt('rad.account.$owner.revision')??0;
 if(pending&&cached!=null){await restoreProgress(Map<String,dynamic>.from(jsonDecode(cached) as Map));if(savedRevision!=cloud.revision){cloud.conflict=true;if(mounted)setState(()=>cloudStatus='Cloud conflict — local copy kept');}else{await flushStudy();}}else{
 await restoreProgress(state==null?(cached==null?emptyStudy():Map<String,dynamic>.from(jsonDecode(cached) as Map)):state);
 await p.setInt('rad.account.$owner.revision',cloud.revision);await p.setBool('rad.account.$owner.pending',false);
 if(mounted)setState(()=>cloudStatus='Synced with Supabase');
 if(state==null)await flushStudy();
 }
 }finally{switchingStudy=false;}
 }
 void queueStudy(){
 if(studyOwner==null||switchingStudy)return;
 final owner=studyOwner!;
 unawaited(cachePending(owner));
 syncDebounce?.cancel();
 if(mounted)setState(()=>cloudStatus='Saving study progress…');
 syncDebounce=Timer(const Duration(milliseconds:700),()=>unawaited(flushStudy()));
 }
 Future<void> cachePending(String owner)async{if(owner!=studyOwner)return;final snapshot=jsonEncode(exportProgress());final p=await SharedPreferences.getInstance();await p.setString('rad.account.$owner.snapshot',snapshot);await p.setBool('rad.account.$owner.pending',true);}
 Future<void> flushStudy()async{
 final owner=studyOwner;if(owner==null||cloud.conflict)return;
 final payload=exportProgress();final encoded=jsonEncode(payload);
 try{
 await cachePending(owner);
 await cloud.save(owner,payload);
 if(owner!=studyOwner)return;
 final p=await SharedPreferences.getInstance();await p.setInt('rad.account.$owner.revision',cloud.revision);
 final changed=jsonEncode(exportProgress())!=encoded;await p.setBool('rad.account.$owner.pending',changed);
 if(mounted)setState(()=>cloudStatus=changed?'Saving study progress…':'Synced with Supabase');
 if(changed&&!switchingStudy)queueStudy();
 }catch(_){if(mounted)setState(()=>cloudStatus=cloud.conflict?'Cloud conflict — local copy kept':'Offline — progress saved on device');}
 }
 Future<void> importPack(BuildContext c)async{
 try{
 final f=await FilePicker.platform.pickFiles(type:FileType.custom,allowedExtensions:['json','xlsx'],withData:true);
 if(f==null)return;final Uint8List? bytes=f.files.single.bytes;
 if(bytes==null)throw const FormatException('Missing bytes');
 final raw=f.files.single.extension?.toLowerCase()=='xlsx'?xlsxToJson(bytes):utf8.decode(bytes);final qs=decodePack(raw);final decoded=jsonDecode(raw);if(decoded is Map&&decoded['quiz_title'] is String){await saveCollection(StudyQuiz.fromJson(Map<String,dynamic>.from(decoded)));if(c.mounted)ScaffoldMessenger.of(c).showSnackBar(const SnackBar(content:Text('Quiz imported')));return;}final p=await SharedPreferences.getInstance();final merged=mergeQuestions(questions,qs);final mergedRaw=jsonEncode({'schema_version':1,'questions':merged.map((v)=>v.toJson()).toList()});
 await p.setString(localKey('rad.pack'),mergedRaw);
 if(!mounted)return;setState((){questions=merged;rawPack=mergedRaw;questionPage=0;});
 queueStudy();if(c.mounted)ScaffoldMessenger.of(c).showSnackBar(SnackBar(content:Text('${t("saved")}: ${qs.length}')));
 }catch(_){if(c.mounted)ScaffoldMessenger.of(c).showSnackBar(SnackBar(content:Text(t('error'))));}
 }
 Future<void> saveLocale(String v)async{setState(()=>lang=v);final p=await SharedPreferences.getInstance();await p.setString('rad.locale',v);}
 bool isSaved(Q q)=>bookmarks.any((v)=>v.bookmarkKey==q.bookmarkKey);
 Future<void> toggleSave(Q q)async{
 setState((){if(isSaved(q)){bookmarks.removeWhere((v)=>v.bookmarkKey==q.bookmarkKey);}else{bookmarks.add(q);}});
 final p=await SharedPreferences.getInstance();await p.setString(localKey('rad.bookmarks'),jsonEncode(bookmarks.map((v)=>v.toJson()).toList()));queueStudy();
 }
 List<Q> get missedQuestions=>questions.where((q)=>(recall[q.bookmarkKey]?.errors??0)>0||wrong.any((w)=>w.bookmarkKey==q.bookmarkKey)).toList()..sort((a,b)=>(recall[b.bookmarkKey]?.errors??0).compareTo(recall[a.bookmarkKey]?.errors??0));
 List<Q> get dueQuestions=>questions.where((q){final v=recall[q.bookmarkKey];return v!=null&&!v.due.isAfter(DateTime.now());}).toList()..sort((a,b)=>recall[a.bookmarkKey]!.due.compareTo(recall[b.bookmarkKey]!.due));
 Map<String,dynamic> exportProgress()=>{'schema_version':1,'questions':questions.map((q)=>q.toJson()).toList(),'bookmarks':bookmarks.map((q)=>q.toJson()).toList(),'wrong':wrong.map((q)=>q.id).toList(),'scores':scores,'recall':recall.map((k,v)=>MapEntry(k,v.toJson())),'quizzes':collections.map((v)=>v.toJson()).toList()};
 Future<void> restoreProgress(Map<String,dynamic> v)async{
 if(v['schema_version']!=1)throw const FormatException('Unknown backup format');
 final pack=jsonEncode({'schema_version':1,'questions':v['questions']});final qs=decodePack(pack);
 final saved=(v['bookmarks'] as List).map((e)=>Q.fromJson(Map<String,dynamic>.from(e as Map))).toList();
 final bad=(v['wrong'] as List).cast<String>();
 final histories=(v['scores'] as List).map((e)=>Map<String,dynamic>.from(e as Map)).toList();
 for(final h in histories){if(h['score'] is! int||h['total'] is! int||h['date'] is! String||DateTime.tryParse(h['date'])==null||h['score']<0||h['score']>h['total'])throw const FormatException('Invalid score history');}
 final restoredQuizzes=(v['quizzes'] as List? ?? []).map((e)=>StudyQuiz.fromJson(Map<String,dynamic>.from(e as Map))).toList();
 final progress=(v['recall'] as Map).map((k,e)=>MapEntry(k.toString(),Recall.fromJson(Map<String,dynamic>.from(e as Map))));
 for(final entry in progress.values){if(entry.attempts<0||entry.errors<0||entry.errors>entry.attempts||entry.stage<0||entry.stage>5)throw const FormatException('Invalid review history');}
 final p=await SharedPreferences.getInstance();await p.setString(localKey('rad.quizzes'),jsonEncode(restoredQuizzes.map((v)=>v.toJson()).toList()));await p.setString(localKey('rad.pack'),pack);await p.setString(localKey('rad.bookmarks'),jsonEncode(saved.map((q)=>q.toJson()).toList()));await p.setStringList(localKey('rad.wrong'),bad);await p.setString(localKey('rad.scores'),jsonEncode(histories));await p.setString(localKey('rad.recall'),jsonEncode(progress.map((k,e)=>MapEntry(k,e.toJson()))));
 if(mounted)setState((){questions=mergeQuestions(qs,defaultQuestions);collections=restoredQuizzes;rawPack=pack;bookmarks=saved;wrong=qs.where((q)=>bad.contains(q.id)).toList();scores=histories;recall=progress;});
 }
 OnlineScreen onlineScreen({String? initialInvite,StudyQuiz? quiz,bool accountOnly=false})=>OnlineScreen(questions:(quiz?.questions??questions).map((q)=>q.toJson()).toList(),t:t,initialInvite:initialInvite,initialTitle:quiz?.title,accountOnly:accountOnly,exportProgress:exportProgress,restoreProgress:restoreProgress,onStudyAccount:setStudyAccount);
 Future<void> openOnline(BuildContext c,{StudyQuiz? quiz,bool accountOnly=false})async{await navKey.currentState?.push<void>(MaterialPageRoute(builder:(_)=>onlineScreen(quiz:quiz,accountOnly:accountOnly)));}
 Future<void> saveCollection(StudyQuiz quiz)async{final merged=mergeQuestions(questions,quiz.questions);final next=[...collections.where((v)=>v.id!=quiz.id),quiz];final raw=jsonEncode({'schema_version':1,'questions':merged.map((q)=>q.toJson()).toList()});final p=await SharedPreferences.getInstance();await p.setString(localKey('rad.pack'),raw);await p.setString(localKey('rad.quizzes'),jsonEncode(next.map((v)=>v.toJson()).toList()));if(mounted)setState((){collections=next;questions=merged;rawPack=raw;});queueStudy();}
 Future<void> createCollection(BuildContext c)async{final quiz=await Navigator.of(c).push<StudyQuiz>(MaterialPageRoute(builder:(_)=>QuizCollectionEditor(bank:questions,t:t)));if(quiz!=null&&mounted)await saveCollection(quiz);}
 void openCollections(BuildContext c){Navigator.of(c).push<void>(MaterialPageRoute(builder:(inner)=>StatefulBuilder(builder:(inner,refresh)=>Scaffold(appBar:AppBar(title:const Text('My quizzes')),body:SafeArea(child:ListView(padding:const EdgeInsets.all(24),children:[primaryAction('Create quiz',()async{await createCollection(inner);if(inner.mounted)refresh((){});},Icons.add),const SizedBox(height:12),primaryAction('Import quiz (JSON)',()async{await importPack(inner);if(inner.mounted)refresh((){});},Icons.file_open),const SizedBox(height:20),if(collections.isEmpty)gradientPanel([const Text('Create a quiz from your question bank or add your own questions.',style:TextStyle(color:Colors.white))]),for(final quiz in collections)Padding(padding:const EdgeInsets.only(bottom:12),child:collectionCard(inner,quiz))]))))));}
 Widget collectionCard(BuildContext c,StudyQuiz quiz)=>panel([Text(quiz.title,style:const TextStyle(fontWeight:FontWeight.bold,fontSize:18)),Text('${quiz.questions.length} questions • Review mode'),const SizedBox(height:8),FilledButton.icon(onPressed:()=>start(c,false,subset:quiz.questions),icon:const Icon(Icons.play_arrow),label:const Text('Practice quiz')),Wrap(spacing:4,children:[TextButton.icon(onPressed:()=>shareStudyQuiz(c,quiz),icon:const Icon(Icons.share),label:const Text('Share quiz')),TextButton.icon(onPressed:()=>openOnline(c,quiz:quiz),icon:const Icon(Icons.groups),label:const Text('Challenge classmates'))])]);
 void openStats(BuildContext c){Navigator.of(c).push<void>(MaterialPageRoute(builder:(_)=>StatefulBuilder(builder:(inner,refresh)=>Scaffold(appBar:AppBar(title:Text(t('stats'))),body:SafeArea(child:statistics(inner,refresh))))));}
 Future<void> start(BuildContext c,bool exam,{List<Q>? subset,bool competitive=false})async{
 final qs=List<Q>.of(subset??questions);if(qs.isEmpty){ScaffoldMessenger.of(c).showSnackBar(SnackBar(content:Text(t('none'))));return;}
 final mode=competitive?'duel':exam?'exam':'review';
 final result=await Navigator.of(c).push<QuizConfig>(MaterialPageRoute(builder:(_)=>SetupScreen(mode:mode,available:qs.length,t:t,onOnline:competitive?()=>openOnline(c):null)));
 if(result==null||!mounted||!c.mounted)return;
 final chosen=qs.take(result.count).toList();
 await Navigator.of(c).push<void>(MaterialPageRoute(builder:(_)=>QuizScreen(qs:chosen,exam:exam,competitive:competitive,seconds:result.seconds,t:t,isSaved:isSaved,toggleSave:toggleSave,onComplete:(score,missed,elapsed)async{
 if(!mounted)return;
 setState((){final attempted=chosen.map((q)=>q.id).toSet();wrong=[...wrong.where((q)=>!attempted.contains(q.id)),...missed];final now=DateTime.now();final failures=missed.map((q)=>q.bookmarkKey).toSet();for(final q in chosen){final k=q.bookmarkKey;recall[k]=(recall[k]??Recall.fresh(now)).record(!failures.contains(k),now);}scores.add({'score':score,'total':chosen.length,'date':DateTime.now().toIso8601String(),'mode':mode,'elapsed':elapsed});});
 final p=await SharedPreferences.getInstance();await p.setString(localKey('rad.scores'),jsonEncode(scores));await p.setStringList(localKey('rad.wrong'),wrong.map((q)=>q.id).toList());await p.setString(localKey('rad.recall'),jsonEncode(recall.map((k,v)=>MapEntry(k,v.toJson()))));queueStudy();
 })));
 }
 Future<void> createQuestion(BuildContext c)async{
 final q=await Navigator.of(c).push<Q>(MaterialPageRoute(builder:(_)=>QuestionEditor(t:t)));
 if(q==null||!mounted)return;
 final next=[...questions,q];final raw=jsonEncode({'schema_version':1,'questions':next.map((v)=>v.toJson()).toList()});
 setState((){questions=next;rawPack=raw;});final p=await SharedPreferences.getInstance();await p.setString(localKey('rad.pack'),raw);queueStudy();
 }
 @override Widget build(BuildContext context)=>MaterialApp(navigatorKey:navKey,title:'Radiology Trivia',debugShowCheckedModeBanner:false,
 locale:lang=='en'?const Locale('en','US'):Locale(lang),supportedLocales:const [Locale('en','US'),Locale('it'),Locale('es'),Locale('fr'),Locale('de')],
 localizationsDelegates:GlobalMaterialLocalizations.delegates,
 builder:(context,child)=>DecoratedBox(decoration:const BoxDecoration(gradient:radiologyBackground),child:child??const SizedBox.expand()),
 theme:ThemeData(useMaterial3:true,colorScheme:ColorScheme.fromSeed(seedColor:blue),canvasColor:const Color(0xff467ff0),chipTheme:const ChipThemeData(backgroundColor:Color(0xffeef3ff),selectedColor:Color(0xffd5e0ff),disabledColor:Color(0xffb7c8e8),labelStyle:TextStyle(color:Color(0xff23365e))),scaffoldBackgroundColor:Colors.transparent,pageTransitionsTheme:const PageTransitionsTheme(builders:{TargetPlatform.android:FadeUpwardsPageTransitionsBuilder(),TargetPlatform.iOS:CupertinoPageTransitionsBuilder()}),fontFamily:'Poppins',appBarTheme:const AppBarTheme(backgroundColor:Colors.transparent,foregroundColor:Colors.white,surfaceTintColor:Colors.transparent,scrolledUnderElevation:0,elevation:0,centerTitle:true,systemOverlayStyle:radiologySystemUI,titleTextStyle:TextStyle(fontFamily:'Poppins',fontWeight:FontWeight.w600,fontSize:19,color:Colors.white))),
 home:Builder(builder:(c)=>AnnotatedRegion<SystemUiOverlayStyle>(value:radiologySystemUI,child:signed?shell(c):login(c))));
 Widget login(BuildContext c)=>RadiologyAuthLanding(t:t,onProvider:(_)=>enter(),onAlternative:enter);
 void enter()=>setState(()=>signed=true);
 Widget shell(BuildContext c)=>Scaffold(body:SafeArea(child:KeyedSubtree(key:ValueKey(tab),child:switch(tab){0=>profile(c),1=>packs(c),3=>rank(c),4=>favorites(c),_=>home(c)})),bottomNavigationBar:Container(decoration:const BoxDecoration(color:Color(0x224047c1),border:Border(top:BorderSide(color:Colors.white30))),height:(tab==2?48.0:78.0)+MediaQuery.paddingOf(c).bottom,child:SafeArea(top:false,child:Row(mainAxisAlignment:MainAxisAlignment.spaceAround,children:List.generate(5,(i)=>IconButton(tooltip:t(['profile','packs','play','rank','library'][i]),onPressed:()=>setState(()=>tab=i),icon:i==2?Container(width:42,height:42,decoration:const BoxDecoration(shape:BoxShape.circle,color:Colors.white),child:const Icon(Icons.play_arrow_rounded,color:blue)):Icon([Icons.person,Icons.library_books_outlined,Icons.play_arrow,Icons.emoji_events,Icons.favorite][i],color:tab==i?const Color(0xffffef57):Colors.white70)))))));
 Widget home(BuildContext c)=>ListView(padding:const EdgeInsets.fromLTRB(24,34,24,24),children:[
 Row(mainAxisAlignment:MainAxisAlignment.end,children:[Tooltip(message:'My challenges',child:roundAction(Icons.groups_rounded,()=>openOnline(c))),const SizedBox(width:12),roundAction(Icons.bar_chart_rounded,()=>openStats(c)),const SizedBox(width:12),roundAction(Icons.favorite,()=>setState(()=>tab=4)),const SizedBox(width:12),roundAction(Icons.person,()=>setState(()=>tab=0))]),const SizedBox(height:10),
 Text(t('play'),style:const TextStyle(color:Colors.white,fontSize:30,fontWeight:FontWeight.w600)),Text(t('subtitle'),style:const TextStyle(color:Colors.white70,fontSize:16)),const SizedBox(height:6),Align(alignment:Alignment.centerLeft,child:TextButton.icon(onPressed:()=>openCollections(c),icon:const Icon(Icons.library_add_check_outlined,color:Colors.white),label:Text('My quizzes • ${collections.length}',style:const TextStyle(color:Colors.white,fontWeight:FontWeight.w600)))),const SizedBox(height:30),
 level(1,'review',[pink,const Color(0xffef8b67)],Icons.menu_book_rounded,'📚',()=>start(c,false)),
 level(2,'exam',[blue,const Color(0xff00bdeb)],Icons.play_arrow_rounded,'🩻',()=>start(c,true)),
 level(3,'duel',[const Color(0xffa38ad7),const Color(0xfff7b7e7)],Icons.people_alt_outlined,'🏆',()=>start(c,false,competitive:true)),
 for(final quiz in collections.take(2))Padding(padding:const EdgeInsets.only(bottom:12),child:collectionCard(c,quiz)),
 ]);
 Widget level(int n,String key,List<Color> colors,IconData icon,String art,VoidCallback onTap)=>Padding(padding:const EdgeInsets.only(bottom:44),child:Stack(clipBehavior:Clip.none,children:[
 Container(decoration:BoxDecoration(gradient:LinearGradient(colors:colors),borderRadius:BorderRadius.circular(25),boxShadow:const [BoxShadow(color:Color(0x32000000),offset:Offset(0,10),blurRadius:15,spreadRadius:-3)]),height:140,width:double.infinity,child:Material(type:MaterialType.transparency,child:InkWell(onTap:onTap,borderRadius:BorderRadius.circular(25),child:Padding(padding:const EdgeInsets.fromLTRB(19,17,19,15),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Container(width:35,height:35,decoration:BoxDecoration(border:Border.all(color:Colors.white54),borderRadius:BorderRadius.circular(12)),child:Icon(icon,color:Colors.white,size:21)),const Spacer(),Text('${t("mode")} $n',maxLines:1,style:const TextStyle(color:Colors.white70,fontSize:15,height:1.15)),SizedBox(height:32,width:double.infinity,child:FittedBox(fit:BoxFit.scaleDown,alignment:Alignment.centerLeft,child:Text(t(key),maxLines:1,style:const TextStyle(color:Colors.white,fontSize:24,fontWeight:FontWeight.w600))))]))))),
 Positioned(top:-36,right:19,child:IgnorePointer(child:SizedBox(width:104,height:100,child:CustomPaint(painter:RadCardArt(n)))))]));
 Widget roundAction(IconData icon,VoidCallback onTap)=>InkWell(onTap:onTap,borderRadius:BorderRadius.circular(30),child:Container(width:34,height:34,decoration:BoxDecoration(shape:BoxShape.circle,color:Colors.white,border:Border.all(color:Colors.white70)),child:Icon(icon,color:blue,size:19)));
 Widget avatar(int index,double size)=>RadAvatar(identity:'sample-$index',sampleIndex:index==-1?null:index,self:index==-1,photo:index==-1?OnlineScreen.profile['avatar_png']?.toString():null,size:size);
 Widget rank(BuildContext c){
 final now=DateTime.now();final filtered=scores.where((s){final d=DateTime.tryParse(s['date'].toString());return d!=null&&(period==2||(period==0?d.year==now.year&&d.month==now.month&&d.day==now.day:now.difference(d).inDays<7));}).toList();
 final points=filtered.where((s)=>s['mode']=='duel').fold<int>(0,(a,s)=>a+(s['score'] as int)*100);
 final factor=[1,3,7][period];
 final remote=classroom?['students'] as List?;final sample=remote==null?[('Sophia',2550*factor,0),('Dylan',2420*factor,1),('Austin',2110*factor,2),('Amelia',1970*factor,3),('Liliana',1965*factor,4),('Thomas',1840*factor,5),('Ariana',1802*factor,7)]:remote.map((v)=>(v['name'].toString(),(v[['today_points','week_points','points'][period]] as num).toInt(),(v['portrait'] as num).toInt())).toList();
 final user=(t('you'),points,-1);
 final standings=[...sample,user]..sort((a,b)=>b.$2.compareTo(a.$2));
 final userRank=standings.indexOf(user)+1;
 return ListView(padding:const EdgeInsets.fromLTRB(24,47,24,14),children:[
 Text(t('rank'),textAlign:TextAlign.center,style:const TextStyle(color:Colors.white,fontSize:25,fontWeight:FontWeight.w600)),const SizedBox(height:15),
 Row(children:List.generate(3,(i)=>Expanded(child:Padding(padding:const EdgeInsets.symmetric(horizontal:5),child:InkWell(onTap:()=>setState(()=>period=i),borderRadius:BorderRadius.circular(24),child:Container(height:35,alignment:Alignment.center,decoration:BoxDecoration(borderRadius:BorderRadius.circular(24),color:period==i?Colors.white:Colors.white.withValues(alpha:.12),border:Border.all(color:Colors.white70,width:1.6)),child:Text(t(['today','week','all'][i]),maxLines:1,style:TextStyle(fontSize:12,fontWeight:FontWeight.w500,color:period==i?blue:Colors.white)))))))),
 const SizedBox(height:22),
 Row(crossAxisAlignment:CrossAxisAlignment.center,mainAxisAlignment:MainAxisAlignment.spaceBetween,children:[podium(2,standings[1],const Color(0xffaaaab0),67),podium(1,standings[0],const Color(0xfff0b900),108),podium(3,standings[2],const Color(0xffad8650),67)]),
 const SizedBox(height:22),
 rankRow(userRank,user,true),
 const SizedBox(height:9),
 ...standings.asMap().entries.where((e)=>e.key>=3&&e.value!=user).map((e)=>Padding(padding:const EdgeInsets.only(bottom:10),child:rankRow(e.key+1,e.value,false))),
 primaryAction(t('online'),()=>openOnline(c),Icons.people_alt_outlined),if(classroom!=null)...[const SizedBox(height:12),primaryAction('Explore sample classroom',()=>openSampleClassroom(c),Icons.groups_outlined)],const SizedBox(height:8),Text(['Practice ranking • sample classmates','Classifica di prova • compagni di esempio','Clasificación de práctica • ejemplos','Classement de pratique • exemples','Übungsrangliste • Beispielprofile'][langs.keys.toList().indexOf(lang)],textAlign:TextAlign.center,style:const TextStyle(color:Colors.white70,fontSize:10)),
 ]);
 }
 Widget rankRow(int n,(String,int,int) entry,bool isYou)=>Container(height:68,padding:const EdgeInsets.symmetric(horizontal:12),decoration:BoxDecoration(color:isYou?Colors.white:mint,borderRadius:BorderRadius.circular(19),border:isYou?Border.all(color:const Color(0xffededed),width:2):null),child:Row(children:[SizedBox(width:23,child:Column(mainAxisAlignment:MainAxisAlignment.center,children:[Text('$n',style:const TextStyle(fontSize:13,fontWeight:FontWeight.w600)),Icon(n.isEven?Icons.arrow_drop_down:Icons.arrow_drop_up,color:n.isEven?const Color(0xffee8e72):const Color(0xffedc413),size:21)])),const SizedBox(width:9),avatar(entry.$3,46),const SizedBox(width:12),Expanded(child:Text(entry.$1,maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(fontSize:13,fontWeight:FontWeight.w500))),Container(width:66,height:26,alignment:Alignment.center,decoration:BoxDecoration(color:const Color(0xffdce7fa),borderRadius:BorderRadius.circular(20)),child:Text('${entry.$2}',style:const TextStyle(fontSize:12)))]));
 Widget podium(int n,(String,int,int) entry,Color color,double size)=>Column(mainAxisSize:MainAxisSize.min,children:[
 if(n==1)const RadTrophy(size:46)else const SizedBox(height:40),
 Stack(alignment:Alignment.bottomCenter,clipBehavior:Clip.none,children:[Container(width:size+8,height:size+8,padding:const EdgeInsets.all(4),decoration:BoxDecoration(shape:BoxShape.circle,border:Border.all(color:color,width:3)),child:avatar(entry.$3,size)),Positioned(bottom:-11,child:Container(width:31,height:31,alignment:Alignment.center,decoration:BoxDecoration(shape:BoxShape.circle,gradient:LinearGradient(begin:Alignment.topLeft,end:Alignment.bottomRight,colors:[color.withValues(alpha:.66),color])),child:Text('$n',style:const TextStyle(color:Colors.white,fontSize:14,fontWeight:FontWeight.w600))))]),
 const SizedBox(height:18),Text(entry.$1,style:const TextStyle(color:Colors.white,fontSize:12,fontWeight:FontWeight.w600))]);
 Future<void> openSampleClassroom(BuildContext c)async{
 try{final sample=await cloud.publicRead('radiology_trivia_sample_study');if(!c.mounted)return;Navigator.of(c).push<void>(MaterialPageRoute(builder:(_)=>SampleClassroomScreen(bank:questions,study:sample,classroom:classroom??{})));}catch(_){if(c.mounted)ScaffoldMessenger.of(c).showSnackBar(const SnackBar(content:Text('Sample classroom unavailable offline')));}
 }
 Widget profile(BuildContext c)=>ListView(padding:const EdgeInsets.fromLTRB(24,38,24,24),children:[
 pageTitle(t('profile'),Icons.person_outline),if(classroom!=null)...[primaryAction('Explore sample classroom',()=>openSampleClassroom(c),Icons.groups_outlined),const SizedBox(height:12)],
 panel([ListTile(contentPadding:EdgeInsets.zero,title:Text(t('language')),leading:const Icon(Icons.language,color:blue),trailing:DropdownButton<String>(value:lang,items:langs.entries.map((e)=>DropdownMenuItem(value:e.key,child:Text(e.value,style:const TextStyle(fontSize:13)))).toList(),onChanged:(v){if(v!=null)saveLocale(v);})),
 const Divider(),ListTile(contentPadding:EdgeInsets.zero,leading:const Icon(Icons.logout,color:blue),title:Text(t('logout')),onTap:()async{if(studyOwner!=null)await setStudyAccount(null,null);OnlineScreen.clearSession();if(mounted)setState((){signed=false;tab=2;});})]),
 const SizedBox(height:16),primaryAction(t('stats'),()=>openStats(c),Icons.bar_chart_rounded),
 const SizedBox(height:12),primaryAction(t('cloud'),()=>openOnline(c,accountOnly:true),Icons.cloud_outlined),const SizedBox(height:8),Text(cloudStatus,style:const TextStyle(color:Colors.white70,fontSize:12)),if(studyOwner!=null)TextButton(onPressed:()=>unawaited(flushStudy()),child:const Text('Sync now',style:TextStyle(color:Colors.white))),
 const SizedBox(height:24),Text(t('history'),style:const TextStyle(fontSize:21,fontWeight:FontWeight.w600,color:Colors.white)),
 if(scores.isEmpty)Padding(padding:const EdgeInsets.all(12),child:Text(t('empty'),style:const TextStyle(color:Colors.white70))),
 ...scores.reversed.take(30).map((v)=>Padding(padding:const EdgeInsets.only(top:10),child:panel([ListTile(contentPadding:EdgeInsets.zero,leading:const Icon(Icons.fact_check_outlined,color:blue),title:Text(t(v['mode']?.toString()??'review')),subtitle:Text(v['date'].toString().split('T').first),trailing:Text('${v['score']}/${v['total']}',style:const TextStyle(fontWeight:FontWeight.bold)))])))
 ]);
 Widget packs(BuildContext c)=>ListView(padding:const EdgeInsets.fromLTRB(24,38,24,24),children:[
 pageTitle(t('packs'),Icons.library_books_outlined),
 gradientPanel([Text('${questions.length}',style:const TextStyle(fontSize:38,fontWeight:FontWeight.bold,color:Colors.white)),Text(t('questions'),style:const TextStyle(color:Colors.white70,fontSize:15))]),
 const SizedBox(height:22),primaryAction(t('import')+' (JSON / XLSX)',()=>importPack(c),Icons.upload_file),
 const SizedBox(height:12),primaryAction(t('create'),()=>createQuestion(c),Icons.add_circle_outline),const SizedBox(height:12),primaryAction('My quizzes',()=>openCollections(c),Icons.library_add_check_outlined),
 const SizedBox(height:20),pageControls(questionPage,questions.length,12,(v)=>setState(()=>questionPage=v)),...questions.skip(questionPage*12).take(12).map((q)=>Padding(padding:const EdgeInsets.only(bottom:10),child:panel([ListTile(contentPadding:EdgeInsets.zero,title:Text(q.question),trailing:IconButton(tooltip:t(isSaved(q)?'unsave':'save'),onPressed:()=>toggleSave(q),icon:Icon(isSaved(q)?Icons.bookmark:Icons.bookmark_border,color:const Color(0xffe2b900))))])))
 ]);
 Widget statistics(BuildContext c,StateSetter refresh){
 final active=questions.map((q)=>recall[q.bookmarkKey]).whereType<Recall>().toList();
 final attempts=active.fold<int>(0,(n,v)=>n+v.attempts),errors=active.fold<int>(0,(n,v)=>n+v.errors);
 final pct=attempts==0?0:((attempts-errors)*100/attempts).round();
 final categories=['new','learning','developing','consolidating','retained'];
 final topics=questions.map((q)=>q.category).toSet().toList();
 final recent=scores.reversed.take(10).toList().reversed.toList();
 final totals=scores.fold<int>(0,(n,v)=>n+((v['total'] as num?)?.toInt()??0));
 final points=scores.fold<int>(0,(n,v)=>n+((v['score'] as num?)?.toInt()??0));
 return ListView(padding:const EdgeInsets.fromLTRB(24,18,24,24),children:[
 gradientPanel([Text(t('accuracy'),style:const TextStyle(color:Colors.white70)),Text(attempts==0?'—':'$pct%',style:const TextStyle(color:Colors.white,fontSize:42,fontWeight:FontWeight.bold)),Text('$attempts ${t('attempts')} • $errors ${t('errors')}',style:const TextStyle(color:Colors.white))]),
 const SizedBox(height:14),StudyOverview(attempts:attempts,errors:errors,practiced:active.length,total:questions.length,sessions:scores.length,due:dueQuestions.length),const SizedBox(height:14),panel([Text(t('stats'),style:const TextStyle(fontWeight:FontWeight.bold,fontSize:18)),const SizedBox(height:8),Text('${scores.length} sessions • $points/$totals correct'),Text('${active.length}/${questions.length} questions practiced'),Text('${dueQuestions.length} due • ${active.where((v)=>v.category=="retained").length} retained'),const SizedBox(height:12),if(recent.isNotEmpty)...[const Text('Last 10 sessions',style:TextStyle(fontWeight:FontWeight.w600)),const SizedBox(height:8),SizedBox(height:100,child:Row(crossAxisAlignment:CrossAxisAlignment.end,children:[for(final v in recent)Expanded(child:Padding(padding:const EdgeInsets.symmetric(horizontal:2),child:Column(mainAxisAlignment:MainAxisAlignment.end,children:[Text('${((v['score'] as num)*100/(v['total'] as num)).round()}%',style:const TextStyle(fontSize:10)),const SizedBox(height:3),Container(height:((v['score'] as num)/(v['total'] as num)*65).clamp(2,65).toDouble(),decoration:BoxDecoration(color:blue,borderRadius:BorderRadius.circular(4)))])))]))]]),const SizedBox(height:22),Text(t('smart'),style:const TextStyle(color:Colors.white,fontSize:23,fontWeight:FontWeight.w600)),
 const SizedBox(height:12),primaryAction('${t('due')} • ${dueQuestions.length}',dueQuestions.isEmpty?null:()async{await start(c,false,subset:dueQuestions);if(c.mounted)refresh((){});},Icons.schedule),
 const SizedBox(height:10),primaryAction('${t('weak')} • ${missedQuestions.length}',missedQuestions.isEmpty?null:()async{await start(c,false,subset:missedQuestions);if(c.mounted)refresh((){});},Icons.refresh),
 const SizedBox(height:20),const Text('Memory & spaced repetition',style:TextStyle(color:Colors.white,fontSize:23,fontWeight:FontWeight.w600)),const SizedBox(height:6),const Text('Learning stages track scheduled reviews, not a predicted memory percentage. Correct answers at the due date advance the stage.',style:TextStyle(color:Colors.white70)),const SizedBox(height:12),MemoryStages(counts:List.generate(categories.length,(i)=>i==0?questions.length-active.length:active.where((v)=>v.category==categories[i]).length)),const SizedBox(height:12),
 for(int i=0;i<categories.length;i++)Padding(padding:const EdgeInsets.only(bottom:10),child:panel([Row(children:[Icon(Icons.circle,size:13,color:[Colors.grey,Color(0xffefb43f),Color(0xff65b8ef),blue,Colors.green][i]),const SizedBox(width:10),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(t(categories[i]),style:const TextStyle(fontWeight:FontWeight.w600)),Text(['Not practiced yet','Review after a missed answer','Building recall • 1 day','Strengthening recall • 3–7 days','Longer review interval • 14–30 days'][i],style:const TextStyle(fontSize:11,color:Colors.black54))])),Text('${i==0?questions.length-active.length:active.where((v)=>v.category==categories[i]).length}',style:const TextStyle(fontWeight:FontWeight.bold))])])),
 const SizedBox(height:14),Text(t('categoryStats'),style:const TextStyle(color:Colors.white,fontSize:21,fontWeight:FontWeight.w600)),for(final topic in topics)Padding(padding:const EdgeInsets.only(top:10),child:panel([Text(topic,style:const TextStyle(fontWeight:FontWeight.w600)),Builder(builder:(_){final rows=questions.where((q)=>q.category==topic).map((q)=>recall[q.bookmarkKey]).whereType<Recall>();final n=rows.fold<int>(0,(a,v)=>a+v.attempts),e=rows.fold<int>(0,(a,v)=>a+v.errors);return Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(n==0?'—':'${((n-e)*100/n).round()}% • $n ${t('attempts')}'),const SizedBox(height:5),LinearProgressIndicator(value:n==0?0:(n-e)/n,color:blue,backgroundColor:const Color(0xffe7efff))]);})])),
 const SizedBox(height:14),Row(children:[Expanded(child:Text(t('weak'),style:const TextStyle(color:Colors.white,fontSize:21,fontWeight:FontWeight.w600))),if(missedQuestions.isNotEmpty)TextButton(onPressed:()=>Navigator.of(c).push<void>(MaterialPageRoute(builder:(_)=>MissedReviewList(questions:missedQuestions,recall:recall,t:t,onPractice:(inner,qs)=>start(inner,false,subset:qs)))),child:const Text('See all',style:TextStyle(color:Colors.white,fontWeight:FontWeight.w600)))]),
 for(final q in missedQuestions.take(3))Padding(padding:const EdgeInsets.only(top:10),child:panel([Text(q.question,style:const TextStyle(fontWeight:FontWeight.w600)),Text('${recall[q.bookmarkKey]?.errors??0} ${t('errors')} / ${recall[q.bookmarkKey]?.attempts??0} ${t('attempts')}',style:const TextStyle(color:blue)),if(recall[q.bookmarkKey]!=null)Text('${t(recall[q.bookmarkKey]!.category)} • ${t('due')}: ${recall[q.bookmarkKey]!.due.toLocal().toString().substring(0,16)}',style:const TextStyle(color:Colors.grey,fontSize:12))]))
 ]);
 }
 Widget favorites(BuildContext c){
 final list=libraryTab==0?bookmarks:missedQuestions;
 return ListView(padding:const EdgeInsets.fromLTRB(24,38,24,24),children:[
 pageTitle(t('library'),Icons.bookmark_outline),
 if(dueQuestions.isNotEmpty)...[primaryAction('${t('smart')} • ${dueQuestions.length}',()=>start(c,false,subset:dueQuestions),Icons.auto_awesome),const SizedBox(height:16)],
 Row(children:List.generate(2,(i)=>Expanded(child:Padding(padding:const EdgeInsets.symmetric(horizontal:3),child:RadChoice(t(i==0?'library':'mistakes'),selected:libraryTab==i,onBlue:true,onTap:()=>setState((){libraryTab=i;libraryPage=0;})))))),
 const SizedBox(height:20),
 if(list.isEmpty)panel([const Icon(Icons.bookmark_border,size:40,color:blue),const SizedBox(height:10),Text(t(libraryTab==0?'nosaved':'none'),textAlign:TextAlign.center)])
 else ...[pageControls(libraryPage,list.length,10,(v)=>setState(()=>libraryPage=v)),...list.skip(libraryPage.clamp(0,((list.length-1)/10).floor().clamp(0,100000)).toInt()*10).take(10).map((q)=>Padding(padding:const EdgeInsets.only(bottom:10),child:panel([ListTile(contentPadding:EdgeInsets.zero,title:Text(q.question),subtitle:Text(libraryTab==0?q.options[q.answer]:'${recall[q.bookmarkKey]?.errors??0} ${t('errors')} • ${t(recall[q.bookmarkKey]?.category??'learning')}'),trailing:IconButton(tooltip:t(isSaved(q)?'unsave':'save'),onPressed:()=>toggleSave(q),icon:Icon(isSaved(q)?Icons.bookmark:Icons.bookmark_border,color:const Color(0xffe2b900))))])))],
 if(list.isNotEmpty)primaryAction(t('practice'),()=>start(c,false,subset:List.of(list)),Icons.play_arrow_rounded)
 ]);
 }
}
Widget pageTitle(String title,IconData icon)=>Padding(padding:const EdgeInsets.only(bottom:22),child:Row(children:[Expanded(child:Text(title,style:const TextStyle(color:Colors.white,fontSize:27,fontWeight:FontWeight.w600))),if(icon==Icons.emoji_events_outlined)const RadTrophy(size:42)else Icon(icon,color:Colors.white,size:30)]));
Widget panel(List<Widget> children)=>Container(padding:const EdgeInsets.all(16),decoration:BoxDecoration(color:Colors.white,border:Border.all(color:const Color(0xffdce8ff)),borderRadius:BorderRadius.circular(20),boxShadow:const [BoxShadow(color:Color(0x0d2757a5),blurRadius:10,offset:Offset(0,3))]),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:children));
Widget gradientPanel(List<Widget> children)=>Container(padding:const EdgeInsets.all(22),decoration:BoxDecoration(color:Colors.white.withValues(alpha:.15),border:Border.all(color:Colors.white38),borderRadius:BorderRadius.circular(23),boxShadow:const [BoxShadow(color:Color(0x25000000),blurRadius:12,offset:Offset(0,5))]),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:children));
Widget primaryAction(String label,VoidCallback? action,IconData icon)=>SizedBox(height:53,width:double.infinity,child:FilledButton.icon(onPressed:action,style:FilledButton.styleFrom(backgroundColor:Colors.white,foregroundColor:Colors.black,disabledBackgroundColor:Colors.white24,disabledForegroundColor:Colors.white70,textStyle:const TextStyle(fontFamily:'Poppins',fontWeight:FontWeight.w600,fontSize:15),shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(15))),icon:Icon(icon,color:action==null?Colors.white70:blue),label:Text(label,textAlign:TextAlign.center)));
class QuizConfig{
 final int count;final int? seconds;
 const QuizConfig(this.count,this.seconds);
}
class SetupScreen extends StatefulWidget{
 final String mode;final int available;final String Function(String) t;final VoidCallback? onOnline;
 const SetupScreen({super.key,required this.mode,required this.available,required this.t,this.onOnline});
 @override State<SetupScreen> createState()=>_SetupScreenState();
}
class _SetupScreenState extends State<SetupScreen>{
 late bool timed;late int count;int seconds=60;
 String t(String k)=>widget.t(k);
 @override void initState(){super.initState();timed=widget.mode=='duel';count=widget.available<10?widget.available:10;}
 @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:Text(t('setup'))),body:SafeArea(child:ListView(padding:const EdgeInsets.all(24),children:[
 pageTitle(t(widget.mode),Icons.tune),gradientPanel([Text(t(widget.mode+'desc'),style:const TextStyle(color:Colors.white,fontSize:16,height:1.5))]),
 const SizedBox(height:22),panel([Text(t('count'),style:const TextStyle(fontWeight:FontWeight.w600)),const SizedBox(height:8),
 Row(children:[IconButton(onPressed:count>1?()=>setState(()=>count--):null,icon:const Icon(Icons.remove_circle_outline)),Expanded(child:Text('$count / ${widget.available}',textAlign:TextAlign.center,style:const TextStyle(fontSize:22,fontWeight:FontWeight.bold))),IconButton(onPressed:count<widget.available?()=>setState(()=>count++):null,icon:const Icon(Icons.add_circle_outline))]),
 Wrap(spacing:7,runSpacing:7,children:[for(final n in [3,10,20,50])if(n<=widget.available)RadChoice('$n questions',selected:count==n,onTap:()=>setState(()=>count=n)),RadChoice(t('allquestions'),selected:count==widget.available,onTap:()=>setState(()=>count=widget.available))])]),
 const SizedBox(height:16),panel([SwitchListTile(contentPadding:EdgeInsets.zero,title:Text(t('timed')),value:timed,onChanged:widget.mode=='duel'?null:(v)=>setState(()=>timed=v)),
 if(timed)...[Text(t('perquestion'),style:const TextStyle(fontWeight:FontWeight.w600)),const SizedBox(height:10),
 Row(children:[IconButton(tooltip:'-5 s',onPressed:seconds>5?()=>setState(()=>seconds-=5):null,icon:const Icon(Icons.remove_circle_outline,color:blue)),Expanded(child:Text('$seconds sec',key:const ValueKey('configured-seconds'),textAlign:TextAlign.center,style:const TextStyle(fontSize:30,fontWeight:FontWeight.bold,color:blue))),IconButton(tooltip:'+5 s',onPressed:seconds<300?()=>setState(()=>seconds+=5):null,icon:const Icon(Icons.add_circle_outline,color:blue))]),
 Wrap(spacing:6,runSpacing:4,children:[for(final v in [5,10,15,30,60,90,120,180,300])RadChoice('${v}s',selected:v==seconds,onTap:()=>setState(()=>seconds=v))])]]),
 
 const SizedBox(height:22),primaryAction(t('practice'),()=>Navigator.pop(context,QuizConfig(count,timed?seconds:null)),Icons.play_arrow_rounded),if(widget.onOnline!=null)...[const SizedBox(height:12),primaryAction(t('online'),widget.onOnline,Icons.people_alt_outlined)]
 ])));
}
class QuestionEditor extends StatefulWidget{
 final String Function(String) t;const QuestionEditor({super.key,required this.t});
 @override State<QuestionEditor> createState()=>_QuestionEditorState();
}
class _QuestionEditorState extends State<QuestionEditor>{
 final fields=List.generate(6,(_)=>TextEditingController());int correct=0,optionCount=4;String? error;
 String t(String k)=>widget.t(k);
 @override void dispose(){for(final f in fields){f.dispose();}super.dispose();}
 Widget input(int i,String label)=>Padding(padding:const EdgeInsets.only(bottom:14),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(label,style:const TextStyle(color:Colors.white,fontWeight:FontWeight.w600)),const SizedBox(height:6),TextField(key:ValueKey('editor-field-$i'),controller:fields[i],maxLines:i==0||i==5?3:1,decoration:InputDecoration(hintText:label,floatingLabelBehavior:FloatingLabelBehavior.never,filled:true,fillColor:const Color(0xfff0f5ff),border:OutlineInputBorder(borderRadius:BorderRadius.circular(16),borderSide:BorderSide.none)))]));
 @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:Text(t('create'))),body:SafeArea(child:ListView(padding:const EdgeInsets.all(24),children:[
 pageTitle(t('create'),Icons.edit_note),
 input(0,t('question')),const Text('Number of answer options',style:TextStyle(color:Colors.white,fontWeight:FontWeight.w600)),
 Wrap(spacing:8,children:[for(final n in [2,3,4])RadChoice('$n options',selected:optionCount==n,onBlue:true,onTap:()=>setState((){optionCount=n;if(correct>=n)correct=0;}))]),
 const SizedBox(height:12),for(int i=1;i<=optionCount;i++)input(i,'${t('option')} ${['A','B','C','D'][i-1]}'),
 Text(t('correct'),style:const TextStyle(color:Colors.white,fontWeight:FontWeight.w600)),Wrap(spacing:8,children:List.generate(optionCount,(i)=>RadChoice(['A','B','C','D'][i],selected:correct==i,onBlue:true,onTap:()=>setState(()=>correct=i)))),const SizedBox(height:12),input(5,t('explanation')),
 if(error!=null)panel([Text(error!,style:const TextStyle(color:Color(0xffc33140)))]),
 const SizedBox(height:16),primaryAction(t('add'),(){final v=fields.map((f)=>f.text.trim()).toList();final options=v.sublist(1,optionCount+1);if(v[0].isEmpty||options.any((x)=>x.isEmpty)||options.map((x)=>x.toLowerCase()).toSet().length!=optionCount){setState(()=>error=t('invalid'));return;}Navigator.pop(context,Q('local_${DateTime.now().microsecondsSinceEpoch}',v[0],options,correct,v[5]));},Icons.add)
 ])));
}
class QuizScreen extends StatefulWidget{
 final List<Q> qs;final bool exam,competitive;final int? seconds;final String Function(String) t;
 final bool Function(Q) isSaved;final Future<void> Function(Q) toggleSave;
 final Future<void> Function(int,List<Q>,int) onComplete;
 const QuizScreen({super.key,required this.qs,required this.exam,required this.competitive,required this.seconds,required this.t,required this.isSaved,required this.toggleSave,required this.onComplete});
 @override State<QuizScreen> createState()=>_QuizScreenState();
}
class _QuizScreenState extends State<QuizScreen>{
 int index=0,player=0,remaining=0;bool finished=false,handoff=false,locked=false,timedOut=false,committed=false;
 final answers=[<int,int>{},<int,int>{}];final elapsed=[0,0];Timer? timer;final clock=Stopwatch();
 String t(String k)=>widget.t(k);
 bool get reveal=>!widget.exam&&!widget.competitive;
 String get mode=>widget.competitive?'duel':widget.exam?'exam':'review';
 int score(int p)=>answers[p].entries.where((e)=>widget.qs[e.key].answer==e.value).length;
 @override void initState(){super.initState();beginQuestion();}
 @override void dispose(){timer?.cancel();clock.stop();super.dispose();}
 void beginQuestion(){
 timer?.cancel();remaining=widget.seconds??0;locked=false;timedOut=false;clock..reset()..start();
 if(widget.seconds!=null)timer=Timer.periodic(const Duration(seconds:1),(_){
 if(!mounted||locked||finished||handoff)return;
 final next=(widget.seconds!-clock.elapsed.inSeconds).clamp(0,remaining-1).toInt();
 if(next<=0){setState((){remaining=0;timedOut=true;lock();});if(!reveal)advance();}else{setState(()=>remaining=next);}
 });
 }
 void lock(){if(locked)return;timer?.cancel();clock.stop();final ms=widget.seconds==null?clock.elapsedMilliseconds:clock.elapsedMilliseconds.clamp(0,widget.seconds!*1000).toInt();elapsed[player]+=timedOut?(widget.seconds??0)*1000:ms;locked=true;}
 void choose(int i){if(locked)return;setState((){answers[player][index]=i;if(reveal||widget.competitive)lock();});}
 void advance(){
 if(finished||handoff)return;
 lock();
 if(index+1<widget.qs.length){setState((){index++;beginQuestion();});return;}
 if(widget.competitive&&player==0){setState(()=>handoff=true);return;}
 setState(()=>finished=true);
 if(!committed){committed=true;final missed=widget.qs.asMap().entries.where((e)=>answers[0][e.key]!=e.value.answer).map((e)=>e.value).toList();unawaited(widget.onComplete(score(0),missed,elapsed[0]));}
 }
 Future<void> bookmark(Q q)async{await widget.toggleSave(q);if(mounted)setState((){});}
 @override Widget build(BuildContext context){
 final q=widget.qs[index];final selected=answers[player][index];final white=finished||handoff;
 return Scaffold(backgroundColor:Colors.transparent,
 bottomNavigationBar:finished?SafeArea(child:Padding(padding:const EdgeInsets.fromLTRB(24,8,24,12),child:primaryAction(t('back'),()=>Navigator.pop(context),Icons.home_outlined))):null,
 appBar:AppBar(titleTextStyle:const TextStyle(fontFamily:'Poppins',fontWeight:FontWeight.w600,fontSize:19,color:Colors.white),backgroundColor:Colors.transparent,foregroundColor:Colors.white,title:Text(t(finished?'results':mode)),actions:[if(!white)IconButton(tooltip:t(widget.isSaved(q)?'unsave':'save'),onPressed:()=>bookmark(q),icon:Icon(widget.isSaved(q)?Icons.bookmark:Icons.bookmark_border,color:widget.isSaved(q)?const Color(0xffffe337):Colors.white))]),
 body:DecoratedBox(decoration:const BoxDecoration(),child:SafeArea(child:handoff?ListView(padding:const EdgeInsets.all(24),children:[
 const SizedBox(height:65),const Icon(Icons.people_alt_rounded,size:90,color:Colors.white),const SizedBox(height:24),Text(t('handoff'),textAlign:TextAlign.center,style:const TextStyle(fontSize:26,fontWeight:FontWeight.bold,color:Colors.white)),const SizedBox(height:24),primaryAction(t('ready'),()=>setState((){player=1;index=0;handoff=false;beginQuestion();}),Icons.play_arrow_rounded)
 ]):finished?results(context):ListView(padding:const EdgeInsets.all(24),children:[
 Row(children:[Expanded(child:Text('${index+1} / ${widget.qs.length}${widget.competitive?' • '+t(player==0?'player1':'player2'):''}',style:const TextStyle(color:Colors.white70,fontSize:14))),if(widget.seconds!=null)Container(padding:const EdgeInsets.symmetric(horizontal:14,vertical:8),decoration:BoxDecoration(color:remaining<=5?const Color(0xffe05258):Colors.white24,borderRadius:BorderRadius.circular(20)),child:Row(children:[const Icon(Icons.timer_outlined,color:Colors.white,size:18),const SizedBox(width:5),Text('${remaining}s',key:const ValueKey('countdown'),style:const TextStyle(color:Colors.white,fontWeight:FontWeight.w600))]))]),
 const SizedBox(height:12),ClipRRect(borderRadius:BorderRadius.circular(6),child:LinearProgressIndicator(value:(index+1)/widget.qs.length,color:Colors.white,backgroundColor:Colors.white24,minHeight:5)),
 const SizedBox(height:24),Text(q.question,style:const TextStyle(color:Colors.white,fontSize:24,fontWeight:FontWeight.w600)),const SizedBox(height:28),
 for(int i=0;i<q.options.length;i++)Padding(padding:const EdgeInsets.only(bottom:13),child:OutlinedButton(onPressed:locked?null:()=>choose(i),style:OutlinedButton.styleFrom(backgroundColor:optionColor(i,q,selected),disabledBackgroundColor:optionColor(i,q,selected),foregroundColor:optionTextColor(i,q,selected),disabledForegroundColor:optionTextColor(i,q,selected),side:BorderSide.none,shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(13)),padding:const EdgeInsets.symmetric(horizontal:16,vertical:20)),child:Row(children:[Expanded(child:Text(q.options[i],textAlign:TextAlign.center,style:const TextStyle(fontSize:16,fontWeight:FontWeight.w600))),if(reveal&&locked&&i==q.answer)const Icon(Icons.check_circle,color:Colors.white)else if(reveal&&locked&&selected==i)const Icon(Icons.cancel,color:Colors.white)]))),
 if(timedOut)Text(t('timeout'),style:const TextStyle(color:Colors.white,fontWeight:FontWeight.bold)),
 if(reveal&&locked)Container(padding:const EdgeInsets.all(16),decoration:BoxDecoration(color:Colors.white.withValues(alpha:.17),borderRadius:BorderRadius.circular(16)),child:Text(q.explanation,style:const TextStyle(color:Colors.white,height:1.5))),
 const SizedBox(height:20),
 SizedBox(height:51,child:FilledButton(onPressed:(selected!=null||locked)?advance:null,style:FilledButton.styleFrom(backgroundColor:Colors.white,foregroundColor:blue,disabledBackgroundColor:Colors.white38,shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(14))),child:Text(t(index==widget.qs.length-1?'finish':'next')))),
 if(!locked&&!widget.competitive)TextButton(onPressed:advance,child:Text(t('skip'),style:const TextStyle(color:Colors.white)))
 ]))));
 }
 Color optionColor(int i,Q q,int? selected){if(reveal&&locked&&i==q.answer)return const Color(0xff009e48);if(selected==i)return reveal&&locked?const Color(0xffd92338):const Color(0xffc9e6ff);return Colors.white;}
 Color optionTextColor(int i,Q q,int? selected)=>reveal&&locked&&(i==q.answer||selected==i)?Colors.white:blue;
 Widget results(BuildContext context){
 final a=score(0),b=score(1);
 final win=a==b?(elapsed[0]==elapsed[1]?-1:elapsed[0]<elapsed[1]?0:1):a>b?0:1;
 return ListView(padding:const EdgeInsets.all(24),children:[
 pageTitle(t('results'),Icons.emoji_events_outlined),
 gradientPanel([Row(children:[const RadTrophy(size:72),const SizedBox(width:16),Expanded(child:Text(widget.competitive?(win<0?t('tie'):'${t('winner')}: ${t(win==0?'player1':'player2')}'):'${t('score')}: $a / ${widget.qs.length}',style:const TextStyle(color:Colors.white,fontSize:25,fontWeight:FontWeight.bold)))]),const SizedBox(height:14),ClipRRect(borderRadius:BorderRadius.circular(9),child:LinearProgressIndicator(value:a/widget.qs.length,minHeight:8,color:Colors.white,backgroundColor:Colors.white24)),const SizedBox(height:10),Text('${t('accuracy')}: ${(a*100/widget.qs.length).round()}%',style:const TextStyle(color:Colors.white,fontWeight:FontWeight.w600)),
 if(widget.competitive)for(int p=0;p<2;p++)Text('${t(p==0?'player1':'player2')}: ${score(p)} / ${widget.qs.length} • ${(elapsed[p]/1000).toStringAsFixed(1)} s',style:const TextStyle(color:Colors.white,fontSize:16))]),
 const SizedBox(height:22),
 ...widget.qs.asMap().entries.map((e)=>Padding(padding:const EdgeInsets.only(bottom:12),child:panel([
 Row(children:[Icon(answers[0][e.key]==e.value.answer?Icons.check_circle:Icons.cancel,color:answers[0][e.key]==e.value.answer?const Color(0xff16835a):const Color(0xffd84c53)),const SizedBox(width:10),Expanded(child:Text(e.value.question,style:const TextStyle(fontWeight:FontWeight.w600))),IconButton(tooltip:t(widget.isSaved(e.value)?'unsave':'save'),onPressed:()=>bookmark(e.value),icon:Icon(widget.isSaved(e.value)?Icons.bookmark:Icons.bookmark_border,color:const Color(0xffe2b900)))]),
 Text('${t('youranswer')}: ${answers[0][e.key]==null?t('unanswered'):e.value.options[answers[0][e.key]!]}'),if(widget.competitive)Text('${t('player2')}: ${answers[1][e.key]==null?t('unanswered'):e.value.options[answers[1][e.key]!]}'),
 Text('${t('correct')}: ${e.value.options[e.value.answer]}',style:const TextStyle(color:Color(0xff16835a),fontWeight:FontWeight.w600)),
 if(e.value.explanation.isNotEmpty)Text(e.value.explanation)
 ]))),
 const SizedBox(height:8)
 ]);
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
   canvas.save();canvas.translate(42,44);canvas.rotate(-.11);
   box(const Rect.fromLTWH(-35,-5,70,30),const Color(0xff1a94cb),const Color(0xff27467c),5);
   box(const Rect.fromLTWH(-31,-1,62,20),const Color(0xfffff8dd),const Color(0xffd8cbb5),3);
   final left=Path()..moveTo(0,-25)..quadraticBezierTo(-19,-35,-32,-25)..lineTo(-32,7)..quadraticBezierTo(-15,0,0,13)..close();
   final right=Path()..moveTo(0,-25)..quadraticBezierTo(19,-35,32,-25)..lineTo(32,7)..quadraticBezierTo(15,0,0,13)..close();
   canvas.drawPath(left,Paint()..shader=const LinearGradient(colors:[Color(0xffffffff),Color(0xffeadac1)]).createShader(const Rect.fromLTWH(-32,-32,32,45)));
   canvas.drawPath(right,Paint()..color=const Color(0xfffff9e9));
   for(int i=0;i<4;i++){final y=-18+i*6.0;canvas.drawLine(Offset(-26,y),Offset(-6,y+3),Paint()..color=const Color(0xff9ca7b8)..strokeWidth=1.5);}
   box(const Rect.fromLTWH(5,-23,22,25),const Color(0xff4a77a8),const Color(0xff172d50),2);
   final bone=Paint()..color=const Color(0xffe4f7ff)..strokeWidth=2..strokeCap=StrokeCap.round;
   canvas.drawLine(const Offset(16,-19),const Offset(16,-3),bone);
   for(int i=0;i<3;i++){final y=-17+i*5.0;canvas.drawLine(Offset(10,y),Offset(22,y),bone);}
   canvas.restore();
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

class Recall {
 final int attempts,errors,stage;final DateTime due;
 const Recall(this.attempts,this.errors,this.stage,this.due);
 factory Recall.fresh(DateTime now)=>Recall(0,0,0,now);
 factory Recall.fromJson(Map<String,dynamic> v)=>Recall(v['attempts'] as int,v['errors'] as int,v['stage'] as int,DateTime.parse(v['due'] as String));
 Map<String,dynamic> toJson()=>{'attempts':attempts,'errors':errors,'stage':stage,'due':due.toIso8601String()};
 String get category=>stage==0?'learning':stage==1?'developing':stage<=3?'consolidating':'retained';
 Recall record(bool correct,DateTime now){
 if(!correct)return Recall(attempts+1,errors+1,0,now.add(const Duration(minutes:10)));
 if(attempts>0&&now.isBefore(due))return Recall(attempts+1,errors,stage,due);
 final next=(stage+1).clamp(1,5).toInt();
 return Recall(attempts+1,errors,next,now.add(Duration(days:[0,1,3,7,14,30][next])));
 }
}
