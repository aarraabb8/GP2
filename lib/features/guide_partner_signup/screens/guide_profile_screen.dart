part of '../guide_partner_signup.dart';

// Original A3 Figma UI preserved.
extension _GuideprofileView on _GuidePartnerSignupScreenState {
  Widget _guideProfile() => Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    _section('PERSONAL INFORMATION'),
    _field('Full name',draft.fullName,'Enter your full name'),
    Padding(padding:const EdgeInsets.only(bottom:14),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Text(_t('Profile photo'),style:TextStyle(fontSize:12,color:_ink,fontWeight:FontWeight.w600)),
      const SizedBox(height:7),_uploadBox(draft.photoName ?? 'Choose a photo to upload',()=>pickDocument('Profile photo',photo:true)),
      _note('This becomes your public profile photo.'),
    ])),
    _field('Short bio',draft.bio,'A short introduction about yourself',lines:3),
    const SizedBox(height:6),_section('GUIDE EXPERTISE'),
    _field('Languages spoken',draft.languages,'Arabic, English'),
    _field('Specialties',draft.specialties,'Hiking, history, local culture'),
  ]);
}
