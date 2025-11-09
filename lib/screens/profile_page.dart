import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import '../provider/user_provider.dart';
import 'Login_page_user.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final _formKey = GlobalKey<FormState>();
  final _auth = FirebaseAuth.instance;
  bool _isEditing = false;
  bool _isSaving = false;
  bool _isServiceProvider = false;

  Map<String, dynamic> userData = {};

  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _careerController = TextEditingController();
  final _locationController = TextEditingController();
  final _experienceController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  Future<void> _loadUserData() async {
    final user = _auth.currentUser;
    if (user == null) return;

    final doc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();

    if (doc.exists) {
      setState(() {
        userData = doc.data()!;
        _isServiceProvider = userData['isServiceProvider'] ?? false;

        _nameController.text = userData['name'] ?? '';
        _phoneController.text = userData['phone'] ?? '';
        _careerController.text = userData['career'] ?? '';
        _locationController.text = userData['location'] ?? '';
        _experienceController.text = userData['experience'] ?? '';
      });
    }
  }

  Future<void> _saveChanges() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    final user = _auth.currentUser;
    if (user == null) return;

    // تحديث البيانات
    final updatedData = {
      'name': _nameController.text.trim(),
      'isServiceProvider': _isServiceProvider,
    };

    if (_isServiceProvider) {
      updatedData.addAll({
        'phone': _phoneController.text.trim(),
        'career': _careerController.text.trim(),
        'location': _locationController.text.trim(),
        'experience': _experienceController.text.trim(),
      });
    }

    await FirebaseFirestore.instance.collection('users').doc(user.uid).update(updatedData);

    setState(() {
      _isEditing = false;
      _isSaving = false;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("تم حفظ التعديلات بنجاح ✅")),
    );
  }

  Future<void> _logout() async {
    final provider = context.read<UserProvider>();
    await _auth.signOut();
    provider.clearData();
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginPage()),
          (route) => false,
    );
  }

  Widget _buildInfoCard(String label, IconData icon, TextEditingController controller,
      {bool enabled = true, TextInputType type = TextInputType.text}) {
    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        leading: Icon(icon, color: const Color(0xFFFB5E10)),
        title: TextFormField(
          controller: controller,
          enabled: _isEditing && enabled,
          keyboardType: type,
          decoration: InputDecoration(
            labelText: label,
            border: InputBorder.none,
          ),
        ),
      ),
    );
  }

  Widget _buildEmailCard() {
    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        leading: const Icon(Icons.email, color: Color(0xFFFB5E10)),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text("Email", style: TextStyle(color: Colors.grey, fontSize: 13)),
            Text(userData['email'] ?? '', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: userData.isEmpty
            ? const Center(child: CircularProgressIndicator())
            : Form(
          key: _formKey,
          child: Column(
            children: [
              CircleAvatar(
                radius: 45,
                backgroundColor: const Color(0xFFFB5E10),
                child: Text(
                  _nameController.text.isNotEmpty ? _nameController.text[0].toUpperCase() : "?",
                  style: const TextStyle(fontSize: 40, color: Colors.white),
                ),
              ),
              const SizedBox(height: 20),
              _buildInfoCard("Name", Icons.person, _nameController),
              _buildEmailCard(),

              // إذا كان صاحب مهنة، أظهر باقي البيانات
              if (_isServiceProvider) ...[
                _buildInfoCard("Phone", Icons.phone, _phoneController, type: TextInputType.phone),
                _buildInfoCard("Career", Icons.work, _careerController),
                _buildInfoCard("Location", Icons.location_on, _locationController),
                _buildInfoCard("Experience", Icons.school, _experienceController),
              ],

              const SizedBox(height: 25),
              ElevatedButton.icon(
                onPressed: _isEditing ? _saveChanges : () => setState(() => _isEditing = true),
                style: ElevatedButton.styleFrom(
                    backgroundColor: _isEditing ? const Color(0xFFFB5E10) : Colors.grey[700],
                    minimumSize: const Size(double.infinity, 50)),
                icon: Icon(_isEditing ? Icons.save : Icons.edit, color: Colors.white),
                label: Text(
                  _isEditing ? (_isSaving ? "Saving..." : "Save") : "Edit",
                  style: const TextStyle(color: Colors.white, fontSize: 18),
                ),
              ),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                onPressed: _logout,
                style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.redAccent,
                    minimumSize: const Size(double.infinity, 50)),
                icon: const Icon(Icons.logout, color: Colors.white),
                label: const Text("Logout", style: TextStyle(color: Colors.white, fontSize: 18)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
