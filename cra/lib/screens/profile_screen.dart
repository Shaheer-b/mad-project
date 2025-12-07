import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';

import '../models/user_model.dart';
import '../services/firestore_service.dart';
import '../bloc/theme/theme_cubit.dart';
import 'driver_verification_screen.dart';

class ProfileScreen extends StatelessWidget {
  final String userId;

  const ProfileScreen({super.key, required this.userId});

  @override
  Widget build(BuildContext context) {
    final firestore = FirestoreService();

    return StreamBuilder<UserModel?>(
      stream: firestore.streamUser(userId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (snapshot.hasError) {
          print('❌ [ProfileScreen] Stream error: ${snapshot.error}');
          return Scaffold(
            appBar: AppBar(title: const Text('Error')),
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error_outline, size: 48, color: Colors.red),
                  const SizedBox(height: 16),
                  Text('Error loading profile: ${snapshot.error}'),
                ],
              ),
            ),
          );
        }

        final user = snapshot.data;
        if (user == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Profile')),
            body: const Center(child: Text('User not found')),
          );
        }

        return _ProfileContent(user: user);
      },
    );
  }
}

class _ProfileContent extends StatefulWidget {
  final UserModel user;

  const _ProfileContent({required this.user});

  @override
  State<_ProfileContent> createState() => _ProfileContentState();
}

