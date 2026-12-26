part of '../guide_partner_signup.dart';

// Original A3 Figma UI preserved.
extension _PartnerlistingView on _GuidePartnerSignupScreenState {
  Widget _partnerListing() => Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    _section('SERVICE INFORMATION'),
    _field('Service title',draft.serviceTitle,'Private driver in Petra'),
    _field('Service description',draft.serviceDescription,'What is included in your service?',lines:3),
    _field('Price (JOD)',draft.price,'Enter your price',keyboard:const TextInputType.numberWithOptions(decimal:true)),
    _field('Pricing unit',draft.pricingUnit,'Per trip / per person / per hour'),
    _note('These service details are not sent with the application yet. The admin reviews your contact details and documents.'),
  ]);
}
