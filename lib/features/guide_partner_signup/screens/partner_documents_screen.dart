part of '../guide_partner_signup.dart';

// Original A3 Figma UI preserved.
extension _PartnerdocumentsView on _GuidePartnerSignupScreenState {
  Widget _partnerDocuments() {
    final driving = draft.partnerKind == PartnerKind.independentDriver ||
      draft.partnerKind == PartnerKind.transportCompany;
    return Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      _section(driving ? 'FOR TRANSPORT PROVIDERS' : 'FOR FOOD PROVIDERS'),
      _document('National ID'),
      if (driving) ...[
        _document('Driver license'),_document('Vehicle registration'),_document('Vehicle insurance'),
      ] else ...[
        _document('Business registration',required:false),
        _document('Food safety certificate',required:false),
      ],
      _note(driving ? 'Food partners: show business or food-safety documents when required by the admin.' :
        'Food partners may be asked for business or food-safety documents by the admin.'),
    ]);
  }
}
