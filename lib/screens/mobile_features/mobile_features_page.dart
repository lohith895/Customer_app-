import 'package:flutter/material.dart';

import '../../utils/image_utils.dart';
import '../../utils/app_assets.dart';
import '../../utils/app_constants.dart';
import '../../utils/features_data.dart';
import '../../widgets/benefit_tile.dart';
import '../../widgets/feature_detail_card.dart';
import '../../widgets/feature_overview_tile.dart';
import '../../widgets/features_page_header.dart';
import '../../widgets/section_card.dart';

class MobileFeaturesPage extends StatefulWidget {
  const MobileFeaturesPage({super.key});

  static const String routeName = '/features';

  @override
  State<MobileFeaturesPage> createState() => _MobileFeaturesPageState();
}

class _MobileFeaturesPageState extends State<MobileFeaturesPage> {
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.jumpTo(0);
      }
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppConstants.backgroundColor,
      body: Column(
        children: [
          FeaturesPageHeader(
            title: 'Features',
            onBackPressed: () {
              if (Navigator.of(context).canPop()) {
                Navigator.of(context).pop();
              } else {
                Navigator.of(context).pushReplacementNamed('/');
              }
            },
          ),
          Expanded(
            child: SingleChildScrollView(
              controller: _scrollController,
              padding: const EdgeInsets.only(bottom: 24),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: AppConstants.maxContentWidth,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SectionCard(
                          padding: EdgeInsets.zero,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(
                              AppConstants.sectionRadius,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                ImageUtils.buildImage(
                                  AppAssets.aboutUs,
                                  height: 176,
                                  width: double.infinity,
                                  fit: BoxFit.cover,
                                  errorWidget: Container(
                                    height: 176,
                                    color: const Color(0xFFF1F5F9),
                                    alignment: Alignment.center,
                                    child: const Icon(
                                      Icons.image_outlined,
                                      color: Color(0xFF94A3B8),
                                      size: 32,
                                    ),
                                  ),
                                ),
                                const Padding(
                                  padding: EdgeInsets.all(16),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Key features',
                                        style: TextStyle(
                                          fontSize: 22,
                                          height: 1.3,
                                          fontWeight: FontWeight.w600,
                                          color:
                                              AppConstants.headingTextColor,
                                        ),
                                      ),
                                      SizedBox(height: 8),
                                      Text(
                                        '* features are upcoming ones',
                                        style: TextStyle(
                                          fontSize: 14,
                                          height: 1.5,
                                          color: AppConstants.mutedTextColor,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        SectionCard(
                          child: GridView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: teamMembers.length,
                            gridDelegate:
                                const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 2,
                              mainAxisSpacing: 12,
                              crossAxisSpacing: 12,
                              mainAxisExtent: 142,
                            ),
                            itemBuilder: (context, index) {
                              final item = teamMembers[index];
                              return FeatureOverviewTile(
                                label: item.name,
                                assetPath: item.assetPath,
                              );
                            },
                          ),
                        ),
                        const SizedBox(height: 12),
                        const SectionCard(
                          child: Text(
                            'More About Our Features',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w600,
                              color: AppConstants.headingTextColor,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        for (final feature in features) ...[
                          FeatureDetailCard(item: feature),
                          const SizedBox(height: 12),
                        ],
                        SectionCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Benefits of Using this platform',
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w600,
                                  color: AppConstants.headingTextColor,
                                ),
                              ),
                              const SizedBox(height: 16),
                              GridView.builder(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                itemCount: benefits.length,
                                gridDelegate:
                                    const SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: 2,
                                  mainAxisSpacing: 12,
                                  crossAxisSpacing: 12,
                                  mainAxisExtent: 78,
                                ),
                                itemBuilder: (context, index) {
                                  return BenefitTile(label: benefits[index]);
                                },
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
