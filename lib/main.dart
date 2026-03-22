import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Note: SharedPreferences is used for local data persistence.

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const BloodDirectoryApp());
}

enum UserRole { user, admin, superAdmin }

class Session {
  static UserRole currentRole = UserRole.user;
  static String? currentUsername;
}

class Donor {
  String id;
  String name;
  int age;
  String phoneNumber;
  String address;
  String bloodGroup;
  DateTime lastDonationDate;

  Donor({
    required this.id,
    required this.name,
    required this.age,
    required this.phoneNumber,
    required this.address,
    required this.bloodGroup,
    required this.lastDonationDate,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'age': age,
    'phoneNumber': phoneNumber,
    'address': address,
    'bloodGroup': bloodGroup,
    'lastDonationDate': lastDonationDate.toIso8601String(),
  };

  factory Donor.fromJson(Map<String, dynamic> json) => Donor(
    id: json['id'],
    name: json['name'],
    age: json['age'],
    phoneNumber: json['phoneNumber'],
    address: json['address'] ?? '',
    bloodGroup: json['bloodGroup'],
    lastDonationDate: DateTime.parse(json['lastDonationDate']),
  );
}

class AdminAcc {
  String username;
  String password;
  bool isSuperAdmin;

  AdminAcc({
    required this.username,
    required this.password,
    required this.isSuperAdmin,
  });

  Map<String, dynamic> toJson() => {
    'username': username,
    'password': password,
    'isSuperAdmin': isSuperAdmin,
  };

  factory AdminAcc.fromJson(Map<String, dynamic> json) => AdminAcc(
    username: json['username'],
    password: json['password'],
    isSuperAdmin: json['isSuperAdmin'],
  );
}

class StorageManager {
  static const String _donorsKey = 'donors_data_v2';
  static const String _adminsKey = 'admins_data_v2';

  // --- DONORS ---

  static Future<void> saveDonors(List<Donor> donors) async {
    final prefs = await SharedPreferences.getInstance();
    final String data = jsonEncode(donors.map((d) => d.toJson()).toList());
    await prefs.setString(_donorsKey, data);
  }

  static Future<void> addOrUpdateDonor(Donor donor) async {
    final donors = await loadDonors();
    final index = donors.indexWhere((d) => d.id == donor.id);
    if (index != -1) {
      donors[index] = donor;
    } else {
      donors.add(donor);
    }
    await saveDonors(donors);
  }

  static Future<void> deleteDonor(String donorId) async {
    final donors = await loadDonors();
    donors.removeWhere((d) => d.id == donorId);
    await saveDonors(donors);
  }

  static Future<List<Donor>> loadDonors() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final String? data = prefs.getString(_donorsKey);
      if (data == null) return [];
      final List<dynamic> jsonList = jsonDecode(data);
      return jsonList.map((json) => Donor.fromJson(json)).toList();
    } catch (e) {
      debugPrint("Error loading donors from SharedPreferences: $e");
      return [];
    }
  }

  // --- ADMINS ---

  static Future<void> saveAdmins(List<AdminAcc> admins) async {
    final prefs = await SharedPreferences.getInstance();
    final String data = jsonEncode(admins.map((a) => a.toJson()).toList());
    await prefs.setString(_adminsKey, data);
  }

  static Future<void> addOrUpdateAdmin(AdminAcc admin) async {
    final admins = await loadAdmins();
    final index = admins.indexWhere((a) => a.username == admin.username);
    if (index != -1) {
      admins[index] = admin;
    } else {
      admins.add(admin);
    }
    await saveAdmins(admins);
  }

  static Future<void> deleteAdmin(String username) async {
    final admins = await loadAdmins();
    admins.removeWhere((a) => a.username == username);
    await saveAdmins(admins);
  }

  static Future<List<AdminAcc>> loadAdmins() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final String? data = prefs.getString(_adminsKey);
      List<AdminAcc> loadedAdmins = [];
      if (data != null) {
        final List<dynamic> jsonList = jsonDecode(data);
        loadedAdmins = jsonList.map((json) => AdminAcc.fromJson(json)).toList();
      }

      // Ensure superadmin always exists
      if (!loadedAdmins.any((a) => a.username == 'superadmin')) {
        final defaultSuper = AdminAcc(
          username: 'superadmin',
          password: 'password',
          isSuperAdmin: true,
        );
        loadedAdmins.add(defaultSuper);
        await saveAdmins(loadedAdmins);
      }
      return loadedAdmins;
    } catch (e) {
      debugPrint("Error loading admins from SharedPreferences: $e");
      return [
        AdminAcc(
          username: 'superadmin',
          password: 'password',
          isSuperAdmin: true,
        ),
      ];
    }
  }
}

