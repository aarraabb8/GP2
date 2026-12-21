part of '../guide_partner_signup.dart';

// Original A3 Figma UI preserved.
extension _GuideservicesView on _GuidePartnerSignupScreenState {
  Widget _guideServices() => Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    _section('WHAT DO YOU OFFER?'),
    ...['Guided experiences','Local food experiences','Transport service'].map((service) =>
      Padding(padding:const EdgeInsets.only(bottom:9),child:InkWell(onTap:()=>_refresh(() {
        if (!draft.services.add(service)) draft.services.remove(service);
      }),child:Container(padding:const EdgeInsets.all(13),decoration:BoxDecoration(color:JsPalette.surface,
        border:Border.all(color:_line),borderRadius:BorderRadius.circular(12)),child:Row(children:[
        Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Text(_t(service),style:TextStyle(fontSize:12,fontWeight:FontWeight.w600,color:_ink)),
          Text(_t(service == 'Guided experiences' ? 'Personalized trips & local guiding' :
            service == 'Local food experiences' ? 'Cultural and traditional cuisine' : 'Optional additional service'),
            style:TextStyle(fontSize:10,color:_muted)),
        ])),Icon(draft.services.contains(service) ? Icons.check_circle : Icons.circle,
          color:draft.services.contains(service) ? _ink : _line,size:19),
      ]))))),
    _note('You can add service details and prices when you create your trip listings.'),
    const SizedBox(height:20),_section('AVAILABILITY'),
    _field('Preferred guiding area',draft.preferredArea,'Petra, Wadi Rum, Ajloun...'),
    _field('Languages for trips',draft.tripLanguages,'Select your languages'),
  ]);
}
