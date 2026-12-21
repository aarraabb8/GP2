part of '../guide_partner_signup.dart';

// Original A3 Figma UI preserved.
extension _PartnertypeView on _GuidePartnerSignupScreenState {
  Widget _partnerType() => Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    _section('WHAT DO YOU OFFER?'),
    ...PartnerKind.values.map((kind) {
      final title = switch(kind) {
        PartnerKind.transportCompany => 'Transport company',
        PartnerKind.independentDriver => 'Independent driver',
        PartnerKind.foodVendor => 'Food vendor',
        PartnerKind.homeCook => 'Home cook',
      };
      final sub = switch(kind) {
        PartnerKind.transportCompany => 'Fleet and professional drivers',
        PartnerKind.independentDriver => 'Own vehicle',
        PartnerKind.foodVendor => 'Registered kitchen or restaurant',
        PartnerKind.homeCook => 'Home kitchen',
      };
      return Padding(padding:const EdgeInsets.only(bottom:9),child:InkWell(
        onTap:()=>_refresh(() { draft.partnerKind = kind; draft.documents.clear(); }),
        child:Container(padding:const EdgeInsets.all(13),decoration:BoxDecoration(color:JsPalette.surface,
          border:Border.all(color:_line),borderRadius:BorderRadius.circular(12)),child:Row(children:[
          Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
            Text(_t(title),style:TextStyle(fontSize:12,color:_ink,fontWeight:FontWeight.w600)),
            Text(_t(sub),style:TextStyle(fontSize:10,color:_muted)),
          ])),Icon(draft.partnerKind == kind ? Icons.check_circle : Icons.circle,
            size:19,color:draft.partnerKind == kind ? _ink : _line),
        ]))));
    }),
    _note('You will only be asked for documents relevant to your selected service type.'),
  ]);
}