class _ProfileContentState extends State<_ProfileContent> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  bool _saving = false;
  String _photoBase64 = '';

  @override
  void initState() {
    super.initState();
    _nameController.text = widget.user.fullName;
    _phoneController.text = widget.user.phoneNumber;
    _photoBase64 = widget.user.profilePicture;
  }

  @override
  void didUpdateWidget(_ProfileContent oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Update controllers when user data changes
    if (oldWidget.user.fullName != widget.user.fullName) {
      _nameController.text = widget.user.fullName;
    }
    if (oldWidget.user.phoneNumber != widget.user.phoneNumber) {
      _phoneController.text = widget.user.phoneNumber;
    }
    if (oldWidget.user.profilePicture != widget.user.profilePicture) {
      _photoBase64 = widget.user.profilePicture;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      print('🔄 [ProfileScreen] Updating profile for user: ${widget.user.userId}');
      final firestore = FirestoreService();
      await firestore.updateUserProfile(
        widget.user.userId,
        fullName: _nameController.text.trim(),
        phoneNumber: _phoneController.text.trim(),
        profilePicture: _photoBase64.isEmpty ? null : _photoBase64,
      );
      if (!mounted) return;
      print('✅ [ProfileScreen] Profile updated successfully');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profile updated')),
      );
      Navigator.of(context).pop();
    } catch (e, stackTrace) {
      print('❌ [ProfileScreen] Error updating profile: $e');
      print('📍 Stack trace: $stackTrace');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to update profile: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Form(
                  key: _formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Stack(
                        children: [
                          CircleAvatar(
                            radius: 48,
                            backgroundImage: _photoBase64.isNotEmpty
                                ? MemoryImage(base64Decode(_photoBase64))
                                : null,
                            child: _photoBase64.isEmpty
                                ? Text(
                                    widget.user.fullName.isNotEmpty
                                        ? widget.user.fullName[0].toUpperCase()
                                        : widget.user.email.isNotEmpty
                                            ? widget.user.email[0].toUpperCase()
                                            : '?',
                                    style: const TextStyle(fontSize: 32),
                                  )
                                : null,
                          ),
                          Positioned(
                            bottom: 0,
                            right: 0,
                            child: CircleAvatar(
                              radius: 16,
                              child: IconButton(
                                icon: const Icon(Icons.camera_alt, size: 16),
                                onPressed: () async {
                                  try {
                                    print('🔄 [ProfileScreen] Picking profile image');
                                    final picker = ImagePicker();
                                    final picked = await picker.pickImage(
                                      source: ImageSource.gallery,
                                      maxWidth: 600,
                                      imageQuality: 75,
                                    );
                                    if (picked == null) {
                                      print('ℹ️ [ProfileScreen] Image picker cancelled');
                                      return;
                                    }
                                    final bytes = await picked.readAsBytes();
                                    setState(() {
                                      _photoBase64 = base64Encode(bytes);
                                    });
                                    print('✅ [ProfileScreen] Profile image selected');
                                  } catch (e, stackTrace) {
                                    print('❌ [ProfileScreen] Error picking image: $e');
                                    print('📍 Stack trace: $stackTrace');
                                    if (mounted) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(content: Text('Failed to pick image: $e')),
                                      );
                                    }
                                  }
                                },
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Text(
                        widget.user.email,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _nameController,
                        decoration: const InputDecoration(
                          labelText: 'Full name',
                          prefixIcon: Icon(Icons.person_outline),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _phoneController,
                        keyboardType: TextInputType.phone,
                        decoration: const InputDecoration(
                          labelText: 'Phone',
                          prefixIcon: Icon(Icons.phone_outlined),
                        ),
                      ),
                      const SizedBox(height: 24),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          onPressed: _saving ? null : _save,
                          child: _saving
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    valueColor:
                                        AlwaysStoppedAnimation(Colors.white),
                                  ),
                                )
                              : const Text('Save'),
                        ),
                      ),
                      const SizedBox(height: 16),
                      // Theme Toggle Section
                      const Divider(),
                      const SizedBox(height: 16),
                      const Text(
                        'Appearance',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      BlocBuilder<ThemeCubit, ThemeState>(
                        builder: (context, state) {
                          final isDarkMode = state is ThemeLoaded
                              ? state.isDarkMode
                              : false;

                          return Card(
                            child: SwitchListTile(
                              title: const Text('Dark Mode'),
                              subtitle: Text(
                                isDarkMode
                                    ? 'Dark theme is enabled'
                                    : 'Light theme is enabled',
                              ),
                              value: isDarkMode,
                              onChanged: (value) {
                                context.read<ThemeCubit>().toggleTheme();
                              },
                              secondary: Icon(
                                isDarkMode
                                    ? Icons.dark_mode
                                    : Icons.light_mode,
                              ),
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 16),
                      // Driver License Verification Section
                      if (!widget.user.isAdmin) ...[
                        const Divider(),
                        const SizedBox(height: 16),
                        const Text(
                          'Driver License Verification',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 12),
                        _VerificationStatusWidget(user: widget.user),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => DriverVerificationScreen(user: widget.user),
                                ),
                              );
                            },
                            icon: const Icon(Icons.verified_user),
                            label: Text(
                              widget.user.verificationStatus == 'verified'
                                  ? 'Re-Verify License'
                                  : widget.user.verificationStatus == 'pending'
                                      ? 'View Verification Status'
                                      : 'Verify License',
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

}

// Separate widget for verification status that updates in real-time
class _VerificationStatusWidget extends StatelessWidget {
  final UserModel user;

  const _VerificationStatusWidget({required this.user});

  @override
  Widget build(BuildContext context) {
    final status = user.verificationStatus;
    
    if (status == 'verified') {
      return Card(
        color: Colors.green.shade50,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              const Icon(Icons.check_circle, color: Colors.green, size: 24),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Verified Driver',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.green,
                      ),
                    ),
                    if (user.verificationDate != null)
                      Text(
                        'Verified on: ${user.verificationDate!.toString().split(' ')[0]}',
                        style: TextStyle(color: Colors.green.shade700, fontSize: 12),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    } else if (status == 'failed') {
      return Card(
        color: Colors.orange.shade50,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.warning, color: Colors.orange, size: 24),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      'Verification Failed',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.orange,
                      ),
                    ),
                  ),
                ],
              ),
              if (user.verificationFailureReason != null) ...[
                const SizedBox(height: 8),
                Text(
                  user.verificationFailureReason!,
                  style: TextStyle(color: Colors.orange.shade700, fontSize: 12),
                ),
              ],
            ],
          ),
        ),
      );
    } else if (status == 'pending') {
      return Card(
        color: Colors.blue.shade50,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'Verification in Progress...',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.blue,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    } else {
      return Card(
        color: Colors.grey.shade100,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              const Icon(Icons.cancel, color: Colors.grey, size: 24),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'Not Verified',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.grey,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }
  }
}
