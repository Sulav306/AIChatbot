import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../utils/constants.dart';

/// Requirement #2: shown right after signup, before any chat access.
/// AuthGate only routes here when `onboardingComplete` is false, and only
/// routes onward to ChatScreen once this screen saves interests.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final Set<String> _selected = {};
  bool _saving = false;

  Future<void> _saveAndContinue() async {
    if (_selected.isEmpty) return;
    setState(() => _saving = true);

    final uid = context.read<AuthService>().currentUser!.uid;
    await context
        .read<FirestoreService>()
        .saveInterests(uid, _selected.toList());

    // No manual navigation needed: AuthGate watches the profile via a
    // Firestore stream, so it reroutes to ChatScreen the instant
    // `onboardingComplete` flips to true.
    if (mounted) setState(() => _saving = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('What are you into?')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Pick a few interests. Your AI companion will tailor its '
                  'answers around these.',
              style: TextStyle(fontSize: 15, color: Colors.black54),
            ),
            const SizedBox(height: 24),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: kInterestOptions.map((option) {
                final label = option['label'] as String;
                final icon = option['icon'] as IconData;
                final isSelected = _selected.contains(label);

                return ChoiceChip(
                  label: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(icon,
                          size: 18,
                          color: isSelected ? Colors.white : Colors.black87),
                      const SizedBox(width: 6),
                      Text(label),
                    ],
                  ),
                  selected: isSelected,
                  selectedColor: AppColors.primary,
                  labelStyle: TextStyle(
                      color: isSelected ? Colors.white : Colors.black87),
                  onSelected: (selected) {
                    setState(() {
                      selected ? _selected.add(label) : _selected.remove(label);
                    });
                  },
                );
              }).toList(),
            ),
            const Spacer(),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed:
                (_selected.isEmpty || _saving) ? null : _saveAndContinue,
                child: _saving
                    ? const SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: Colors.white),
                )
                    : const Text('Continue'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

