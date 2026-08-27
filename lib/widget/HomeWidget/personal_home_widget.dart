import 'dart:io';
import 'package:appuniparthenope/app_localizations.dart';
import 'package:appuniparthenope/main.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';

/// Hero della home studente: proporzioni del prototipo, foto in alto a destra
/// e anello giallo istituzionale sempre visibile.
class PersonalCardUser extends StatelessWidget {
  static const String heroTag = 'personal-profile-card-hero';
  final VoidCallback onTap;
  final String firstName;
  final String lastName;
  final String? identificativoLabel;
  final String? id;
  final String? profileImage;
  const PersonalCardUser({super.key,required this.onTap,required this.firstName,required this.lastName,this.identificativoLabel,this.id,this.profileImage});

  ImageProvider<Object> _image() {
    final valid = profileImage != null && profileImage!.trim().isNotEmpty;
    if (!valid) return const AssetImage('assets/user_profile_default.jpg');
    if (kIsWeb) {
      return NetworkImage(profileImage!);
    }
    return FileImage(File(profileImage!));
  }

  @override
  Widget build(BuildContext context) => Hero(
    tag: heroTag,
    child: Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(0),
        child: Ink(
          width: double.infinity,
          height: 150,
          padding: const EdgeInsets.fromLTRB(16,18,16,16),
          decoration: const BoxDecoration(gradient: LinearGradient(begin:Alignment.topLeft,end:Alignment.bottomRight,colors:[Color(0xFF12405F),Color(0xFF1B4D72),Color(0xFF4A8FBE)])),
          child: Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
            Row(crossAxisAlignment:CrossAxisAlignment.start,children:[
              Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
                Text(AppLocalizations.of(context).translate('home_greeting_evening').toUpperCase(),style:TextStyle(fontSize:9,letterSpacing:1.5,fontWeight:FontWeight.w800,color:AppColors.primaryMidColor)),
                const SizedBox(height:4),
                Text('$firstName $lastName',maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(fontFamily:'serif',fontSize:24,fontWeight:FontWeight.w700,color:Colors.white)),
              ])),
              Container(padding:const EdgeInsets.all(3),decoration:BoxDecoration(shape:BoxShape.circle,border:Border.all(color:AppColors.detailsColor,width:3),boxShadow:[BoxShadow(color:Colors.black.withValues(alpha:.18),blurRadius:12,offset:const Offset(0,5))]),child:CircleAvatar(radius:25,backgroundColor:Colors.white,backgroundImage:_image())),
            ]),
            const Spacer(),
            Container(padding:const EdgeInsets.symmetric(horizontal:12,vertical:7),decoration:BoxDecoration(color:Colors.white.withValues(alpha:.13),borderRadius:BorderRadius.circular(18),border:Border.all(color:Colors.white.withValues(alpha:.18))),child:Row(children:[
              Expanded(child:Text('${identificativoLabel ?? AppLocalizations.of(context).translate('home_id_label')} ${id ?? ''}',maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(fontSize:11,fontWeight:FontWeight.w700,color:Colors.white))),
              const Icon(Icons.chevron_right_rounded,color:Colors.white,size:18),
            ])),
          ]),
        ),
      ),
    ),
  );
}
