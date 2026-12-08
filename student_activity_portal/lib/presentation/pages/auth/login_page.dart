import 'package:flutter/material.dart';

import '../../../business/providers/auth_provider.dart';
import '../../../main.dart';
import 'register_page.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  final _usernameFocusNode = FocusNode();

  bool _obscurePassword = true;
  bool _rememberMe = true;
  bool _showSuggestions = false;
  List<SavedAccount> _savedAccounts = [];

  @override
  void initState() {
    super.initState();
    _loadSavedData();
    _usernameFocusNode.addListener(() {
      if (!mounted) return;
      if (_usernameFocusNode.hasFocus && _savedAccounts.isNotEmpty) {
        setState(() => _showSuggestions = true);
      }
    });
    _usernameController.addListener(() {
      if (!mounted) return;
      setState(() {});
    });
  }

  Future<void> _loadSavedData() async {
    final remember = await AuthProvider.instance.getRememberMePreference();
    final accounts = await AuthProvider.instance.loadSavedAccounts();
    if (!mounted) return;
    setState(() {
      _rememberMe = remember;
      _savedAccounts = accounts;
    });
  }

  void _selectAccount(SavedAccount account) {
    _usernameController.text = account.username;
    _passwordController.text = account.password;
    setState(() {
      _showSuggestions = false;
    });
    _usernameFocusNode.unfocus();
  }

  Future<void> _removeAccount(SavedAccount account) async {
    await AuthProvider.instance.removeSavedAccount(account.username);
    final updated = await AuthProvider.instance.loadSavedAccounts();
    if (!mounted) return;
    setState(() {
      _savedAccounts = updated;
      _showSuggestions = _usernameFocusNode.hasFocus && updated.isNotEmpty;
    });
  }

  @override
  void dispose() {
    _usernameFocusNode.dispose();
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _showSuggestions = false);

    final auth = AuthProvider.instance;
    final success = await auth.login(
      _usernameController.text.trim(),
      _passwordController.text,
      rememberMe: _rememberMe,
    );

    if (!mounted) return;

    if (success) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const MainNavigationPage()),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(auth.errorMessage ?? 'Đăng nhập thất bại'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  List<SavedAccount> get _filteredAccounts {
    final query = _usernameController.text.trim().toLowerCase();
    if (query.isEmpty) return _savedAccounts;
    final matched = _savedAccounts
        .where((a) => a.username.toLowerCase().contains(query))
        .toList();
    return matched.isNotEmpty ? matched : _savedAccounts;
  }

  @override
  Widget build(BuildContext context) {
    final suggestions = _filteredAccounts;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Đăng nhập - Khoa CNTT'),
        centerTitle: true,
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Icon(
                  Icons.school,
                  size: 64,
                  color: Colors.blue,
                ),
                const SizedBox(height: 12),
                const Text(
                  'Cổng Hoạt Động Học Thuật',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 28),
                TextFormField(
                  controller: _usernameController,
                  focusNode: _usernameFocusNode,
                  onTap: () {
                    if (_savedAccounts.isNotEmpty) {
                      setState(() => _showSuggestions = true);
                    }
                  },
                  decoration: InputDecoration(
                    labelText: 'Tên đăng nhập',
                    prefixIcon: const Icon(Icons.person),
                    border: const OutlineInputBorder(),
                    suffixIcon: _savedAccounts.isNotEmpty
                        ? IconButton(
                            icon: Icon(
                              _showSuggestions
                                  ? Icons.expand_less
                                  : Icons.expand_more,
                            ),
                            tooltip: 'Tài khoản đã lưu',
                            onPressed: () {
                              setState(
                                () => _showSuggestions = !_showSuggestions,
                              );
                            },
                          )
                        : null,
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Vui lòng nhập tên đăng nhập';
                    }
                    return null;
                  },
                ),
                if (_showSuggestions && suggestions.isNotEmpty)
                  Material(
                    elevation: 4,
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      margin: const EdgeInsets.only(top: 4),
                      decoration: BoxDecoration(
                        color: Theme.of(context).cardColor,
                        border: Border.all(color: Colors.grey.shade300),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: suggestions.map((account) {
                          return ListTile(
                            dense: true,
                            leading: const Icon(Icons.history, size: 20),
                            title: Text(account.username),
                            subtitle: const Text('Tài khoản đã lưu'),
                            trailing: IconButton(
                              icon: const Icon(Icons.close, size: 18),
                              tooltip: 'Xóa gợi ý',
                              onPressed: () => _removeAccount(account),
                            ),
                            onTap: () => _selectAccount(account),
                          );
                        }).toList(),
                      ),
                    ),
                  ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _passwordController,
                  obscureText: _obscurePassword,
                  onTap: () {
                    if (_showSuggestions) {
                      setState(() => _showSuggestions = false);
                    }
                  },
                  decoration: InputDecoration(
                    labelText: 'Mật khẩu',
                    prefixIcon: const Icon(Icons.lock),
                    border: const OutlineInputBorder(),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscurePassword
                            ? Icons.visibility
                            : Icons.visibility_off,
                      ),
                      onPressed: () {
                        setState(() => _obscurePassword = !_obscurePassword);
                      },
                    ),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Vui lòng nhập mật khẩu';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 8),
                CheckboxListTile(
                  value: _rememberMe,
                  onChanged: (val) => setState(() => _rememberMe = val ?? true),
                  title: const Text('Nhớ mật khẩu'),
                  controlAffinity: ListTileControlAffinity.leading,
                  contentPadding: EdgeInsets.zero,
                ),
                const SizedBox(height: 16),
                ListenableBuilder(
                  listenable: AuthProvider.instance,
                  builder: (context, _) {
                    final isLoading = AuthProvider.instance.isLoading;
                    return ElevatedButton(
                      onPressed: isLoading ? null : _handleLogin,
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      child: isLoading
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text(
                              'Đăng nhập',
                              style: TextStyle(fontSize: 16),
                            ),
                    );
                  },
                ),
                const SizedBox(height: 12),
                TextButton(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const RegisterPage()),
                    );
                  },
                  child: const Text('Chưa có tài khoản? Đăng ký ngay'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}