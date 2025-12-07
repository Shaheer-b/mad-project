import 'dart:convert';
import 'dart:io';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:path_provider/path_provider.dart';

class DriverVerificationService {
  final TextRecognizer _textRecognizer = TextRecognizer();

  Future<void> dispose() async {
    await _textRecognizer.close();
  }

  /// Extract text from license image using OCR
  Future<String> extractTextFromImage(String base64Image) async {
    File? tempFile;
    try {
      print('🔄 [DriverVerificationService] Starting OCR text extraction');

      // Decode base64 to bytes
      final imageBytes = base64Decode(base64Image);

      // Create a temporary file for the image
      final tempDir = await getTemporaryDirectory();
      tempFile = File(
        '${tempDir.path}/license_${DateTime.now().millisecondsSinceEpoch}.jpg',
      );
      await tempFile.writeAsBytes(imageBytes);

      // Create InputImage from file path
      final inputImage = InputImage.fromFilePath(tempFile.path);

      // Perform OCR
      final RecognizedText recognizedText = await _textRecognizer.processImage(
        inputImage,
      );

      // Extract all text
      String extractedText = '';
      for (TextBlock block in recognizedText.blocks) {
        for (TextLine line in block.lines) {
          extractedText += '${line.text}\n';
        }
      }

      print('\n' + '=' * 80);
      print('✅ [DriverVerificationService] OCR EXTRACTION COMPLETED');
      print('=' * 80);
      print('📊 Total characters extracted: ${extractedText.length}');
      print('📊 Total lines: ${extractedText.split('\n').length}');
      print('-' * 80);
      print('📄 FULL OCR EXTRACTED TEXT:');
      print('-' * 80);
      print(extractedText);
      print('-' * 80);
      print('📄 EXTRACTED TEXT (formatted with line numbers):');
      print('-' * 80);
      final lines = extractedText.split('\n');
      for (int i = 0; i < lines.length; i++) {
        if (lines[i].trim().isNotEmpty) {
          print('Line ${i + 1}: ${lines[i]}');
        }
      }
      print('=' * 80 + '\n');

      return extractedText.trim();
    } catch (e, stackTrace) {
      print('❌ [DriverVerificationService] Error extracting text: $e');
      print('📍 Stack trace: $stackTrace');
      rethrow;
    } finally {
      // Clean up temporary file
      try {
        if (tempFile != null && await tempFile.exists()) {
          await tempFile.delete();
        }
      } catch (e) {
        print('⚠️ [DriverVerificationService] Error deleting temp file: $e');
      }
    }
  }

