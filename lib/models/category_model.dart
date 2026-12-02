import 'package:material_ui/material_ui.dart';

class ServiceCategory {
  final String id;
  final String title;
  final String description;
  final IconData icon;
  final Color accentColor;

  const ServiceCategory({
    required this.id,
    required this.title,
    required this.description,
    required this.icon,
    required this.accentColor,
  });

  static const String homeRepair = 'Home Repair and Maintenance';
  static const String personalHousehold = 'Personal and Household Services';
  static const String professionalTutoring =
      'Professional Services and Tutoring';

  static const List<String> allCategoryNames = [
    homeRepair,
    personalHousehold,
    professionalTutoring,
  ];

  static const List<ServiceCategory> categories = [
    ServiceCategory(
      id: 'cat_home_repair',
      title: homeRepair,
      description: 'Plumbing, electrical, handyman, HVAC, painting & repairs',
      icon: Icons.home_repair_service_rounded,
      accentColor: Color(0xFF0D2C54),
    ),
    ServiceCategory(
      id: 'cat_personal_household',
      title: personalHousehold,
      description:
          'Cleaning, laundry, cooking, childcare, gardening & wellness',
      icon: Icons.cleaning_services_rounded,
      accentColor: Color(0xFF0D9488),
    ),
    ServiceCategory(
      id: 'cat_professional_tutoring',
      title: professionalTutoring,
      description:
          'Academic tutoring, IT support, tax advice, coaching & language',
      icon: Icons.school_rounded,
      accentColor: Color(0xFF4F46E5),
    ),
  ];

  static ServiceCategory getByCategoryName(String name) {
    return categories.firstWhere(
      (c) => c.title.toLowerCase() == name.toLowerCase(),
      orElse: () => categories.first,
    );
  }
}
