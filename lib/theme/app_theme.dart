import 'package:flutter/material.dart';

const yellow = Color(0xFFF4C430);
const orange = yellow;
const green = Color(0xFF159447);
const red = Color(0xFFD93B3B);
const paleYellow = Color(0xFFFFF3C4);
const paleRed = Color(0xFFFFE1E1);
const ink = Color(0xFF17202A);
const background = Color(0xFFF8F7F4);

ThemeData buildAppTheme() => ThemeData(
  useMaterial3: true,
  scaffoldBackgroundColor: background,
  colorScheme: ColorScheme.fromSeed(
    seedColor: green,
    primary: green,
    secondary: yellow,
    tertiary: red,
    error: red,
  ),
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: Colors.white,
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide.none,
    ),
  ),
);

ThemeData buildDarkTheme() => ThemeData(
  useMaterial3: true,
  brightness: Brightness.dark,
  scaffoldBackgroundColor: const Color(0xFF101418),
  colorScheme: ColorScheme.fromSeed(
    seedColor: green,
    brightness: Brightness.dark,
    primary: green,
    secondary: yellow,
    tertiary: red,
    error: red,
  ),
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: const Color(0xFF1B2229),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide.none,
    ),
  ),
);
