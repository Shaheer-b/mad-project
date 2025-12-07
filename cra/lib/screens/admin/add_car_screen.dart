import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';

import '../../bloc/car/car_cubit.dart';
import '../../models/car_model.dart';
import '../../widgets/location_picker_widget.dart';
import 'package:latlong2/latlong.dart';

class AddCarScreen extends StatefulWidget {
  const AddCarScreen({super.key});

  @override
  State<AddCarScreen> createState() => _AddCarScreenState();
}

class _AddCarScreenState extends State<AddCarScreen> {
  final _formKey = GlobalKey<FormState>();
  final _brandController = TextEditingController();
  final _modelController = TextEditingController();
  final _yearController = TextEditingController();
  final _priceController = TextEditingController();
  final _seatsController = TextEditingController(text: '4');
  final _descriptionController = TextEditingController();
  final _horsepowerController = TextEditingController();
  final _fuelConsumptionController = TextEditingController();
  final _engineSizeController = TextEditingController();
  final _mileageController = TextEditingController();
  final _colorController = TextEditingController();

  String _vehicleType = 'Sedan';
  String _transmission = 'Automatic';
  String _fuelType = 'Petrol';
  String? _bodyType;
  String? _driveType;
  int? _doors;
  List<String> _images = [];
  final List<String> _features = [];
  LatLng? _selectedLocation;
  String? _selectedAddress;

