part of '../guide_partner_signup.dart';

// Original A3 Figma UI preserved.
extension _PartnerlistingView on _GuidePartnerSignupScreenState {
  bool get _offersFood => draft.partnerKind == PartnerKind.foodVendor || draft.partnerKind == PartnerKind.homeCook;

  Widget _partnerListing() => Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    _section('SERVICE INFORMATION'),
    _field('Service title',draft.serviceTitle,_offersFood?'Home-cooked mansaf':'Private driver in Petra'),
    _field('Service description',draft.serviceDescription,'What is included in your service?',lines:3),
    _field('Price (JOD)',draft.price,'Enter your price',keyboard:const TextInputType.numberWithOptions(decimal:true)),
    _field('Pricing unit',draft.pricingUnit,_offersFood?'Per plate / per person':'Per trip / per person / per hour'),
    _note('These details go to the admin with your documents. Travellers do not see them yet.'),
  ]);
}