class BloodDirectoryApp extends StatelessWidget {
  const BloodDirectoryApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Blood Directory',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        fontFamily: 'Roboto',
        scaffoldBackgroundColor: Colors.grey.shade50,
        primarySwatch: Colors.red,
        primaryColor: Colors.red,
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.red,
          foregroundColor: Colors.white,
          elevation: 0,
        ),
        colorScheme: const ColorScheme.light(
          primary: Colors.red,
          secondary: Colors.redAccent,
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.red,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
        ),
      ),
      home: const SplashScreen(),
    );
  }
}

class SplashScreen extends StatefulWidget {
  const SplashScreen({Key? key}) : super(key: key);

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(seconds: 5), () {
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const RoleSelectionScreen()),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.red.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.water_drop, size: 100, color: Colors.red),
            ),
            const SizedBox(height: 30),
            const Text(
              'DYFI CHATHAMANGALAM',
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.bold,
                color: Colors.red,
                letterSpacing: 1.2,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 10),
            const Text(
              'Blood Directory',
              style: TextStyle(fontSize: 18, color: Colors.grey),
            ),
            const SizedBox(height: 50),
            const CircularProgressIndicator(color: Colors.red),
          ],
        ),
      ),
    );
  }
}

class RoleSelectionScreen extends StatelessWidget {
  const RoleSelectionScreen({Key? key}) : super(key: key);

  void _navigateToMode(BuildContext context, UserRole role) {
    Session.currentRole = role;
    if (role == UserRole.user) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => const HomeScreen()),
      );
    } else {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => const LoginScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Choose Role')),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Icon(Icons.group, size: 80, color: Colors.red),
            const SizedBox(height: 40),
            ElevatedButton.icon(
              icon: const Icon(Icons.person),
              label: const Padding(
                padding: EdgeInsets.all(16),
                child: Text('Public User', style: TextStyle(fontSize: 18)),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red.shade400,
              ),
              onPressed: () => _navigateToMode(context, UserRole.user),
            ),
            ElevatedButton.icon(
              icon: const Icon(Icons.admin_panel_settings),
              label: const Padding(
                padding: EdgeInsets.all(16),
                child: Text('Admin Login', style: TextStyle(fontSize: 18)),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red.shade600,
              ),
              onPressed: () => _navigateToMode(context, UserRole.admin),
            ),
          ],
        ),
      ),
    );
  }
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({Key? key}) : super(key: key);

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _userCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _isLoading = false;

  void _login() async {
    setState(() => _isLoading = true);
    final admins = await StorageManager.loadAdmins();
    if (!mounted) return;
    setState(() => _isLoading = false);

    final username = _userCtrl.text.trim();
    final password = _passCtrl.text.trim();

    try {
      final admin = admins.firstWhere(
        (a) => a.username == username && a.password == password,
      );

      Session.currentRole = admin.isSuperAdmin
          ? UserRole.superAdmin
          : UserRole.admin;
      Session.currentUsername = admin.username;

      if (mounted) {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (context) => const HomeScreen()),
          (route) => false,
        );
        if (admin.isSuperAdmin) {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const ManageAdminsScreen()),
          );
        }
      }
    } catch (e) {
      _showError('Invalid credentials');
    }
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(msg), backgroundColor: Colors.red));
  }

  @override
  Widget build(BuildContext context) {
    String title = 'Admin Login';
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Card(
            elevation: 4,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: Colors.red,
                    ),
                  ),
                  const SizedBox(height: 24),
                  TextField(
                    controller: _userCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Username',
                      prefixIcon: Icon(Icons.person, color: Colors.red),
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _passCtrl,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'Password',
                      prefixIcon: Icon(Icons.lock, color: Colors.red),
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 24),
                  _isLoading
                      ? const CircularProgressIndicator(color: Colors.red)
                      : SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: _login,
                            child: const Padding(
                              padding: EdgeInsets.all(16.0),
                              child: Text(
                                'LOG IN',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                        ),
                  const Padding(
                    padding: EdgeInsets.only(top: 16.0),
                    child: Text(
                      'Superadmin Default: superadmin / password',
                      style: TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class HomeScreen extends StatelessWidget {
  const HomeScreen({Key? key}) : super(key: key);

  final List<String> bloodGroups = const [
    'A+',
    'A-',
    'B+',
    'B-',
    'AB+',
    'AB-',
    'O+',
    'O-',
  ];

  void _logout(BuildContext context) {
    Session.currentRole = UserRole.user;
    Session.currentUsername = null;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (context) => const RoleSelectionScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Select Blood Group',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          if (Session.currentRole != UserRole.user)
            IconButton(
              icon: const Icon(Icons.logout),
              tooltip: 'Logout',
              onPressed: () => _logout(context),
            ),
        ],
      ),
      drawer: Session.currentRole == UserRole.superAdmin
          ? Drawer(
              child: ListView(
                children: [
                  const DrawerHeader(
                    decoration: BoxDecoration(color: Colors.red),
                    child: Center(
                      child: Text(
                        'Super Admin Panel',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  ListTile(
                    leading: const Icon(
                      Icons.manage_accounts,
                      color: Colors.red,
                    ),
                    title: const Text(
                      'Manage Admins',
                      style: TextStyle(fontSize: 18),
                    ),
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const ManageAdminsScreen(),
                        ),
                      );
                    },
                  ),
                ],
              ),
            )
          : null,
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: GridView.builder(
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 16,
            mainAxisSpacing: 16,
            childAspectRatio: 1.5,
          ),
          itemCount: bloodGroups.length,
          itemBuilder: (context, index) {
            final bg = bloodGroups[index];
            return ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: Colors.red,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15),
                  side: const BorderSide(color: Colors.red, width: 2),
                ),
                elevation: 4,
              ),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => DonorListScreen(bloodGroup: bg),
                  ),
                );
              },
              child: Text(
                bg,
                style: const TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                ),
              ),
            );
          },
        ),
      ),
      floatingActionButton: Session.currentRole != UserRole.user
          ? FloatingActionButton.extended(
              backgroundColor: Colors.red.shade700,
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const AddEditDonorScreen(),
                  ),
                );
              },
              icon: const Icon(Icons.add, color: Colors.white),
              label: const Text(
                'Add Donor',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            )
          : null,
    );
  }
}

