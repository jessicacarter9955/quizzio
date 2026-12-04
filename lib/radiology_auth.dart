import 'package:flutter/material.dart';
import 'radiology_theme.dart';
class RadiologyAuthLanding extends StatelessWidget {
 final String Function(String) t;final ValueChanged<String> onProvider;final VoidCallback onAlternative;final bool online;
 const RadiologyAuthLanding({super.key,required this.t,required this.onProvider,required this.onAlternative,this.online=false});
 @override Widget build(BuildContext c)=>Scaffold(body:Container(decoration:const BoxDecoration(gradient:radiologyBackground),child:SafeArea(child:LayoutBuilder(builder:(c,b){
 final h=b.maxHeight<690?690.0:b.maxHeight;
 return SingleChildScrollView(child:SizedBox(height:h,width:b.maxWidth,child:Stack(alignment:Alignment.center,children:[
 Positioned(top:0,left:0,right:0,height:h*.57,child:const DecoratedBox(decoration:BoxDecoration(gradient:RadialGradient(center:Alignment(0,.35),radius:.59,colors:[Color(0xffc4e7ff),Color(0xff7eb9f2),Color(0x00378ff3)],stops:[0,.48,1])))),
 Positioned(top:h*.255,left:22,right:22,height:h*.20,child:Transform.rotate(angle:-.055,child:Column(mainAxisAlignment:MainAxisAlignment.center,children:[Expanded(child:logoText('RADIOLOGY',43)),Expanded(child:logoText('TRIVIA',44))]))),
 Positioned(top:h*.5824,left:26,right:25,child:Column(children:[
 Text(t('continue'),style:const TextStyle(color:Colors.white,fontSize:18,fontWeight:FontWeight.w500)),const SizedBox(height:15),
 auth('apple',Icons.apple,Colors.black),auth('google',Icons.g_mobiledata,Colors.blue),auth('facebook',Icons.facebook,Colors.blue),
 SizedBox(height:32,child:TextButton(onPressed:onAlternative,style:TextButton.styleFrom(padding:EdgeInsets.zero),child:Text(online?'or sign in with email':t('phone'),style:const TextStyle(color:Color(0xffe4eeff),fontSize:12)))),
 ])),
 Positioned(bottom:36,left:16,right:16,child:Text(online?'Online play requires a verified account.':t('terms'),textAlign:TextAlign.center,style:const TextStyle(color:Color(0xffd5e5ff),fontSize:10))),
 ])));
 }))));
 Widget logoText(String label,double size)=>FittedBox(fit:BoxFit.scaleDown,child:Stack(alignment:Alignment.center,children:[
 for(int i=6;i>=1;i--)Transform.translate(offset:Offset(-i.toDouble()*.45,i.toDouble()*.9),child:Text(label,style:TextStyle(fontSize:size,fontWeight:FontWeight.w900,height:1.04,foreground:Paint()..style=PaintingStyle.stroke..strokeWidth=9..color=const Color(0xff124759)))),
 Text(label,style:TextStyle(fontSize:size,fontWeight:FontWeight.w900,height:1.04,foreground:Paint()..style=PaintingStyle.stroke..strokeWidth=7..color=const Color(0xff008da2),shadows:const [Shadow(color:Colors.black54,offset:Offset(-4,8),blurRadius:6)])),
 Text(label,style:TextStyle(fontSize:size,fontWeight:FontWeight.w900,height:1.04,foreground:Paint()..style=PaintingStyle.stroke..strokeWidth=2..color=const Color(0xffffb966))),
 Text(label,style:TextStyle(fontSize:size,fontWeight:FontWeight.w900,height:1.04,color:Colors.white)),
 ]));
 Widget auth(String key,IconData icon,Color color)=>Padding(padding:const EdgeInsets.only(bottom:14),child:SizedBox(width:double.infinity,height:49,child:FilledButton(onPressed:()=>onProvider(key),style:FilledButton.styleFrom(backgroundColor:Colors.white,foregroundColor:Colors.black,shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(15))),child:Row(children:[if(key=='google')const SizedBox(width:23,height:23,child:CustomPaint(painter:GoogleMark()))else Icon(icon,color:color,size:23),Expanded(child:Text(t(key),textAlign:TextAlign.center,style:const TextStyle(fontWeight:FontWeight.w600,fontSize:16))),const SizedBox(width:23)]))));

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