  @override
  void dispose() {
    _brandController.dispose();
    _modelController.dispose();
    _yearController.dispose();
    _priceController.dispose();
    _seatsController.dispose();
    _descriptionController.dispose();
    _horsepowerController.dispose();
    _fuelConsumptionController.dispose();
    _engineSizeController.dispose();
    _mileageController.dispose();
    _colorController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    try {
      print('🔄 [AddCarScreen] Picking car image');
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1024,
        imageQuality: 75,
      );
      if (picked == null) {
        print('ℹ️ [AddCarScreen] Image picker cancelled');
        return;
      }

      final bytes = await picked.readAsBytes();
      setState(() {
        _images.add(base64Encode(bytes));
      });
      print('✅ [AddCarScreen] Car image added (${_images.length} total)');
    } catch (e, stackTrace) {
      print('❌ [AddCarScreen] Error picking image: $e');
      print('📍 Stack trace: $stackTrace');
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Failed to pick image: $e')));
      }
    }
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    if (_images.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select at least one image')),
      );
      return;
    }

    final car = CarModel(
      carId: '',
      brand: _brandController.text.trim(),
      model: _modelController.text.trim(),
      year: int.tryParse(_yearController.text.trim()) ?? DateTime.now().year,
      vehicleType: _vehicleType,
      fuelType: _fuelType,
      transmission: _transmission,
      seats: int.tryParse(_seatsController.text.trim()) ?? 4,
      pricePerDay: double.tryParse(_priceController.text.trim()) ?? 0,
      features: _features,
      images: _images,
      isAvailable: true,
      location:
          _selectedAddress ??
          (_selectedLocation != null
              ? '${_selectedLocation!.latitude}, ${_selectedLocation!.longitude}'
              : ''),
      description: _descriptionController.text.trim(),
      horsepower: _horsepowerController.text.trim().isNotEmpty
          ? double.tryParse(_horsepowerController.text.trim())
          : null,
      fuelConsumption: _fuelConsumptionController.text.trim().isNotEmpty
          ? double.tryParse(_fuelConsumptionController.text.trim())
          : null,
      engineSize: _engineSizeController.text.trim().isNotEmpty
          ? double.tryParse(_engineSizeController.text.trim())
          : null,
      mileage: _mileageController.text.trim().isNotEmpty
          ? int.tryParse(_mileageController.text.trim())
          : null,
      color: _colorController.text.trim().isNotEmpty
          ? _colorController.text.trim()
          : null,
      bodyType: _bodyType,
      doors: _doors,
      driveType: _driveType,
    );

    context.read<CarCubit>().addCar(car);
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<CarCubit, CarState>(
      listener: (context, state) {
        if (state is CarSuccess) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(state.message)));
          _formKey.currentState?.reset();
          setState(() {
            _images = [];
            _vehicleType = 'Sedan';
            _transmission = 'Automatic';
            _fuelType = 'Petrol';
            _bodyType = null;
            _driveType = null;
            _doors = null;
            _horsepowerController.clear();
            _fuelConsumptionController.clear();
            _engineSizeController.clear();
            _mileageController.clear();
            _colorController.clear();
          });
        } else if (state is CarError) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(state.message)));
        }
      },
      child: Scaffold(
        appBar: AppBar(title: const Text('Add Car')),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _brandController,
                  decoration: const InputDecoration(
                    labelText: 'Brand',
                    prefixIcon: Icon(Icons.branding_watermark),
                  ),
                  validator: (v) => v == null || v.isEmpty ? 'Required' : null,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _modelController,
                  decoration: const InputDecoration(
                    labelText: 'Model',
                    prefixIcon: Icon(Icons.directions_car),
                  ),
                  validator: (v) => v == null || v.isEmpty ? 'Required' : null,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _yearController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Year',
                    prefixIcon: Icon(Icons.calendar_today),
                  ),
                  validator: (v) => v == null || v.isEmpty ? 'Required' : null,
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  value: _vehicleType,
                  decoration: const InputDecoration(
                    labelText: 'Vehicle Type',
                    prefixIcon: Icon(Icons.category),
                  ),
                  items: ['Sedan', 'SUV', 'Luxury', 'Sports', 'Hatchback']
                      .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                      .toList(),
                  onChanged: (v) => setState(() => _vehicleType = v!),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  value: _transmission,
                  decoration: const InputDecoration(
                    labelText: 'Transmission',
                    prefixIcon: Icon(Icons.settings),
                  ),
                  items: ['Automatic', 'Manual']
                      .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                      .toList(),
                  onChanged: (v) => setState(() => _transmission = v!),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  value: _fuelType,
                  decoration: const InputDecoration(
                    labelText: 'Fuel Type',
                    prefixIcon: Icon(Icons.local_gas_station),
                  ),
                  items: ['Petrol', 'Diesel', 'Electric', 'Hybrid']
                      .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                      .toList(),
                  onChanged: (v) => setState(() => _fuelType = v!),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _seatsController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Seats',
                    prefixIcon: Icon(Icons.event_seat),
                  ),
                  validator: (v) => v == null || v.isEmpty ? 'Required' : null,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _priceController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Price per Day',
                    prefixIcon: Icon(Icons.attach_money),
                  ),
                  validator: (v) => v == null || v.isEmpty ? 'Required' : null,
                ),
                const SizedBox(height: 16),
                const Divider(),
                const SizedBox(height: 8),
                const Text(
                  'Additional Specifications',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _horsepowerController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Horsepower (HP)',
                    prefixIcon: Icon(Icons.speed),
                    hintText: 'Optional',
                  ),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _fuelConsumptionController,
                  keyboardType: TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Fuel Consumption (km/L)',
                    prefixIcon: Icon(Icons.local_gas_station),
                    hintText: 'Optional - e.g., 12.5',
                  ),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _engineSizeController,
                  keyboardType: TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Engine Size (Liters)',
                    prefixIcon: Icon(Icons.engineering),
                    hintText: 'Optional - e.g., 2.0',
                  ),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _mileageController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Mileage (km)',
                    prefixIcon: Icon(Icons.speed_outlined),
                    hintText: 'Optional',
                  ),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _colorController,
                  decoration: const InputDecoration(
                    labelText: 'Color',
                    prefixIcon: Icon(Icons.color_lens),
                    hintText: 'Optional - e.g., Red, Blue, Black',
                  ),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  value: _bodyType,
                  decoration: const InputDecoration(
                    labelText: 'Body Type',
                    prefixIcon: Icon(Icons.directions_car),
                    hintText: 'Optional',
                  ),
                  items:
                      [
                            'Coupe',
                            'Convertible',
                            'Wagon',
                            'Pickup',
                            'Van',
                            'Hatchback',
                            'Sedan',
                            'SUV',
                          ]
                          .map(
                            (e) => DropdownMenuItem(value: e, child: Text(e)),
                          )
                          .toList(),
                  onChanged: (v) => setState(() => _bodyType = v),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<int>(
                  value: _doors,
                  decoration: const InputDecoration(
                    labelText: 'Number of Doors',
                    prefixIcon: Icon(Icons.door_front_door),
                    hintText: 'Optional',
                  ),
                  items: [2, 3, 4, 5]
                      .map(
                        (e) =>
                            DropdownMenuItem(value: e, child: Text('$e Doors')),
                      )
                      .toList(),
                  onChanged: (v) => setState(() => _doors = v),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  value: _driveType,
                  decoration: const InputDecoration(
                    labelText: 'Drive Type',
                    prefixIcon: Icon(Icons.drive_eta),
                    hintText: 'Optional',
                  ),
                  items: ['FWD', 'RWD', 'AWD', '4WD']
                      .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                      .toList(),
                  onChanged: (v) => setState(() => _driveType = v),
                ),
                const SizedBox(height: 16),
                const Divider(),
                const SizedBox(height: 8),
                const Text(
                  'Pick Location',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                LocationPickerWidget(
                  initialLocation: _selectedLocation,
                  initialAddress: _selectedAddress,
                  onLocationSelected: (location, address) {
                    setState(() {
                      _selectedLocation = location;
                      _selectedAddress = address;
                    });
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _descriptionController,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Description',
                    prefixIcon: Icon(Icons.description),
                  ),
                ),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: _pickImage,
                  icon: const Icon(Icons.image),
                  label: const Text('Add Image'),
                ),
                if (_images.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text('${_images.length} image(s) selected'),
                  ),
                const SizedBox(height: 24),
                BlocBuilder<CarCubit, CarState>(
                  builder: (context, state) {
                    final loading = state is CarLoading;
                    return SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: loading ? null : _submit,
                        child: loading
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation(
                                    Colors.white,
                                  ),
                                ),
                              )
                            : const Text('Add Car'),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
