import 'package:flutter/material.dart';

class SubCategoryItem {
  final String title;
  bool isSelected;

  SubCategoryItem({
    required this.title,
    this.isSelected = false,
  });
}

class MainCategoryItem {
  final String title;
  final IconData icon;
  final Color bgColor;
  final Color borderColor;
  final Color contentColor;
  final List<SubCategoryItem> subCategories;

  const MainCategoryItem({
    required this.title,
    required this.icon,
    required this.bgColor,
    required this.borderColor,
    required this.contentColor,
    required this.subCategories,
  });
}