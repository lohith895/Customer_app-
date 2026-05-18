import 'package:flutter/material.dart';
import 'grocery_showcase_mobile.dart';

class MedicineShowcaseMobile extends StatelessWidget {
  const MedicineShowcaseMobile({super.key});

  @override
  Widget build(BuildContext context) {
    return const GroceryShowcaseMobile(businessType: "pharmacy");
  }
}
