import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:shared_preferences/shared_preferences.dart';

part 'theme_state.dart';

class ThemeCubit extends Cubit<ThemeState> {
  static const String _themeKey = 'is_dark_mode';

  ThemeCubit() : super(const ThemeInitial(isDarkMode: false)) {
    _loadTheme();
  }

  Future<void> _loadTheme() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final isDarkMode = prefs.getBool(_themeKey) ?? false;
      print('🔄 [ThemeCubit] Loaded theme preference: ${isDarkMode ? "Dark" : "Light"}');
      emit(ThemeLoaded(isDarkMode));
    } catch (e) {
      print('❌ [ThemeCubit] Error loading theme: $e');
      emit(const ThemeLoaded(false));
    }
  }

  Future<void> toggleTheme() async {
    try {
      final currentState = state;
      bool newTheme;
      
      if (currentState is ThemeLoaded) {
        newTheme = !currentState.isDarkMode;
      } else {
        newTheme = true; // Default to dark if initial
      }

      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_themeKey, newTheme);
      
      print('✅ [ThemeCubit] Theme toggled to: ${newTheme ? "Dark" : "Light"}');
      emit(ThemeLoaded(newTheme));
    } catch (e) {
      print('❌ [ThemeCubit] Error toggling theme: $e');
    }
  }

  Future<void> setTheme(bool isDarkMode) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_themeKey, isDarkMode);
      
      print('✅ [ThemeCubit] Theme set to: ${isDarkMode ? "Dark" : "Light"}');
      emit(ThemeLoaded(isDarkMode));
    } catch (e) {
      print('❌ [ThemeCubit] Error setting theme: $e');
    }
  }

  bool get isDarkMode {
    final currentState = state;
    if (currentState is ThemeLoaded) {
      return currentState.isDarkMode;
    }
    return false;
  }
}



