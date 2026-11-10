import 'package:flutter/material.dart';
import '../models/provider_data.dart';
import '../widgets/guides_widgets.dart';
import 'package_details_screen.dart';

class PackagesScreen extends StatefulWidget {
  const PackagesScreen({super.key});
  @override
  State<PackagesScreen> createState() => _PackagesScreenState();
}

class _PackagesScreenState extends State<PackagesScreen> {
  String category = 'All';
  @override
  Widget build(BuildContext context) => GpPage(
    title: 'Packages',
    children: [
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: ['All', 'Hiking', 'Culture', 'Camping']
              .map(
                (c) => Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: gpChip(
                    c,
                    selected: category == c,
                    onTap: () => setState(() => category = c),
                  ),
                ),
              )
              .toList(),
        ),
      ),
      const SizedBox(height: 14),
      ...demoPackages
          .where((p) => category == 'All' || p.category == category)
          .map(
            (p) => InkWell(
              onTap: () => gpOpen(context, PackageDetailsScreen(package: p)),
              child: Container(
                margin: const EdgeInsets.only(bottom: 13),
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Stack(
                      children: [
                        gpPhoto(p.image, height: 170),
                        Positioned(top: 9, left: 9, child: gpChip(p.duration)),
                      ],
                    ),
                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          gpText(p.title, size: 15, weight: FontWeight.bold),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              gpText('★ 4.9 (58)', size: 11, color: gpSoft),
                              const Spacer(),
                              gpText(
                                'From  JOD ${p.price}',
                                size: 12,
                                weight: FontWeight.bold,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
    ],
  );
}
