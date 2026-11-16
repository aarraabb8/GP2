part of '../guide_partner_signup.dart';

// Original A3 Figma UI preserved.
extension _PartnercontactView on _GuidePartnerSignupScreenState {
  Widget _partnerContact() => Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    _section('BUSINESS INFORMATION'),
    _field('Contact name',draft.contactName,'Enter your full name'),
    _field('Phone number',draft.phone,'+962 7X XXX XXXX',keyboard:TextInputType.phone),
    _field('Email address',draft.email,'name@example.com',keyboard:TextInputType.emailAddress),
    _field('Service or business name',draft.businessName,'Enter the service name'),
    _field('Operating area',draft.operatingArea,'Amman, Petra, Wadi Rum...'),
  ]);
}
