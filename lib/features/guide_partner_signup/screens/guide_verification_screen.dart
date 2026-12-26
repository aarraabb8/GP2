part of '../guide_partner_signup.dart';

// Original A3 Figma UI preserved.
extension _GuidedocumentsView on _GuidePartnerSignupScreenState {
  Widget _guideDocuments() => Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    _section('IDENTITY AND PORTFOLIO'),
    _document('National ID'),_document('Portfolio photos or videos'),
    _document('Tourist guide licence',required:false),
    _document('Certifications',required:false),
    _note('An admin reviews your application. You can publish trips after approval.'),
  ]);
}
