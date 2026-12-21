import 'package:flutter/material.dart';
import '../../../core/widgets/v5_kit.dart';
import '../../../core/widgets/js_components.dart';

import '../models/provider_data.dart';
import '../widgets/guides_widgets.dart';
import 'package_details_screen.dart';
import '../../../core/theme/js_palette.dart';

class PackagesScreen extends StatefulWidget {
  const PackagesScreen({super.key});

  @override
  State<PackagesScreen> createState() => _PackagesScreenState();
}

class _PackagesScreenState extends State<PackagesScreen> {
  String selectedCategory = 'All';

  final List<String> categories = ['All', 'Hiking', 'Culture', 'Camping'];

  @override
  Widget build(BuildContext context) {
    final filteredPackages = demoPackages.where((package) {
      return selectedCategory == 'All' || package.category == selectedCategory;
    }).toList();

    return GpPage(
      title: context.tr('Packages', 'الباقات'),
      children: [
        // Category filters
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: categories.map((category) {
              return Padding(
                padding: const EdgeInsets.only(right: 7),
                child: gpChip(
                  context.tr(category, const {'All': 'الكل', 'Hiking': 'المشي', 'Culture': 'الثقافة', 'Camping': 'التخييم'}[category]),
                  selected: selectedCategory == category,
                  onTap: () {
                    setState(() {
                      selectedCategory = category;
                    });
                  },
                ),
              );
            }).toList(),
          ),
        ),

        const SizedBox(height: 16),

        // Package cards
        if (filteredPackages.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 35),
            child: Center(
              child: gpText(context.tr('No packages available', 'لا توجد باقات متاحة'), color: gpSoft),
            ),
          ),

        ...filteredPackages.map((package) {
          return _buildPackageCard(context, package);
        }),

        const SizedBox(height: 20),
      ],
    );
  }

  Widget _buildPackageCard(BuildContext context, TripPackage package) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: JsPalette.surface,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: gpLine, width: 0.7),
      ),
      child: InkWell(
        onTap: () => _openDetails(context, package),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Package image and duration
            SizedBox(
              height: 170,
              width: double.infinity,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  gpPhoto(package.image, height: 170),

                  Positioned(
                    top: 10,
                    left: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: JsPalette.surface,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: gpText(
                        context.tr(package.duration, demoProviderAr[package.duration]),
                        size: 10,
                        weight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            Padding(
              padding: const EdgeInsets.all(13),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Package name
                  gpText(context.tr(package.title, demoProviderAr[package.title]), size: 16, weight: FontWeight.bold),

                  const SizedBox(height: 7),

                  // Category
                  gpText(context.tr(package.category, const {'Hiking': 'المشي', 'Culture': 'الثقافة', 'Camping': 'التخييم'}[package.category]), size: 11, color: gpSoft),

                  const SizedBox(height: 12),

                  // Rating and price
                  Row(
                    children: [
                      const Icon(
                        Icons.star,
                        color: Color(0xFFC59B5F),
                        size: 16,
                      ),
                      const SizedBox(width: 4),
                      gpText('4.9 (58)', size: 11, color: gpSoft),

                      const Spacer(),

                      gpText(context.tr('From ', 'يبدأ من '), size: 11, color: gpSoft),
                      gpText(
                        jodText(context, '${package.price}'),
                        size: 14,
                        weight: FontWeight.bold,
                      ),
                    ],
                  ),

                  const SizedBox(height: 12),

                  // Details button
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      onPressed: () {
                        _openDetails(context, package);
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: gpClay,
                        side: BorderSide(color: gpClay),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(11),
                        ),
                      ),
                      child: Text(
                        context.tr('View package details', 'عرض تفاصيل الباقة'),
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openDetails(BuildContext context, TripPackage package) {
    gpOpen(context, PackageDetailsScreen(package: package));
  }
}
