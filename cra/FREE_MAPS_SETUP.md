# Free Maps Setup Guide - OpenStreetMap

This app uses **OpenStreetMap** which is **completely FREE** and requires **NO API KEY**! 🎉

## What is OpenStreetMap?

OpenStreetMap (OSM) is a free, open-source map service similar to Google Maps. It's maintained by volunteers worldwide and is completely free to use.

## Advantages

✅ **100% Free** - No API key needed  
✅ **No Usage Limits** - Use as much as you want  
✅ **No Credit Card Required**  
✅ **Open Source** - Community-driven  
✅ **Works on All Platforms** - Android, iOS, Web  

## Dependencies Already Added

The following packages are already in your `pubspec.yaml`:

- `flutter_map: ^7.0.2` - Map widget using OpenStreetMap
- `latlong2: ^0.9.1` - Lat/Lng coordinates
- `geolocator: ^13.0.1` - Get device location
- `geocoding: ^3.0.0` - Convert coordinates to addresses

## Setup Instructions

### 1. Install Dependencies

```bash
flutter pub get
```

### 2. Android Permissions

Add to `android/app/src/main/AndroidManifest.xml`:

```xml
<uses-permission android:name="android.permission.INTERNET"/>
<uses-permission android:name="android.permission.ACCESS_FINE_LOCATION"/>
<uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION"/>
```

### 3. iOS Permissions

Add to `ios/Runner/Info.plist`:

```xml
<key>NSLocationWhenInUseUsageDescription</key>
<string>We need your location to show nearby cars and help you pick a location.</string>
<key>NSLocationAlwaysUsageDescription</key>
<string>We need your location to show nearby cars and help you pick a location.</string>
```

### 4. Web Configuration (Optional)

For web, you may need to add to `web/index.html`:

```html
<meta name="viewport" content="width=device-width, initial-scale=1.0">
```

### 5. That's It! 🎉

No API keys, no configuration files, no billing setup needed!

## Usage

The location picker is already integrated in:
- **Admin Panel** → **Add Car** → Location picker

Users can:
- Tap on map to select location
- Use "Current Location" button
- See selected address and coordinates
- Drag marker (if needed)

## Features

✅ Interactive map with tap-to-select  
✅ Current location detection  
✅ Address geocoding (coordinates → address)  
✅ Visual marker on selected location  
✅ Works offline (cached tiles)  

## Troubleshooting

### Maps not showing:
- Check internet connection (needed for first load)
- Verify permissions are granted
- Check terminal for errors

### Location not working:
- Ensure location permissions are granted
- Check that location services are enabled on device
- Verify permissions in AndroidManifest.xml / Info.plist

### Address not showing:
- Check internet connection (geocoding needs internet)
- Verify geocoding package is installed

## Comparison with Google Maps

| Feature | OpenStreetMap (This App) | Google Maps |
|---------|-------------------------|-------------|
| Cost | **FREE** | Paid after free tier |
| API Key | **Not Required** | Required |
| Setup | **5 minutes** | 30+ minutes |
| Usage Limits | **Unlimited** | Limited free tier |
| Credit Card | **Not Required** | Required for billing |

## Need Help?

- [Flutter Map Documentation](https://docs.flet.dev/controls/map)
- [OpenStreetMap](https://www.openstreetmap.org/)
- [Geolocator Package](https://pub.dev/packages/geolocator)

## Notes

- OpenStreetMap tiles are free but should be used responsibly
- For high-traffic apps, consider using your own tile server
- The app uses standard OSM tile servers which are fine for development and moderate use
- All location data stays on your device - no tracking!

Enjoy your free maps! 🗺️✨

