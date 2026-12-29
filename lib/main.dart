import 'package:flutter/material.dart';

import 'auth_service.dart';

void main() {
  runApp(MyApp(authService: AuthService()));
}

class MyApp extends StatefulWidget {
  const MyApp({super.key, required this.authService});

  final AuthService authService;

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  String? _sessionCode;
  String? _username;

  @override
  void dispose() {
    widget.authService.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const blue = Color(0xFF2563EB);

    return MaterialApp(
      title: 'Đăng nhập',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: blue),
        scaffoldBackgroundColor: const Color(0xFFF4F7FB),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Color(0xFFDCE3ED)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Color(0xFFDCE3ED)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: blue, width: 1.5),
          ),
        ),
      ),
      home: _sessionCode == null
          ? LoginPage(
              authService: widget.authService,
              onLoginSuccess: (code, username) {
                setState(() {
                  _sessionCode = code;
                  _username = username;
                });
              },
            )
          : HomePage(
              sessionCode: _sessionCode!,
              username: _username!,
              onLogout: () {
                setState(() {
                  _sessionCode = null;
                  _username = null;
                });
              },
            ),
    );
  }
}

class LoginPage extends StatefulWidget {
  const LoginPage({
    super.key,
    required this.authService,
    required this.onLoginSuccess,
  });

