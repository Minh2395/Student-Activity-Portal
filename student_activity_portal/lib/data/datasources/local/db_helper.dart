import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class DbHelper {
  DbHelper._init();
  static final DbHelper instance = DbHelper._init();
  Database? _database;

  static void ensureFfiInitialized() {
    if (!kIsWeb &&
        (Platform.isWindows || Platform.isLinux || Platform.isMacOS)) {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    }
  }

  @visibleForTesting
  Future<void> initInMemoryForTest() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfiNoIsolate;
    if (_database != null && _database!.isOpen) {
      await _database!.close();
    }
    _database = await databaseFactoryFfiNoIsolate.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        version: 1,
        onConfigure: (db) async {
          await db.execute('PRAGMA foreign_keys = ON');
        },
        onCreate: (db, version) => _createDb(db),
      ),
    );
  }

  @visibleForTesting
  Future<void> closeForTest() async {
    if (_database != null && _database!.isOpen) {
      await _database!.close();
    }
    _database = null;
  }

  Future<void> _createDb(Database db) async {
    await db.execute('''
    CREATE TABLE Users (
      UserId INTEGER PRIMARY KEY AUTOINCREMENT,
      Username TEXT NOT NULL UNIQUE,
      PasswordHash TEXT NOT NULL,
      Email TEXT NOT NULL UNIQUE,
      FullName TEXT NOT NULL,
      PhoneNumber TEXT,
      Role TEXT NOT NULL DEFAULT 'Student' CHECK (Role IN ('Admin', 'Organizer', 'Student')),
      IsActive INTEGER NOT NULL DEFAULT 1,
      CreatedAt TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
    );
    ''');

    await db.execute('''
    CREATE TABLE Students (
      StudentId INTEGER PRIMARY KEY AUTOINCREMENT,
      UserId INTEGER NOT NULL UNIQUE REFERENCES Users(UserId),
      StudentCode TEXT NOT NULL UNIQUE,
      ClassName TEXT,
      Major TEXT
    );
    ''');

    await db.execute('''
    CREATE TABLE ActivityCategories (
      CategoryId INTEGER PRIMARY KEY AUTOINCREMENT,
      CategoryName TEXT NOT NULL UNIQUE,
      Description TEXT
    );
    ''');

    await db.execute('''
    CREATE TABLE Activities (
      ActivityId INTEGER PRIMARY KEY AUTOINCREMENT,
      CategoryId INTEGER NOT NULL REFERENCES ActivityCategories(CategoryId),
      OrganizerId INTEGER NOT NULL REFERENCES Users(UserId),
      ActivityName TEXT NOT NULL,
      Description TEXT,
      Location TEXT,
      StartTime TEXT NOT NULL,
      EndTime TEXT NOT NULL,
      RegistrationDeadline TEXT NOT NULL,
      MaxParticipants INTEGER NOT NULL CHECK (MaxParticipants > 0),
      Status TEXT NOT NULL DEFAULT 'Draft' CHECK (Status IN ('Cancelled', 'Completed', 'Ongoing', 'Published', 'Draft')),
      CreatedAt TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
      Image TEXT,
      IsCharged INTEGER
    );
    ''');

    await db.execute('''
    CREATE TABLE ActivityImages (
      ImageId INTEGER PRIMARY KEY AUTOINCREMENT,
      ActivityId INTEGER NOT NULL REFERENCES Activities(ActivityId) ON DELETE CASCADE,
      ImagePath TEXT NOT NULL,
      CreatedAt TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
    );
    ''');

    await db.execute('''
    CREATE TABLE Registrations (
      RegistrationId INTEGER PRIMARY KEY AUTOINCREMENT,
      StudentId INTEGER NOT NULL REFERENCES Students(StudentId),
      ActivityId INTEGER NOT NULL REFERENCES Activities(ActivityId),
      RegisteredAt TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
      Status TEXT NOT NULL DEFAULT 'Pending' CHECK (Status IN ('Pending', 'Approved', 'Rejected', 'Attended')),
      isPayed INTEGER NOT NULL DEFAULT 0,
      UNIQUE(StudentId, ActivityId)
    );
    ''');

    await db.execute('''
    CREATE TABLE Notifications (
      NotificationId INTEGER PRIMARY KEY AUTOINCREMENT,
      Title TEXT NOT NULL,
      Content TEXT NOT NULL,
      CreatedAt TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
    );
    ''');

    await db.execute('''
    CREATE TABLE NotificationRecipients (
      NotificationRecipientId INTEGER PRIMARY KEY AUTOINCREMENT,
      NotificationId INTEGER NOT NULL REFERENCES Notifications(NotificationId),
      UserId INTEGER NOT NULL REFERENCES Users(UserId),
      IsRead INTEGER NOT NULL DEFAULT 0,
      ReadAt TEXT,
      UNIQUE(NotificationId, UserId)
    );
    ''');

    // Seed data from StudentActivityPortal.sql
    await db.execute('''
    INSERT INTO Users (UserId, Username, PasswordHash, Email, FullName, PhoneNumber, Role, IsActive, CreatedAt) VALUES
    (1, 'admin', '123456', 'admin@portal.edu.vn', 'Nguyễn Văn Quản Trị', '0901000001', 'Admin', 1, '2026-12-03T19:18:53.6366667'),
    (2, 'sv001', '123456', 'sv001@student.edu.vn', 'Trần Minh Anh', '0901000002', 'Student', 1, '2026-12-03T19:18:53.6366667'),
    (3, 'sv002', '123456', 'sv002@student.edu.vn', 'Lê Hoàng Nam', '0901000003', 'Student', 1, '2026-12-03T19:18:53.6366667'),
    (6, 'QuangLy', 'AQAAAAIAAYagAAAAEHeIf9/a5i4IJ76U/67bIyfUsFPixo50xh7tkridEILKfoNVxM7XRiPe53tDG6H6aw==', 'quanglypth@gmail.com', 'Bùi Ngô Quang Lý', '0838445360', 'Student', 0, '2026-12-05T20:15:00.3207823'),
    (7, 'admin_cntt', '\$2a\$11\$XCt8pDA.muK3s.zqmZWyxO1MNenJoCqCtfXGJNxm5ssortI/x.zcK', 'admin.cntt@portal.local', 'Quản trị viên Khoa CNTT', NULL, 'Admin', 1, '2026-12-08T16:03:48.7389636');
    ''');

    await db.execute('''
    INSERT INTO Students (StudentId, UserId, StudentCode, ClassName, Major) VALUES
    (1, 2, '2024001', 'CNTT-K18A', 'Công nghệ thông tin'),
    (2, 3, '2024002', 'KTPM-K18B', 'Kỹ thuật phần cứng'),
    (5, 6, '1250080112', '12_ĐH_CNPM2', 'Công nghệ thông tin');
    ''');

    await db.execute('''
    INSERT INTO ActivityCategories (CategoryId, CategoryName, Description) VALUES
    (1, 'Học thuật & Nghiên cứu', 'Hội thảo, cuộc thi học thuật, nghiên cứu khoa học'),
    (2, 'Tình nguyện & Cộng đồng', 'Hoạt động thiện nguyện, hiến máu, bảo vệ môi trường'),
    (3, 'Văn hóa & Thể thao', 'Giải thể thao, văn nghệ sinh viên'),
    (4, 'Hoạt động Đoàn - Hội', 'Sinh hoạt chi đoàn, đại hội, phong trào thanh niên Khoa CNTT'),
    (5, 'Cuộc thi Lập trình', 'Olympic Tin học, Hackathon, ICPC cấp Khoa & Trường');
    ''');

    await db.execute('''
    INSERT INTO Activities (ActivityId, CategoryId, OrganizerId, ActivityName, Description, Location, StartTime, EndTime, RegistrationDeadline, MaxParticipants, Status, CreatedAt, Image, IsCharged) VALUES
    (3, 1, 1, 'Workshop Flutter & .NET 9', 'Thực hành xây dựng ứng dụng đa nền tảng', 'Hội trường A1', '2026-12-10T19:19:05.4533333', '2026-12-10T22:19:05.4533333', '2026-12-08T19:19:05.4533333', 100, 'Published', '2026-12-03T19:19:05.4533333', NULL, NULL),
    (4, 2, 1, 'Ngày hội Hiến máu Nhân đạo', 'Hiến máu tình nguyện đợt 1 năm học mới', 'Sảnh nhà B', '2026-12-17T19:19:05.4533330', '2026-12-18T00:19:05.4533330', '2026-12-15T19:19:05.4533330', 200, 'Published', '2026-12-03T19:19:05.4533333', NULL, 1),
    (5, 5, 1, 'Olympic Tin học Khoa CNTT 2026', 'Cuộc thi thuật toán & lập trình dành cho sinh viên CNTT', 'Phòng Lab C201', '2026-12-13T20:15:56.8800000', '2026-12-14T00:15:56.8800000', '2026-12-11T20:15:56.8800000', 80, 'Published', '2026-12-03T20:15:56.8800000', NULL, 1),
    (6, 4, 1, 'Hội nghị Sinh viên 5 Tốt Khoa CNTT', 'Tuyên dương và định hướng rèn luyện đoàn viên Khoa CNTT', 'Hội trường E1', '2026-12-09T20:15:56.8800000', '2026-12-09T23:15:56.8800000', '2026-12-07T20:15:56.8800000', 150, 'Published', '2026-12-03T20:15:56.8800000', NULL, NULL),
    (7, 1, 1, 'Seminar: Kiến trúc Microservices với .NET 9', 'Chia sẻ kinh nghiệm thực chiến từ cựu sinh viên IT', 'Phòng A302', '2026-12-15T20:15:56.8800000', '2026-12-15T22:15:56.8800000', '2026-12-13T20:15:56.8800000', 120, 'Published', '2026-12-03T20:15:56.8800000', NULL, NULL);
    ''');

    await db.execute('''
    INSERT INTO Registrations (RegistrationId, StudentId, ActivityId, RegisteredAt, Status, isPayed) VALUES
    (3, 1, 3, '2026-12-03T19:19:05.4600000', 'Approved', 0),
    (4, 2, 5, '2026-12-03T20:15:56.8833333', 'Pending', 0),
    (5, 1, 6, '2026-12-03T20:15:56.8833333', 'Approved', 0),
    (7, 1, 7, '2026-12-10T09:43:39.6350675', 'Pending', 0),
    (8, 1, 4, '2026-12-10T11:07:42.7324283', 'Pending', 0);
    ''');

    await db.execute('''
    INSERT INTO Notifications (NotificationId, Title, Content, CreatedAt) VALUES
    (1, 'Chào mừng đến với Cổng Hoạt Động Sinh Viên', 'Hệ thống đã sẵn sàng cho học kỳ mới.', '2026-12-03T19:18:40.0833333'),
    (2, 'Mở đăng ký Workshop Flutter & .NET 9', 'Sinh viên đăng ký trước ngày hết hạn để tham gia.', '2026-12-03T19:18:40.0833333');
    ''');

    await db.execute('''
    INSERT INTO NotificationRecipients (NotificationId, UserId, IsRead) VALUES
    (1, 2, 0),
    (1, 3, 0),
    (2, 2, 0),
    (2, 3, 0);
    ''');
  }

  Future<Database> _initDb() async {
    ensureFfiInitialized();
    final path = join(await getDatabasesPath(), 'student_activity_portal.db');
    return await openDatabase(
      path,
      version: 1,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (db, version) => _createDb(db),
    );
  }

  Future<Database> get database async {
    _database ??= await _initDb();
    return _database!;
  }
}
