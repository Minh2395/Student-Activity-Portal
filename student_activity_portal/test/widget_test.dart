import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:student_activity_portal/data/datasources/remote/api_config.dart';
import 'package:student_activity_portal/data/models/activity.dart';
import 'package:student_activity_portal/data/models/registration.dart';
import 'package:student_activity_portal/main.dart';

void main() {
  test('ApiConfig loads baseUrl from .env', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await dotenv.load(fileName: '.env');

    expect(ApiConfig.baseUrl, isNotEmpty);
    expect(ApiConfig.baseUrl, contains(':5157/api'));
  });

  test('ActivityModel and RegistrationModel parse JSON', () {
    final activity = ActivityModel.fromJson({
      'activityId': 1,
      'categoryId': 2,
      'categoryName': 'Học thuật',
      'organizerId': 1,
      'activityName': 'Cuộc thi Lập trình ICPC',
      'startTime': '2026-12-10T08:00:00',
      'endTime': '2026-12-10T12:00:00',
      'registrationDeadline': '2026-12-08T23:59:00',
      'maxParticipants': 80,
      'currentParticipants': 12,
      'status': 'Published',
      'createdAt': '2026-12-03T10:00:00',
    });
    expect(activity.categoryName, 'Học thuật');
    expect(activity.currentParticipants, 12);

    final reg = RegistrationModel.fromJson({
      'registrationId': 10,
      'studentId': 1,
      'studentCode': '2024001',
      'studentName': 'Trần Minh Anh',
      'activityId': 1,
      'activityName': 'Cuộc thi Lập trình ICPC',
      'registeredAt': '2026-12-03T12:00:00',
      'status': 'Pending',
    });
    expect(reg.studentCode, '2024001');
    expect(reg.status, 'Pending');
  });

  testWidgets('MainNavigationPage displays Hoạt động and Sinh viên tabs', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const StudentActivityPortalApp());
    expect(find.text('Hoạt động'), findsOneWidget);
    expect(find.text('Sinh viên'), findsOneWidget);
  });
}