  final AuthService authService;
  final void Function(String sessionCode, String username) onLoginSuccess;

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController(text: 'demo');
  final _passwordController = TextEditingController(text: 'demo');
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final username = _usernameController.text.trim();
      final code = await widget.authService.signIn(
        username,
        _passwordController.text,
      );
      if (mounted) {
        widget.onLoginSuccess(code, username);
      }
    } on AuthException catch (error) {
      if (mounted) {
        setState(() => _errorMessage = error.message);
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: (constraints.maxHeight - 48)
                      .clamp(0.0, double.infinity)
                      .toDouble(),
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 440),
                    child: Card(
                      elevation: 0,
                      color: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(24),
                        side: const BorderSide(color: Color(0xFFE7ECF3)),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(32),
                        child: Form(
                          key: _formKey,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const CircleAvatar(
                                radius: 30,
                                backgroundColor: Color(0xFFEAF1FF),
                                child: Icon(
                                  Icons.lock_outline_rounded,
                                  color: Color(0xFF2563EB),
                                  size: 30,
                                ),
                              ),
                              const SizedBox(height: 22),
                              Text(
                                'Chào mừng trở lại',
                                textAlign: TextAlign.center,
                                style: Theme.of(context).textTheme.headlineSmall
                                    ?.copyWith(fontWeight: FontWeight.w700),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Đăng nhập để tiếp tục',
                                textAlign: TextAlign.center,
                                style: Theme.of(context).textTheme.bodyMedium
                                    ?.copyWith(color: const Color(0xFF667085)),
                              ),
                              const SizedBox(height: 28),
                              TextFormField(
                                controller: _usernameController,
                                enabled: !_isLoading,
                                decoration: const InputDecoration(
                                  labelText: 'Username',
                                  prefixIcon: Icon(Icons.person_outline),
                                ),
                                textInputAction: TextInputAction.next,
                                autofillHints: const [AutofillHints.username],
                                validator: (value) =>
                                    value == null || value.trim().isEmpty
                                    ? 'Vui lòng nhập Username'
                                    : null,
                              ),
                              const SizedBox(height: 16),
                              TextFormField(
                                controller: _passwordController,
                                enabled: !_isLoading,
                                obscureText: true,
                                decoration: const InputDecoration(
                                  labelText: 'Password',
                                  prefixIcon: Icon(Icons.key_outlined),
                                ),
                                textInputAction: TextInputAction.done,
                                autofillHints: const [AutofillHints.password],
                                onFieldSubmitted: (_) => _signIn(),
                                validator: (value) =>
                                    value == null || value.isEmpty
                                    ? 'Vui lòng nhập Password'
                                    : null,
                              ),
                              if (_errorMessage != null) ...[
                                const SizedBox(height: 16),
                                Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFFF1F0),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Icon(
                                        Icons.error_outline,
                                        color: Color(0xFFB42318),
                                        size: 20,
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          _errorMessage!,
                                          style: const TextStyle(
                                            color: Color(0xFFB42318),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                              const SizedBox(height: 22),
                              SizedBox(
                                height: 52,
                                child: FilledButton(
                                  onPressed: _isLoading ? null : _signIn,
                                  child: _isLoading
                                      ? const SizedBox(
                                          width: 22,
                                          height: 22,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                          ),
                                        )
                                      : const Text(
                                          'Sign in',
                                          style: TextStyle(
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                ),
                              ),
                              const SizedBox(height: 18),
                              const Text(
                                'Tài khoản trải nghiệm: demo / demo',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: Color(0xFF667085),
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class HomePage extends StatelessWidget {
  const HomePage({
    super.key,
    required this.sessionCode,
    required this.username,
    required this.onLogout,
  });

  final String sessionCode;
  final String username;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    final isSimulatedSession =
        sessionCode == AuthService.debugSimulatedSessionCode;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Home'),
        actions: [
          PopupMenuButton<String>(
            tooltip: 'Tài khoản $username',
            onSelected: (value) {
              if (value == 'logout') {
                onLogout();
              }
            },
            itemBuilder: (context) => [
              PopupMenuItem<String>(enabled: false, child: Text(username)),
              const PopupMenuDivider(),
              const PopupMenuItem<String>(
                value: 'logout',
                child: Row(
                  children: [
                    Icon(Icons.logout),
                    SizedBox(width: 12),
                    Text('Logout'),
                  ],
                ),
              ),
            ],
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.account_circle_outlined),
                  const SizedBox(width: 8),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 120),
                    child: Text(
                      username,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
        children: [
          Text(
            'Danh sách Phòng ban',
            style: Theme.of(
              context,
            ).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          const Text(
            'Mở một phòng ban để xem các công cụ.',
            style: TextStyle(color: Color(0xFF667085)),
          ),
          if (isSimulatedSession) ...[
            const SizedBox(height: 16),
            const Text(
              'Dữ liệu hiển thị là dữ liệu giả lập.',
              style: TextStyle(color: Color(0xFF667085)),
            ),
          ],
          const SizedBox(height: 20),
          for (final department in _departments) ...[
            Card(
              margin: const EdgeInsets.only(bottom: 12),
              elevation: 0,
              color: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: const BorderSide(color: Color(0xFFE7ECF3)),
              ),
              clipBehavior: Clip.antiAlias,
              child: ExpansionTile(
                leading: CircleAvatar(
                  backgroundColor: const Color(0xFFEAF1FF),
                  child: Icon(department.icon, color: const Color(0xFF2563EB)),
                ),
                title: Text(
                  department.name,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: Text('${department.tools.length} công cụ'),
                childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                children: [
                  for (final tool in department.tools)
                    ListTile(
                      leading: Icon(tool.icon, color: const Color(0xFF667085)),
                      title: Text(tool.name),
                      subtitle: Text(tool.description),
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Department {
  const _Department({
    required this.name,
    required this.icon,
    required this.tools,
  });

  final String name;
  final IconData icon;
  final List<_Tool> tools;
}

class _Tool {
  const _Tool({
    required this.name,
    required this.description,
    required this.icon,
  });

  final String name;
  final String description;
  final IconData icon;
}

const _departments = [
  _Department(
    name: 'Phòng Công nghệ thông tin',
    icon: Icons.computer_outlined,
    tools: [
      _Tool(
        name: 'Quản lý thiết bị',
        description: 'Theo dõi thiết bị và tài sản công nghệ.',
        icon: Icons.devices_outlined,
      ),
      _Tool(
        name: 'Hỗ trợ kỹ thuật',
        description: 'Tiếp nhận và theo dõi yêu cầu hỗ trợ.',
        icon: Icons.support_agent_outlined,
      ),
      _Tool(
        name: 'Tài khoản hệ thống',
        description: 'Danh sách tài khoản và quyền truy cập.',
        icon: Icons.manage_accounts_outlined,
      ),
    ],
  ),
  _Department(
    name: 'Phòng Nhân sự',
    icon: Icons.groups_outlined,
    tools: [
      _Tool(
        name: 'Danh sách nhân viên',
        description: 'Thông tin nhân sự trong công ty.',
        icon: Icons.badge_outlined,
      ),
      _Tool(
        name: 'Nghỉ phép và chấm công',
        description: 'Theo dõi ngày phép và giờ làm việc.',
        icon: Icons.event_available_outlined,
      ),
    ],
  ),
  _Department(
    name: 'Phòng Tài chính - Kế toán',
    icon: Icons.account_balance_outlined,
    tools: [
      _Tool(
        name: 'Theo dõi ngân sách',
        description: 'Tổng hợp ngân sách theo phòng ban.',
        icon: Icons.pie_chart_outline,
      ),
      _Tool(
        name: 'Báo cáo chi phí',
        description: 'Xem các khoản chi phí và báo cáo.',
        icon: Icons.receipt_long_outlined,
      ),
    ],
  ),
  _Department(
    name: 'Phòng Vận hành',
    icon: Icons.settings_outlined,
    tools: [
      _Tool(
        name: 'Quản lý quy trình',
        description: 'Tài liệu và quy trình vận hành nội bộ.',
        icon: Icons.account_tree_outlined,
      ),
      _Tool(
        name: 'Theo dõi yêu cầu',
        description: 'Danh sách yêu cầu đang xử lý.',
        icon: Icons.checklist_outlined,
      ),
    ],
  ),
];
