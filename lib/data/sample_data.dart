import '../models/inquiry_model.dart';
import '../models/provider_model.dart';
import '../models/user_model.dart';

class SampleData {
  SampleData._();

  static const UserModel defaultResidentUser = UserModel(
    id: 'user_resident_01',
    name: 'Jane Doe',
    email: 'jane@example.com',
    phone: '+1 (555) 234-5678',
    role: UserRole.resident,
    address: 'Springfield',
    avatarInitials: 'JD',
  );

  static const UserModel defaultAdminUser = UserModel(
    id: 'user_admin_01',
    name: 'System Administrator',
    email: 'admin@servicefinder.com',
    phone: '+63 912 000 0000',
    role: UserRole.admin,
    address: 'Central Admin Office',
    avatarInitials: 'AD',
  );

  static List<ProviderModel> getInitialProviders() {
    return [];
  }

  static List<InquiryModel> getInitialInquiries() {
    return [];
  }
}
