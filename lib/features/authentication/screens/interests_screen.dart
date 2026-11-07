
import 'package:flutter/material.dart';
import 'where_to_screen.dart';

class InterestsScreen extends StatefulWidget {
  const InterestsScreen({super.key});

  @override
  State<InterestsScreen> createState() => _InterestsScreenState();
}

class _InterestsScreenState extends State<InterestsScreen> {
  static const Color background = Color(0xFFF8F5EE);
  static const Color dark = Color(0xFF292724);
  static const Color accent = Color(0xFFB75A3C);
  static const Color border = Color(0xFFE6DED1);
  static const Color muted = Color(0xFF8B857B);

  // Selected interests
  final Set<String> selectedInterests = {};

  // Images using Image.network
  final List<Map<String, String>> interests = [
    {
      'name': 'Hiking',
      'image':
          'https://images.unsplash.com/photo-1551632811-561732d1e306?w=500&q=85',
    },
    {
      'name': 'Camping',
      'image':
          'https://images.unsplash.com/photo-1478131143081-80f7f84ca84d?w=500&q=85',
    },
    {
      'name': 'Culture',
      'image':
          'https://images.unsplash.com/photo-1500530855697-b586d89ba3ee?w=500&q=85',
    },
    {
      'name': 'Safari',
      'image':
          'https://images.unsplash.com/photo-1516026672322-bc52d61a55d5?w=500&q=85',
    },
    {
      'name': 'Local food',
      'image':
          'https://images.unsplash.com/photo-1547592180-85f173990554?w=500&q=85',
    },
    {
      'name': 'Dead Sea',
      'image':
          'https://images.unsplash.com/photo-1501785888041-af3ef285b470?w=500&q=85',
    },
  ];

  // Select or unselect an interest
  void toggleInterest(String name) {
    setState(() {
      if (selectedInterests.contains(name)) {
        selectedInterests.remove(name);
      } else {
        selectedInterests.add(name);
      }
    });
  }

  // NEXT -> Where to?
  void goNext() {
    if (selectedInterests.isEmpty) return;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const WhereToScreen(),
      ),
    );
  }

  // SKIP -> Where to?
  void skip() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const WhereToScreen(),
      ),
    );
  }

  Widget buildInterestCard(Map<String, String> interest) {
    final String name = interest['name']!;
    final String imageUrl = interest['image']!;
    final bool isSelected = selectedInterests.contains(name);

    return GestureDetector(
      onTap: () => toggleInterest(name),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(15),
          border: Border.all(
            color: isSelected ? accent : border,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(13),
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Interest image
              Image.network(
                imageUrl,
                fit: BoxFit.cover,
                loadingBuilder: (
                  context,
                  child,
                  loadingProgress,
                ) {
                  if (loadingProgress == null) {
                    return child;
                  }

                  return const Center(
                    child: CircularProgressIndicator(
                      color: accent,
                      strokeWidth: 2,
                    ),
                  );
                },
                errorBuilder: (
                  context,
                  error,
                  stackTrace,
                ) {
                  return Container(
                    color: const Color(0xFFE9DED1),
                    child: const Icon(
                      Icons.landscape_outlined,
                      color: accent,
                      size: 35,
                    ),
                  );
                },
              ),

              // Dark gradient behind text
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      Color(0xCC000000),
                    ],
                    stops: [0.45, 1],
                  ),
                ),
              ),

              // Interest name
              Positioned(
                left: 10,
                bottom: 10,
                child: Text(
                  name,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    shadows: [
                      Shadow(
                        color: Colors.black54,
                        blurRadius: 5,
                      ),
                    ],
                  ),
                ),
              ),

              // Selected check mark
              if (isSelected)
                const Positioned(
                  top: 7,
                  right: 7,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: accent,
                      shape: BoxShape.circle,
                    ),
                    child: SizedBox(
                      width: 24,
                      height: 24,
                      child: Icon(
                        Icons.check,
                        color: Colors.white,
                        size: 16,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 24,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Progress indicator
              Row(
                children: [
                  Expanded(
                    child: Container(
                      height: 3,
                      color: dark,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Container(
                      height: 3,
                      color: border,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 22),

              // Title
              const Text(
                'What do you love?',
                style: TextStyle(
                  fontFamily: 'Georgia',
                  color: dark,
                  fontSize: 29,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 17),

              // Interest images grid
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: interests.length,
                gridDelegate:
                    const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                  childAspectRatio: 1.25,
                ),
                itemBuilder: (context, index) {
                  return buildInterestCard(interests[index]);
                },
              ),

              const SizedBox(height: 22),

              // NEXT button
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed:
                      selectedInterests.isEmpty ? null : goNext,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: dark,
                    disabledBackgroundColor:
                        const Color(0xFFEDE7DA),
                    foregroundColor: Colors.white,
                    disabledForegroundColor: muted,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    'Next',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 12),

              // SKIP button
              Center(
                child: TextButton(
                  onPressed: skip,
                  child: const Text(
                    'Skip',
                    style: TextStyle(
                      color: accent,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
