part of '../guide_partner_signup.dart';

enum SignupRole { guide, partner }
enum ApplicationStatus { editing, pending, changesRequested }
enum PartnerKind { transportCompany, independentDriver, foodVendor, homeCook }

class SignupDraft {
  SignupDraft(this.role);
  final SignupRole role;
  final fullName = TextEditingController();
  final bio = TextEditingController();
  final languages = TextEditingController();
  final specialties = TextEditingController();
  final preferredArea = TextEditingController();
  final tripLanguages = TextEditingController();
  final contactName = TextEditingController();
  final phone = TextEditingController();
  final email = TextEditingController();
  final businessName = TextEditingController();
  final operatingArea = TextEditingController();
  final serviceTitle = TextEditingController();
  final serviceDescription = TextEditingController();
  final price = TextEditingController();
  final pricingUnit = TextEditingController();
  final Map<String, PlatformFile> documents = {};
  final Set<String> services = {'Guided experiences'};
  PartnerKind partnerKind = PartnerKind.independentDriver;
  ApplicationStatus status = ApplicationStatus.editing;
  String adminFeedback = 'Please upload a clearer document.';
  String? photoName;
  PlatformFile? photo;

  void dispose() {
    for (final c in [fullName,bio,languages,specialties,preferredArea,tripLanguages,
      contactName,phone,email,businessName,operatingArea,serviceTitle,
      serviceDescription,price,pricingUnit]) { c.dispose(); }
  }
}