  /// Extract license information from OCR text
  Map<String, String?> extractLicenseInfo(String ocrText) {
    final text = ocrText.toLowerCase();
    final lines = ocrText.split('\n');

    String? licenseNumber;
    String? name;
    String? expiryDate;
    String? dob;

    // Improved license number extraction for Pakistani licenses
    // Pattern 1: Look for "License No." or "License No" followed by alphanumeric with dashes
    // Examples: "FD-21-9705", "35877", "ABC-123-456"
    final licenseNoPattern = RegExp(
      r'(?:license\s*no\.?\s*:?\s*|lic\s*no\.?\s*:?\s*)([A-Z0-9\-]{4,25})',
      caseSensitive: false,
    );

    // Pattern 2: Alphanumeric with dashes pattern (e.g., FD-21-9705, ABC-123-456)
    final alphanumericWithDashesPattern = RegExp(
      r'\b([A-Z]{1,5}[-]?[0-9]{1,5}[-]?[0-9]{3,10})\b',
      caseSensitive: false,
    );

    // Pattern 3: Standalone number sequences (4-20 digits) that appear after "License" keywords
    final standaloneNumberPattern = RegExp(r'\b([0-9]{4,20})\b');

    // Pattern 4: Alphanumeric license numbers without dashes
    final alphanumericPattern = RegExp(
      r'\b([A-Z0-9]{4,20})\b',
      caseSensitive: false,
    );

    // First, try to find "License No." pattern (handles alphanumeric with dashes)
    for (final line in lines) {
      final match = licenseNoPattern.firstMatch(line);
      if (match != null && match.group(1) != null) {
        licenseNumber = match.group(1)!.trim();
        print(
          '📋 [DriverVerificationService] Found license number via pattern 1: $licenseNumber',
        );
        break;
      }
    }

    // Pattern 2: Look for alphanumeric with dashes (e.g., FD-21-9705)
    if (licenseNumber == null || licenseNumber.isEmpty) {
      for (final line in lines) {
        // Skip lines that look like dates or CNIC
        if (line.contains('CNIC') ||
            RegExp(r'\d{2}[-/]\d{2}[-/]\d{2,4}').hasMatch(line)) {
          continue;
        }
        final match = alphanumericWithDashesPattern.firstMatch(line);
        if (match != null) {
          final potentialNumber = match.group(1)!.trim();
          // Validate it's not a CNIC (Pakistani ID format: 31202-9012328-5 has more digits)
          if (potentialNumber.length >= 4 &&
              potentialNumber.length <= 25 &&
              !RegExp(r'^\d{5}-\d{7}-\d$').hasMatch(potentialNumber)) {
            licenseNumber = potentialNumber;
            print(
              '📋 [DriverVerificationService] Found license number via pattern 2 (alphanumeric with dashes): $licenseNumber',
            );
            break;
          }
        }
      }
    }

    // Pattern 3: Look for numbers near "License" keywords
    if (licenseNumber == null || licenseNumber.isEmpty) {
      for (int i = 0; i < lines.length; i++) {
        final line = lines[i].toLowerCase();
        if (line.contains('license') || line.contains('lic no')) {
          // Check current line for alphanumeric with dashes first
          final dashMatch = alphanumericWithDashesPattern.firstMatch(lines[i]);
          if (dashMatch != null) {
            final potentialNumber = dashMatch.group(1)!.trim();
            if (potentialNumber.length >= 4 &&
                potentialNumber.length <= 25 &&
                !RegExp(r'^\d{5}-\d{7}-\d$').hasMatch(potentialNumber)) {
              licenseNumber = potentialNumber;
              print(
                '📋 [DriverVerificationService] Found license number via pattern 3 (near License keyword): $licenseNumber',
              );
              break;
            }
          }
          // Check current line for numbers
          final match = standaloneNumberPattern.firstMatch(lines[i]);
          if (match != null) {
            final potentialNumber = match.group(1)!.trim();
            // Validate it's not a date or CNIC
            if (!potentialNumber.contains('-') &&
                potentialNumber.length >= 4 &&
                potentialNumber.length <= 20) {
              licenseNumber = potentialNumber;
              print(
                '📋 [DriverVerificationService] Found license number via pattern 3 (numeric): $licenseNumber',
              );
              break;
            }
          }
          // Check next line if current line has "License" keyword
          if (i + 1 < lines.length) {
            final nextDashMatch = alphanumericWithDashesPattern.firstMatch(
              lines[i + 1],
            );
            if (nextDashMatch != null) {
              final potentialNumber = nextDashMatch.group(1)!.trim();
              if (potentialNumber.length >= 4 &&
                  potentialNumber.length <= 25 &&
                  !RegExp(r'^\d{5}-\d{7}-\d$').hasMatch(potentialNumber)) {
                licenseNumber = potentialNumber;
                print(
                  '📋 [DriverVerificationService] Found license number via pattern 3 (next line, alphanumeric): $licenseNumber',
                );
                break;
              }
            }
            final nextMatch = standaloneNumberPattern.firstMatch(lines[i + 1]);
            if (nextMatch != null) {
              final potentialNumber = nextMatch.group(1)!.trim();
              if (!potentialNumber.contains('-') &&
                  potentialNumber.length >= 4 &&
                  potentialNumber.length <= 20) {
                licenseNumber = potentialNumber;
                print(
                  '📋 [DriverVerificationService] Found license number via pattern 3 (next line, numeric): $licenseNumber',
                );
                break;
              }
            }
          }
        }
      }
    }

    // Pattern 4: Try alphanumeric pattern (without dashes)
    if (licenseNumber == null || licenseNumber.isEmpty) {
      for (final line in lines) {
        // Skip lines that look like dates or CNIC
        if (line.contains('CNIC') ||
            line.contains('Date') ||
            RegExp(r'\d{2}[-/]\d{2}[-/]\d{2,4}').hasMatch(line)) {
          continue;
        }
        final match = alphanumericPattern.firstMatch(line);
        if (match != null) {
          final potentialNumber = match.group(1)!.trim();
          // Accept both numeric-only and alphanumeric
          if (potentialNumber.length >= 4 && potentialNumber.length <= 20) {
            licenseNumber = potentialNumber;
            print(
              '📋 [DriverVerificationService] Found license number via pattern 4 (alphanumeric): $licenseNumber',
            );
            break;
          }
        }
      }
    }

    // Final fallback: Extract all numeric sequences and pick the most likely one
    if (licenseNumber == null || licenseNumber.isEmpty) {
      final allNumbers = <String>[];
      for (final line in lines) {
        // Skip lines with dates or CNIC
        if (line.contains('CNIC') ||
            RegExp(r'\d{2}[-/]\d{2}[-/]\d{2,4}').hasMatch(line)) {
          continue;
        }
        final matches = standaloneNumberPattern.allMatches(line);
        for (final match in matches) {
          final num = match.group(1)!.trim();
          // Filter out dates, years, and very short/long numbers
          if (num.length >= 4 &&
              num.length <= 20 &&
              !num.contains('-') &&
              int.tryParse(num) != null) {
            allNumbers.add(num);
          }
        }
      }

      // If we found numbers, pick the first one that's not a year (not 19xx or 20xx)
      if (allNumbers.isNotEmpty) {
        for (final num in allNumbers) {
          final numInt = int.tryParse(num);
          // Skip if it looks like a year
          if (numInt != null &&
              (numInt < 1900 || numInt > 2100 || num.length == 4)) {
            // But if it's 4-6 digits and not a year range, it might be the license
            if (num.length >= 4 && num.length <= 6) {
              licenseNumber = num;
              print(
                '📋 [DriverVerificationService] Found license number via fallback: $licenseNumber',
              );
              break;
            }
            continue;
          }
          licenseNumber = num;
          print(
            '📋 [DriverVerificationService] Found license number via fallback: $licenseNumber',
          );
          break;
        }
      }
    }

    // Try to find name (usually appears early in the text, 2-4 words)
    for (final line in lines.take(10)) {
      final words = line.trim().split(RegExp(r'\s+'));
      if (words.length >= 2 && words.length <= 4) {
        final potentialName = words.join(' ');
        if (potentialName.length > 5 && potentialName.length < 50) {
          // Check if it doesn't contain common license keywords
          if (!text.contains('license') &&
              !text.contains('driver') &&
              !text.contains('expiry') &&
              !text.contains('date')) {
            name = potentialName;
            break;
          }
        }
      }
    }

    // Try to find expiry date (various formats)
    final datePatterns = [
      RegExp(r'\d{2}[/-]\d{2}[/-]\d{4}'), // DD/MM/YYYY or DD-MM-YYYY
      RegExp(r'\d{4}[/-]\d{2}[/-]\d{2}'), // YYYY/MM/DD or YYYY-MM-DD
      RegExp(r'\d{2}[/-]\d{2}[/-]\d{2}'), // DD/MM/YY or DD-MM-YY
    ];

    for (final pattern in datePatterns) {
      final matches = pattern.allMatches(ocrText);
      if (matches.isNotEmpty) {
        // Usually the last date found is the expiry date
        expiryDate = matches.last.group(0);
        // If there are multiple dates, the first might be DOB
        if (matches.length > 1) {
          dob = matches.first.group(0);
        }
        break;
      }
    }

    return {
      'licenseNumber': licenseNumber,
      'name': name,
      'expiryDate': expiryDate,
      'dob': dob,
    };
  }

