import 'package:flutter/material.dart';
import '../../core/theme/kahaniq_colors.dart';
import '../../core/theme/kahaniq_spacing.dart';
import '../../core/theme/kahaniq_typography.dart';
import '../../core/widgets/primary_button.dart';

class CreatorStudioScreen extends StatefulWidget {
  const CreatorStudioScreen({super.key});

  @override
  State<CreatorStudioScreen> createState() => _CreatorStudioScreenState();
}

class _CreatorStudioScreenState extends State<CreatorStudioScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: KahaniQColors.background,
      appBar: AppBar(
        title: const Text('Creator Studio'),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: KahaniQColors.brandAccent,
          labelColor: KahaniQColors.textPrimary,
          unselectedLabelColor: KahaniQColors.textSecondary,
          tabs: const [
            Tab(text: 'Story Builder'),
            Tab(text: 'Character Builder'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _BuilderForm(
            fields: const [
              'Story Title',
              'Genre (e.g. Romance, Thriller)',
              'Short Description',
              'World Setting',
              'Opening Scene',
            ],
            onPublish: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Story published to KAHANIQ')),
              );
            },
          ),
          _BuilderForm(
            fields: const [
              'Character Name',
              'Personality',
              'Backstory',
              'Speaking Style',
              'Opening Greeting',
            ],
            onPublish: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Character published to KAHANIQ')),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _BuilderForm extends StatelessWidget {
  const _BuilderForm({required this.fields, required this.onPublish});

  final List<String> fields;
  final VoidCallback onPublish;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(KahaniQSpacing.pageHorizontal),
      children: [
        ...fields.map(
          (label) => Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: KahaniQTypography.metadata),
                const SizedBox(height: 6),
                TextField(
                  maxLines: label.contains('Scene') ||
                          label.contains('Backstory') ||
                          label.contains('Description')
                      ? 3
                      : 1,
                  style: KahaniQTypography.body,
                  decoration: InputDecoration(hintText: 'Enter $label'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: onPublish,
                style: OutlinedButton.styleFrom(
                  foregroundColor: KahaniQColors.textPrimary,
                  side: const BorderSide(color: KahaniQColors.border),
                  minimumSize: const Size.fromHeight(50),
                  shape: RoundedRectangleBorder(
                    borderRadius:
                        BorderRadius.circular(KahaniQSpacing.radiusPill),
                  ),
                ),
                child: const Text('Save Draft'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: KahaniQPrimaryButton(
                label: 'Publish',
                onPressed: onPublish,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
