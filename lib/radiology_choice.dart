import 'package:flutter/material.dart';

/// Explicit typography and accessible button semantics, independent of Material chip defaults.
class RadChoice extends StatelessWidget {
 final String label;final bool selected;final VoidCallback? onTap;final bool onBlue;
 const RadChoice(this.label,{super.key,required this.selected,required this.onTap,this.onBlue=false});
 @override Widget build(BuildContext context)=>Semantics(button:true,selected:selected,child:Material(
 color:selected?const Color(0xff5264df):onBlue?Colors.white.withValues(alpha:.15):const Color(0xffedf2fb),
 shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(12),side:BorderSide(color:onBlue?Colors.white38:const Color(0xffdbe5f6))),
 child:InkWell(borderRadius:BorderRadius.circular(12),onTap:onTap,child:ConstrainedBox(constraints:const BoxConstraints(minHeight:44),child:Padding(padding:const EdgeInsets.symmetric(horizontal:10,vertical:10),child:Center(widthFactor:1,child:Text(label,textAlign:TextAlign.center,style:TextStyle(fontFamily:'Poppins',fontSize:12,fontWeight:FontWeight.w500,color:selected||onBlue?Colors.white:const Color(0xff21365a)))))))));
}
