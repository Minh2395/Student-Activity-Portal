class ApiConfig {
  ApiConfig._();

  // Chạy trên nền tảng nào thì bỏ comment phần đó

  // Android Emulator
  // static const String baseUrl = "http://10.0.2.2:5157/api";
  //// chạy dotnet run để kiểm tra port rồi thay ở 5157

  // Windows Desktop
  static const String baseUrl = "http://localhost:5157/api";

  // Điện thoại thật
  // static const String baseUrl = "http://192.168.1.10:5000/api";
}
