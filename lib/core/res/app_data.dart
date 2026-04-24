import 'package:flutter/material.dart';
import '../res/app_constants.dart';

class AppData {
  static final List<Map<String, dynamic>> activityLevelOptions = [
    {
      'title': AppConstants.activityLevels[0], // Sedentary
      'desc': 'Mostly sitting, desk job, minimal movement.',
      'icon': Icons.chair_rounded,
      'color': Colors.blueAccent,
    },
    {
      'title': AppConstants.activityLevels[1], // Moderate
      'desc': 'Light activity, walking, occasional gym.',
      'icon': Icons.directions_walk_rounded,
      'color': Colors.orangeAccent,
    },
    {
      'title': AppConstants.activityLevels[2], // Active
      'desc': 'Physical job or regular intense training.',
      'icon': Icons.fitness_center_rounded,
      'color': Colors.redAccent,
    },
  ];

  static final List<Map<String, dynamic>> dietOptions = [
    {
      'title': AppConstants.dietPreferences[0], // Veg
      'desc': 'Purely plant-based / Vegetarian diet.',
      'symbol': 'veg',
      'color': Colors.greenAccent,
    },
    {
       'title': AppConstants.dietPreferences[1], // Non-Veg
       'desc': 'Includes meat, poultry, and eggs.',
       'symbol': 'non-veg',
       'color': Colors.redAccent,
    },
    {
      'title': AppConstants.dietPreferences[2], // Vegan
      'desc': 'Strictly plant-based, no animal products.',
      'symbol': 'vegan',
      'color': Colors.blueAccent,
    },
    {
      'title': AppConstants.dietPreferences[3], // Eggitarian
      'desc': 'Vegetarian diet including eggs.',
      'symbol': 'eggitarian',
      'color': Colors.amberAccent,
    },
    {
      'title': AppConstants.dietPreferences[4], // Keto
      'desc': 'High fat, very low carb nutritional plan.',
      'symbol': 'keto',
      'color': Colors.deepPurpleAccent,
    },
  ];
}
