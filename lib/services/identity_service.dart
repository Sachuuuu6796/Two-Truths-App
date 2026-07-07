import 'package:shared_preferences/shared_preferences.dart';

class Identity {
  final String spaceCode;
  final String role;  // 'A' or 'B'
  final String name;

  const Identity({
    required this.spaceCode,
    required this.role,
    required this.name,
  });
}

class IdentityService {
  static const _keyCode = 'space_code';
  static const _keyRole = 'space_role';
  static const _keyName = 'space_name';

  Future<Identity?> load() async {
    final prefs = await SharedPreferences.getInstance();
    final code = prefs.getString(_keyCode);
    final role = prefs.getString(_keyRole);
    final name = prefs.getString(_keyName);
    if (code == null || role == null || name == null) return null;
    return Identity(spaceCode: code, role: role, name: name);
  }

  Future<void> save(Identity identity) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyCode, identity.spaceCode);
    await prefs.setString(_keyRole, identity.role);
    await prefs.setString(_keyName, identity.name);
  }

  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyCode);
    await prefs.remove(_keyRole);
    await prefs.remove(_keyName);
  }
}