class DonorListScreen extends StatefulWidget {
  final String bloodGroup;
  const DonorListScreen({Key? key, required this.bloodGroup}) : super(key: key);

  @override
  State<DonorListScreen> createState() => _DonorListScreenState();
}

class _DonorListScreenState extends State<DonorListScreen> {
  List<Donor> donors = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final allDonors = await StorageManager.loadDonors();
    if (!mounted) return;
    setState(() {
      donors = allDonors
          .where((d) => d.bloodGroup == widget.bloodGroup)
          .toList();
      donors.sort((a, b) => b.lastDonationDate.compareTo(a.lastDonationDate));
      isLoading = false;
    });
  }

  Future<void> _deleteDonor(String id) async {
    final allDonors = await StorageManager.loadDonors();
    allDonors.removeWhere((d) => d.id == id);
    await StorageManager.saveDonors(allDonors);
    _loadData();
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return Scaffold(
        appBar: AppBar(title: Text('${widget.bloodGroup} Donors')),
        body: const Center(child: CircularProgressIndicator(color: Colors.red)),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(
          '${widget.bloodGroup} Donors',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: donors.isEmpty
          ? Center(
              child: Text(
                'No ${widget.bloodGroup} donors found.',
                style: const TextStyle(fontSize: 18, color: Colors.grey),
              ),
            )
          : ListView.builder(
              itemCount: donors.length,
              padding: const EdgeInsets.symmetric(vertical: 8),
              itemBuilder: (context, index) {
                final donor = donors[index];
                final now = DateTime.now();
                final threeMonthsAgo = DateTime(
                  now.year,
                  now.month - 3,
                  now.day,
                );
                final donatedRecently = donor.lastDonationDate.isAfter(
                  threeMonthsAgo,
                );

                final isUser = Session.currentRole == UserRole.user;

                return Card(
                  margin: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  elevation: 2,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                donor.name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 20,
                                  color: Colors.blueGrey,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (!isUser)
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    icon: const Icon(
                                      Icons.edit,
                                      color: Colors.blue,
                                    ),
                                    onPressed: () async {
                                      await Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (context) =>
                                              AddEditDonorScreen(donor: donor),
                                        ),
                                      );
                                      if (!mounted) return;
                                      _loadData();
                                    },
                                  ),
                                  IconButton(
                                    icon: const Icon(
                                      Icons.delete,
                                      color: Colors.red,
                                    ),
                                    onPressed: () => _deleteDonor(donor.id),
                                  ),
                                ],
                              ),
                          ],
                        ),
                        const Divider(),
                        if (!isUser) ...[
                          Text(
                            'Age: ${donor.age} | Phone: ${donor.phoneNumber}',
                            style: const TextStyle(fontSize: 15),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Address: ${donor.address}',
                            style: const TextStyle(fontSize: 15),
                          ),
                          const SizedBox(height: 4),
                        ],
                        Text(
                          'Blood Group: ${donor.bloodGroup}',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Last Donated: ${donor.lastDonationDate.toLocal().toString().split(' ')[0]}',
                          style: const TextStyle(fontSize: 15),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: donatedRecently
                                ? Colors.red.shade100
                                : Colors.green.shade100,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            donatedRecently
                                ? 'Donated within 3 months'
                                : 'Available to donate',
                            style: TextStyle(
                              color: donatedRecently
                                  ? Colors.red.shade900
                                  : Colors.green.shade900,
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}

class AddEditDonorScreen extends StatefulWidget {
  final Donor? donor; // If null, Add mode. Else Edit mode.
  const AddEditDonorScreen({Key? key, this.donor}) : super(key: key);

  @override
  State<AddEditDonorScreen> createState() => _AddEditDonorScreenState();
}

class _AddEditDonorScreenState extends State<AddEditDonorScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _ageController;
  late TextEditingController _phoneController;
  late TextEditingController _addressController;

  String? _selectedBloodGroup;
  DateTime? _selectedDate;

  final List<String> bloodGroups = [
    'A+',
    'A-',
    'B+',
    'B-',
    'AB+',
    'AB-',
    'O+',
    'O-',
  ];

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.donor?.name ?? '');
    _ageController = TextEditingController(
      text: widget.donor?.age.toString() ?? '',
    );
    _phoneController = TextEditingController(
      text: widget.donor?.phoneNumber ?? '',
    );
    _addressController = TextEditingController(
      text: widget.donor?.address ?? '',
    );
    _selectedBloodGroup = widget.donor?.bloodGroup;
    _selectedDate = widget.donor?.lastDonationDate;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _ageController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  void _submit() async {
    if (_formKey.currentState!.validate()) {
      if (_selectedBloodGroup == null || _selectedDate == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please select blood group and valid date'),
          ),
        );
        return;
      }

      final allDonors = await StorageManager.loadDonors();

      final donor = Donor(
        id:
            widget.donor?.id ??
            DateTime.now().millisecondsSinceEpoch.toString(),
        name: _nameController.text.trim(),
        age: int.parse(_ageController.text.trim()),
        phoneNumber: _phoneController.text.trim(),
        address: _addressController.text.trim(),
        bloodGroup: _selectedBloodGroup!,
        lastDonationDate: _selectedDate!,
      );

      if (widget.donor == null) {
        allDonors.add(donor); // Add
      } else {
        final index = allDonors.indexWhere((d) => d.id == donor.id);
        if (index != -1) allDonors[index] = donor; // Update
      }

      await StorageManager.saveDonors(allDonors);

      if (mounted) Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.donor != null;
    return Scaffold(
      appBar: AppBar(title: Text(isEdit ? 'Edit Donor' : 'Add Donor')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _nameController,
                decoration: InputDecoration(
                  labelText: 'Name',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                validator: (v) => v == null || v.isEmpty ? 'Enter name' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _ageController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: 'Age',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                validator: (v) {
                  if (v == null || v.isEmpty) return 'Enter age';
                  if (int.tryParse(v) == null) return 'Enter valid number';
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                decoration: InputDecoration(
                  labelText: 'Phone Number',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                validator: (v) => v == null || v.isEmpty ? 'Enter phone' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _addressController,
                decoration: InputDecoration(
                  labelText: 'Address',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                validator: (v) =>
                    v == null || v.isEmpty ? 'Enter address' : null,
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                value: _selectedBloodGroup,
                decoration: InputDecoration(
                  labelText: 'Blood Group',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                items: bloodGroups
                    .map((bg) => DropdownMenuItem(value: bg, child: Text(bg)))
                    .toList(),
                onChanged: (v) => setState(() => _selectedBloodGroup = v),
              ),
              const SizedBox(height: 16),
              ListTile(
                title: Text(
                  _selectedDate == null
                      ? 'Select Last Donation Date'
                      : 'Last Donated: ${_selectedDate!.toLocal().toString().split(' ')[0]}',
                ),
                trailing: const Icon(Icons.calendar_today, color: Colors.red),
                shape: RoundedRectangleBorder(
                  side: const BorderSide(color: Colors.grey),
                  borderRadius: BorderRadius.circular(8),
                ),
                onTap: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: _selectedDate ?? DateTime.now(),
                    firstDate: DateTime(1900),
                    lastDate: DateTime.now(),
                  );
                  if (picked != null) setState(() => _selectedDate = picked);
                },
              ),
              const SizedBox(height: 32),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                onPressed: _submit,
                child: Text(
                  isEdit ? 'Update Donor' : 'Save Donor',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ManageAdminsScreen extends StatefulWidget {
  const ManageAdminsScreen({Key? key}) : super(key: key);

  @override
  State<ManageAdminsScreen> createState() => _ManageAdminsScreenState();
}

class _ManageAdminsScreenState extends State<ManageAdminsScreen> {
  List<AdminAcc> admins = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadAdmins();
  }

  Future<void> _loadAdmins() async {
    final a = await StorageManager.loadAdmins();
    if (!mounted) return;
    setState(() {
      admins = a;
      isLoading = false;
    });
  }

  void _showAddEditAdminDialog([AdminAcc? adminToEdit]) {
    final isEdit = adminToEdit != null;
    final userCtrl = TextEditingController(text: adminToEdit?.username ?? '');
    final passCtrl = TextEditingController(text: adminToEdit?.password ?? '');
    bool isSuperAdmin = adminToEdit?.isSuperAdmin ?? false;

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: Text(
                isEdit ? 'Edit Admin' : 'Add New Admin',
                style: const TextStyle(
                  color: Colors.red,
                  fontWeight: FontWeight.bold,
                ),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: userCtrl,
                    decoration: InputDecoration(
                      labelText: 'Username',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: passCtrl,
                    decoration: InputDecoration(
                      labelText: 'Password',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                  CheckboxListTile(
                    title: const Text('Super Admin Role'),
                    value: isSuperAdmin,
                    activeColor: Colors.red,
                    onChanged: (v) => setState(() => isSuperAdmin = v ?? false),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text(
                    'Cancel',
                    style: TextStyle(color: Colors.grey),
                  ),
                ),
                ElevatedButton(
                  onPressed: () async {
                    if (userCtrl.text.trim().isNotEmpty &&
                        passCtrl.text.trim().isNotEmpty) {
                      final newAdmin = AdminAcc(
                        username: userCtrl.text.trim(),
                        password: passCtrl.text.trim(),
                        isSuperAdmin: isSuperAdmin,
                      );

                      if (isEdit) {
                        if (adminToEdit.username == 'superadmin' &&
                            newAdmin.username != 'superadmin') {
                          Navigator.pop(context);
                          ScaffoldMessenger.of(this.context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Cannot change the default superadmin username',
                              ),
                            ),
                          );
                          return;
                        }
                        int idx = admins.indexWhere(
                          (a) => a.username == adminToEdit.username,
                        );
                        if (idx != -1) admins[idx] = newAdmin;
                      } else {
                        admins.add(newAdmin);
                      }

                      await StorageManager.saveAdmins(admins);
                      if (!context.mounted) return;
                      Navigator.pop(context);
                      this.setState(() {}); // refresh list
                    }
                  },
                  child: Text(isEdit ? 'Update' : 'Add'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _deleteAdmin(AdminAcc acc) async {
    if (acc.username == 'superadmin') {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Cannot delete default superadmin')),
      );
      return;
    }
    admins.removeWhere((a) => a.username == acc.username);
    await StorageManager.saveAdmins(admins);
    if (!mounted) return;
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading)
      return const Scaffold(body: Center(child: CircularProgressIndicator()));

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Manage Admins',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: admins.length,
        itemBuilder: (context, index) {
          final acc = admins[index];
          return Card(
            elevation: 3,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(15),
            ),
            margin: const EdgeInsets.only(bottom: 12),
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 8,
              ),
              leading: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  acc.isSuperAdmin
                      ? Icons.security
                      : Icons.admin_panel_settings,
                  color: Colors.red,
                  size: 28,
                ),
              ),
              title: Text(
                acc.username,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),
              subtitle: Text(
                acc.isSuperAdmin ? 'Super Admin' : 'Admin',
                style: TextStyle(
                  color: acc.isSuperAdmin ? Colors.red.shade700 : Colors.grey,
                ),
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: const Icon(Icons.edit, color: Colors.blue),
                    onPressed: () => _showAddEditAdminDialog(acc),
                    tooltip: 'Edit Admin',
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete, color: Colors.red),
                    onPressed: () => _deleteAdmin(acc),
                    tooltip: 'Delete Admin',
                  ),
                ],
              ),
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: Colors.red.shade900,
        onPressed: () => _showAddEditAdminDialog(),
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text('Add Admin', style: TextStyle(color: Colors.white)),
      ),
    );
  }
}