  /// Verify driver license
  Future<Map<String, dynamic>> verifyDriverLicense({
    required String userFullName,
    required String licenseNumber,
    required DateTime expiryDate,
    required String frontImageBase64,
    required String backImageBase64,
  }) async {
    try {
      print(
        '🔄 [DriverVerificationService] Starting driver license verification',
      );
      print('👤 [DriverVerificationService] User name: $userFullName');
      print('📄 [DriverVerificationService] License number: $licenseNumber');
      print('📅 [DriverVerificationService] Expiry date: $expiryDate');

      final verificationResult = <String, dynamic>{
        'verified': false,
        'status': 'failed',
        'reason': '',
      };

      // Extract text from front image
      String frontText = '';
      try {
        frontText = await extractTextFromImage(frontImageBase64);
      } catch (e) {
        print(
          '⚠️ [DriverVerificationService] Failed to extract text from front image: $e',
        );
        verificationResult['reason'] =
            'Unable to read license front image. Please ensure the image is clear and well-lit.';
        return verificationResult;
      }

      // Extract text from back image
      String backText = '';
      try {
        backText = await extractTextFromImage(backImageBase64);
      } catch (e) {
        print(
          '⚠️ [DriverVerificationService] Failed to extract text from back image: $e',
        );
        verificationResult['reason'] =
            'Unable to read license back image. Please ensure the image is clear and well-lit.';
        return verificationResult;
      }

      // Combine text from both images
      final combinedText = '$frontText\n$backText';

      print('\n' + '=' * 80);
      print(
        '🔄 [DriverVerificationService] COMBINING FRONT AND BACK IMAGE TEXT',
      );
      print('=' * 80);
      print('📄 Combined OCR text (${combinedText.length} chars):');
      print('-' * 80);
      print(combinedText);
      print('-' * 80);
      print('📊 Front image text length: ${frontText.length} chars');
      print('📊 Back image text length: ${backText.length} chars');
      print('=' * 80 + '\n');

      // Extract license information from OCR text
      final extractedInfo = extractLicenseInfo(combinedText);

      print('\n' + '=' * 80);
      print('📋 [DriverVerificationService] EXTRACTED LICENSE INFORMATION');
      print('=' * 80);
      print('License Number: ${extractedInfo['licenseNumber'] ?? 'NOT FOUND'}');
      print('Name: ${extractedInfo['name'] ?? 'NOT FOUND'}');
      print('Expiry Date: ${extractedInfo['expiryDate'] ?? 'NOT FOUND'}');
      print('Date of Birth: ${extractedInfo['dob'] ?? 'NOT FOUND'}');
      print('=' * 80 + '\n');

      // Check if license number matches (improved matching)
      // Normalize: remove spaces, keep dashes for comparison, convert to uppercase
      final extractedLicenseNumber = extractedInfo['licenseNumber']
          ?.trim()
          .replaceAll(RegExp(r'\s+'), '') // Remove spaces
          .toUpperCase();
      final providedLicenseNumber = licenseNumber
          .trim()
          .replaceAll(RegExp(r'\s+'), '') // Remove spaces
          .toUpperCase();

      // Also create versions without dashes for flexible matching
      final extractedNoDashes =
          extractedLicenseNumber?.replaceAll(RegExp(r'[-_\.]'), '') ?? '';
      final providedNoDashes = providedLicenseNumber.replaceAll(
        RegExp(r'[-_\.]'),
        '',
      );

      print('🔍 [DriverVerificationService] License number comparison:');
      print('   Provided: "$providedLicenseNumber"');
      print('   Extracted: "$extractedLicenseNumber"');

      if (extractedLicenseNumber == null || extractedLicenseNumber.isEmpty) {
        verificationResult['reason'] =
            'Could not read license number from the image. Please ensure the license number is clearly visible.';
        return verificationResult;
      }

      // At this point, extractedLicenseNumber is guaranteed to be non-null and non-empty
      // Improved matching logic (handles alphanumeric with dashes)
      // STRICT MATCHING: License numbers must match exactly or with minimal OCR errors
      bool licenseMatch = false;

      // Exact match (with dashes) - STRICTEST
      if (extractedLicenseNumber == providedLicenseNumber) {
        licenseMatch = true;
        print(
          '✅ [DriverVerificationService] Exact license number match (with dashes)',
        );
      }
      // Exact match (without dashes) - STRICT
      else if (extractedNoDashes == providedNoDashes &&
          extractedNoDashes.isNotEmpty) {
        licenseMatch = true;
        print(
          '✅ [DriverVerificationService] Exact license number match (without dashes)',
        );
      }
      // Similarity match (for OCR errors - STRICT: only allow 1 character difference in middle, NOT in last digits)
      else if (extractedNoDashes.isNotEmpty &&
          extractedNoDashes.length == providedNoDashes.length) {
        // Only allow similarity if lengths match (prevents partial matches)
        if (_areLicenseNumbersSimilarStrict(
          extractedNoDashes,
          providedNoDashes,
        )) {
          licenseMatch = true;
          print(
            '✅ [DriverVerificationService] Similar license number match (strict fuzzy, 1 char difference allowed)',
          );
        } else {
          print(
            '❌ [DriverVerificationService] License numbers similar but last digits must match exactly',
          );
        }
      }
      // NO partial matches, NO contains matches, NO last-character-only matches
      // License numbers must match exactly or with minimal OCR errors (1 char in middle only)

      if (!licenseMatch) {
        print('⚠️ [DriverVerificationService] License number mismatch');
        print('   Provided: $providedLicenseNumber');
        print('   Extracted: $extractedLicenseNumber');
        verificationResult['reason'] =
            'License number on the document does not match the provided license number.';
        return verificationResult;
      }

      // Check if name matches (fuzzy match)
      final extractedName = extractedInfo['name']?.toLowerCase().trim();
      final userFullNameLower = userFullName.toLowerCase().trim();

      if (extractedName != null && extractedName.isNotEmpty) {
        // Check if names are similar (at least 60% match)
        final nameSimilarity = _calculateSimilarity(
          extractedName,
          userFullNameLower,
        );
        if (nameSimilarity < 0.6) {
          print('⚠️ [DriverVerificationService] Name mismatch');
          print('   User name: $userFullNameLower');
          print('   Extracted name: $extractedName');
          verificationResult['reason'] =
              'Name on the license does not match your profile name.';
          return verificationResult;
        }
      } else {
        print(
          '⚠️ [DriverVerificationService] Could not extract name from license',
        );
        // Don't fail verification if name can't be extracted, as it's harder to detect
      }

      // Check if license is expired
      final now = DateTime.now();
      if (expiryDate.isBefore(now)) {
        print('⚠️ [DriverVerificationService] License is expired');
        verificationResult['reason'] =
            'Driver license has expired. Please renew your license before booking a car.';
        return verificationResult;
      }

      // Check if license expires within 30 days
      final daysUntilExpiry = expiryDate.difference(now).inDays;
      if (daysUntilExpiry < 30) {
        print(
          '⚠️ [DriverVerificationService] License expires soon (${daysUntilExpiry} days)',
        );
        // Still verify, but this could be a warning
      }

      // All checks passed
      print('✅ [DriverVerificationService] License verification successful');
      verificationResult['verified'] = true;
      verificationResult['status'] = 'verified';
      verificationResult['reason'] = 'License verified successfully';

      return verificationResult;
    } catch (e, stackTrace) {
      print('❌ [DriverVerificationService] Error during verification: $e');
      print('📍 Stack trace: $stackTrace');
      return {
        'verified': false,
        'status': 'failed',
        'reason': 'An error occurred during verification. Please try again.',
      };
    }
  }

