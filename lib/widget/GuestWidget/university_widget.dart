import 'package:appuniparthenope/app_localizations.dart';
import 'package:appuniparthenope/main.dart';
import 'package:appuniparthenope/widget/GuestWidget/uni_details_widget.dart';
import 'package:flutter/material.dart';

class UniversityInfo {
  final String nome;
  final String descrizione;
  final String indirizzo;
  final List<String> immagini;
  UniversityInfo({required this.nome,required this.descrizione,required this.indirizzo,required this.immagini});
}

/// Card campus con proporzioni fisse del prototipo: immagine 100% visibile,
/// titolo e indirizzo nello stesso riquadro.
class UniversityCardWidget extends StatelessWidget {
  final UniversityInfo universityInfo;
  const UniversityCardWidget({super.key,required this.universityInfo});
  @override Widget build(BuildContext context)=>Material(
    color:Colors.white,
    borderRadius:BorderRadius.circular(17),
    clipBehavior:Clip.antiAlias,
    child:InkWell(
      onTap:()=>_showUniversityDetail(context,universityInfo),
      child:Container(
        decoration:BoxDecoration(border:Border.all(color:AppColors.lineColor),borderRadius:BorderRadius.circular(17),boxShadow:[BoxShadow(color:AppColors.inkColor.withValues(alpha:.07),blurRadius:14,offset:const Offset(0,7))]),
        child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Expanded(flex:5,child:SizedBox(width:double.infinity,child:Image.asset(universityInfo.immagini.first,fit:BoxFit.cover,errorBuilder:(_,__,___)=>ColoredBox(color:AppColors.primaryPaleColor,child:Icon(Icons.location_city_rounded,color:AppColors.primaryDarkColor))))),
          Expanded(flex:4,child:Padding(padding:const EdgeInsets.fromLTRB(10,9,8,8),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
            Text(universityInfo.nome,maxLines:2,overflow:TextOverflow.ellipsis,style:TextStyle(fontFamily:'serif',fontSize:12.5,height:1.1,fontWeight:FontWeight.w800,color:AppColors.inkColor)),
            const SizedBox(height:4),
            Text(universityInfo.indirizzo,maxLines:2,overflow:TextOverflow.ellipsis,style:TextStyle(fontSize:9,height:1.2,color:AppColors.inkSoft)),
            const Spacer(),
            Row(children:[Icon(Icons.location_on_outlined,size:12,color:AppColors.primaryDarkColor),SizedBox(width:3),Text(AppLocalizations.of(context).translate('directions_label'),style:TextStyle(fontSize:9,fontWeight:FontWeight.w800,color:AppColors.primaryDarkColor))]),
          ]))),
        ]),
      ),
    ),
  );
  void _showUniversityDetail(BuildContext context,UniversityInfo info)=>showModalBottomSheet(context:context,isScrollControlled:true,backgroundColor:AppColors.primaryDarkColor,shape:const RoundedRectangleBorder(borderRadius:BorderRadius.vertical(top:Radius.circular(25))),builder:(_)=>FractionallySizedBox(heightFactor:.82,child:UniversityDetailWidget(universityInfo:info)));
}
