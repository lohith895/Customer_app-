import 'package:flutter/material.dart';
import 'grocery_showcase_mobile.dart';

class FoodShowcaseMobile extends StatelessWidget {
  const FoodShowcaseMobile({super.key});

  @override
  Widget build(BuildContext context) {
    return const GroceryShowcaseMobile(businessType: "restaurant");
  }
}