  /// Calculate similarity between two strings (simple Levenshtein-based)
  double _calculateSimilarity(String s1, String s2) {
    if (s1 == s2) return 1.0;
    if (s1.isEmpty || s2.isEmpty) return 0.0;

    // Check if one contains the other
    if (s1.contains(s2) || s2.contains(s1)) {
      return 0.8;
    }

    // Simple word-based similarity
    final words1 = s1.split(RegExp(r'\s+'));
    final words2 = s2.split(RegExp(r'\s+'));

    int matches = 0;
    for (final word1 in words1) {
      for (final word2 in words2) {
        if (word1 == word2 || word1.contains(word2) || word2.contains(word1)) {
          matches++;
          break;
        }
      }
    }

    return matches / (words1.length + words2.length - matches);
  }

  /// Check if two license numbers are similar (STRICT: only 1 character difference allowed, NOT in last 3 digits)
  bool _areLicenseNumbersSimilarStrict(String num1, String num2) {
    if (num1 == num2) return true;

    // Must have same length
    if (num1.length != num2.length) return false;

    // Last 3 digits MUST match exactly (most important part of license number)
    if (num1.length >= 3 && num2.length >= 3) {
      final num1Last3 = num1.substring(num1.length - 3);
      final num2Last3 = num2.substring(num2.length - 3);
      if (num1Last3 != num2Last3) {
        print(
          '❌ [DriverVerificationService] Last 3 digits do not match: "$num1Last3" vs "$num2Last3"',
        );
        return false;
      }
    }

    // Count differences in the remaining part (excluding last 3 digits)
    int differences = 0;
    final checkLength = num1.length > 3 ? num1.length - 3 : 0;

    for (int i = 0; i < checkLength; i++) {
      if (num1[i] != num2[i]) {
        differences++;
      }
    }

    // Allow ONLY 1 character difference in the prefix/middle part
    // This handles OCR errors like reading 'O' as '0' or 'I' as '1' in the beginning
    if (differences <= 1) {
      print(
        '✅ [DriverVerificationService] Similar match: $differences difference(s) in prefix, last 3 digits match',
      );
      return true;
    }

    print(
      '❌ [DriverVerificationService] Too many differences: $differences (max allowed: 1)',
    );
    return false;
  }
}
