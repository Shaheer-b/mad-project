import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

import '../models/user_model.dart';
import '../services/firestore_service.dart';
import '../services/driver_verification_service.dart';
import '../bloc/auth/auth_cubit.dart';

class DriverVerificationScreen extends StatefulWidget {
  final UserModel user;

  const DriverVerificationScreen({super.key, required this.user});

  @override
  State<DriverVerificationScreen> createState() => _DriverVerificationScreenState();
}

class _DriverVerificationScreenState extends State<DriverVerificationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _licenseNumberController = TextEditingController();
  final _expiryDateController = TextEditingController();
  
  final DriverVerificationService _verificationService = DriverVerificationService();
  final FirestoreService _firestoreService = FirestoreService();
  
  String _frontImageBase64 = '';
  String _backImageBase64 = '';
  bool _isVerifying = false;
  DateTime? _expiryDate;

  @override
  void initState() {
    super.initState();
    _loadExistingData();
  }

  @override
  void dispose() {
    _licenseNumberController.dispose();
    _expiryDateController.dispose();
    _verificationService.dispose();
    super.dispose();
  }

  Future<void> _loadExistingData() async {
    if (widget.user.driverLicense != null) {
      _licenseNumberController.text = widget.user.driverLicense!.number;
      _expiryDateController.text = DateFormat('yyyy-MM-dd').format(widget.user.driverLicense!.expiryDate);
      _expiryDate = widget.user.driverLicense!.expiryDate;
      _frontImageBase64 = widget.user.driverLicense!.frontImage;
      _backImageBase64 = widget.user.driverLicense!.backImage;
      setState(() {});
    }
  }

  Future<void> _pickImage(bool isFront) async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: ImageSource.camera, // Use camera instead of gallery
        maxWidth: 1200,
        imageQuality: 85,
      );
      
      if (picked == null) return;
      
      final bytes = await picked.readAsBytes();
      final base64 = base64Encode(bytes);
      
      setState(() {
        if (isFront) {
          _frontImageBase64 = base64;
        } else {
          _backImageBase64 = base64;
        }
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error capturing image: $e'),
            action: SnackBarAction(
              label: 'OK',
              onPressed: () {},
            ),
          ),
        );
      }
    }
  }

  Future<void> _selectExpiryDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _expiryDate ?? DateTime.now().add(const Duration(days: 365)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 3650)),
    );
    
    if (picked != null) {
      setState(() {
        _expiryDate = picked;
        _expiryDateController.text = DateFormat('yyyy-MM-dd').format(picked);
      });
    }
  }

  Future<void> _verifyLicense() async {
    if (!_formKey.currentState!.validate()) return;
    
    if (_frontImageBase64.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please capture the front image of your license')),
      );
      return;
    }
    
    if (_backImageBase64.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please capture the back image of your license')),
      );
      return;
    }
    
    if (_expiryDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select the expiry date')),
      );
      return;
    }
    
    setState(() => _isVerifying = true);
    
    try {
      // Update verification status to pending
      await _firestoreService.updateVerificationStatus(
        widget.user.userId,
        status: 'pending',
      );
      
      // Save license information first
      final driverLicense = DriverLicense(
        number: _licenseNumberController.text.trim(),
        expiryDate: _expiryDate!,
        frontImage: _frontImageBase64,
        backImage: _backImageBase64,
      );
      
      await _firestoreService.updateUserProfile(
        widget.user.userId,
        driverLicense: driverLicense,
      );
      
      // Perform OCR verification
      final verificationResult = await _verificationService.verifyDriverLicense(
        userFullName: widget.user.fullName,
        licenseNumber: _licenseNumberController.text.trim(),
        expiryDate: _expiryDate!,
        frontImageBase64: _frontImageBase64,
        backImageBase64: _backImageBase64,
      );
      
      // Update verification status based on result
      await _firestoreService.updateVerificationStatus(
        widget.user.userId,
        status: verificationResult['status'] as String,
        failureReason: verificationResult['reason'] as String?,
      );
      
      // Reload user data to update verification status
      final authCubit = context.read<AuthCubit>();
      await authCubit.reloadUserData();
      
      if (!mounted) return;
      
      if (verificationResult['verified'] == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ License verified successfully! You can now book cars.'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.of(context).pop();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('⚠️ Verification failed: ${verificationResult['reason']}'),
            backgroundColor: Colors.orange,
            duration: const Duration(seconds: 5),
          ),
        );
      }
    } catch (e) {
      print('❌ [DriverVerificationScreen] Error during verification: $e');
      if (mounted) {
        await _firestoreService.updateVerificationStatus(
          widget.user.userId,
          status: 'failed',
          failureReason: 'Error during verification: $e',
        );
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error during verification: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isVerifying = false);
      }
    }
  }

  Future<void> _reVerify() async {
    // Reset verification status
    await _firestoreService.resetVerification(widget.user.userId);
    
    // Reload user data
    final authCubit = context.read<AuthCubit>();
    await authCubit.reloadUserData();
    
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Verification reset. Please verify again.')),
      );
    }
  }

  Widget _buildVerificationStatus() {
    final status = widget.user.verificationStatus;
    
    if (status == 'verified') {
      return Card(
        color: Colors.green.shade50,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              const Icon(Icons.check_circle, color: Colors.green, size: 32),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Verified Driver',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: Colors.green,
                      ),
                    ),
                    if (widget.user.verificationDate != null)
                      Text(
                        'Verified on: ${DateFormat('MMM dd, yyyy').format(widget.user.verificationDate!)}',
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
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.warning, color: Colors.orange, size: 32),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      'Verification Failed',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: Colors.orange,
                      ),
                    ),
                  ),
                ],
              ),
              if (widget.user.verificationFailureReason != null) ...[
                const SizedBox(height: 8),
                Text(
                  widget.user.verificationFailureReason!,
                  style: TextStyle(color: Colors.orange.shade700),
                ),
              ],
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _reVerify,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Re-Verify License'),
                ),
              ),
            ],
          ),
        ),
      );
    } else if (status == 'pending') {
      return Card(
        color: Colors.blue.shade50,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              const CircularProgressIndicator(),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'Verification in Progress...',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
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
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              const Icon(Icons.cancel, color: Colors.grey, size: 32),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'Not Verified',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Driver License Verification'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildVerificationStatus(),
              const SizedBox(height: 24),
              const Text(
                'Capture your driver license using the camera to verify your identity and book cars.',
                style: TextStyle(fontSize: 16),
              ),
              const SizedBox(height: 24),
              TextFormField(
                controller: _licenseNumberController,
                decoration: const InputDecoration(
                  labelText: 'License Number',
                  prefixIcon: Icon(Icons.credit_card),
                  hintText: 'Enter your driver license number',
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter your license number';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _expiryDateController,
                decoration: const InputDecoration(
                  labelText: 'Expiry Date',
                  prefixIcon: Icon(Icons.calendar_today),
                  hintText: 'Select expiry date',
                ),
                readOnly: true,
                onTap: _selectExpiryDate,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please select expiry date';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 24),
              const Text(
                'Front Image',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              GestureDetector(
                onTap: () => _pickImage(true),
                child: Container(
                  height: 200,
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: _frontImageBase64.isEmpty
                      ? const Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.camera_alt, size: 48, color: Colors.grey),
                              SizedBox(height: 8),
                              Text('Tap to capture front image'),
                            ],
                          ),
                        )
                      : ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.memory(
                            base64Decode(_frontImageBase64),
                            fit: BoxFit.cover,
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 24),
              const Text(
                'Back Image',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              GestureDetector(
                onTap: () => _pickImage(false),
                child: Container(
                  height: 200,
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: _backImageBase64.isEmpty
                      ? const Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.camera_alt, size: 48, color: Colors.grey),
                              SizedBox(height: 8),
                              Text('Tap to capture back image'),
                            ],
                          ),
                        )
                      : ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.memory(
                            base64Decode(_backImageBase64),
                            fit: BoxFit.cover,
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: FilledButton(
                  onPressed: _isVerifying ? null : _verifyLicense,
                  child: _isVerifying
                      ? const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation(Colors.white),
                          ),
                        )
                      : const Text(
                          'Verify License',
                          style: TextStyle(fontSize: 16),
                        ),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Note: Make sure the images are clear and all text is readable. The verification process uses OCR to extract information from your license.',
                style: TextStyle(fontSize: 12, color: Colors.grey),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

