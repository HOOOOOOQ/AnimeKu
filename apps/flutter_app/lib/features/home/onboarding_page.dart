import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

class OnboardingPage extends StatefulWidget { const OnboardingPage({super.key}); @override State<OnboardingPage> createState() => _OnboardingPageState(); }
class _OnboardingPageState extends State<OnboardingPage> {
  final _pages = const [
    _OnboardSlide(icon: Icons.auto_awesome, title: 'A universe of anime', description: 'Explore popular, ongoing and completed series from the live Animeku catalog.', color: Color(0xff8b5cf6)),
    _OnboardSlide(icon: Icons.bookmark_added_outlined, title: 'Keep your place', description: 'Save favorites and pick up where you left off when signed in.', color: Color(0xff3b82f6)),
    _OnboardSlide(icon: Icons.forum_outlined, title: 'Find your community', description: 'Join other fans in Animeku chat. Be kind and follow the community rules.', color: Color(0xffd946ef)),
  ];
  final _controller = PageController(); int _index = 0; bool _busy = false;
  @override void dispose() { _controller.dispose(); super.dispose(); }
  Future<void> _finish() async { if (_busy) return; setState(() => _busy = true); final prefs = await SharedPreferences.getInstance(); await prefs.setBool('animeku.onboardingSeen', true); if (mounted) context.go('/'); }
  @override Widget build(BuildContext context) => Scaffold(body: SafeArea(child: Padding(padding: const EdgeInsets.all(24), child: Column(children: [Align(alignment: Alignment.topLeft, child: TextButton(onPressed: _finish, child: const Text('Skip'))), Expanded(child: PageView(controller: _controller, onPageChanged: (index) => setState(() => _index = index), children: _pages)), Row(mainAxisAlignment: MainAxisAlignment.center, children: List.generate(_pages.length, (i) => AnimatedContainer(duration: const Duration(milliseconds: 200), margin: const EdgeInsets.symmetric(horizontal: 4), width: _index == i ? 22 : 7, height: 7, decoration: BoxDecoration(color: _index == i ? const Color(0xffa78bfa) : Colors.white24, borderRadius: BorderRadius.circular(8))))), const SizedBox(height: 22), SizedBox(width: double.infinity, child: FilledButton(onPressed: _busy ? null : () { if (_index == _pages.length - 1) { _finish(); } else { _controller.nextPage(duration: const Duration(milliseconds: 280), curve: Curves.easeOut); } }, child: Text(_index == _pages.length - 1 ? 'Start exploring' : 'Continue')))]))));
}

class _OnboardSlide extends StatelessWidget { const _OnboardSlide({required this.icon, required this.title, required this.description, required this.color}); final IconData icon; final String title, description; final Color color; @override Widget build(BuildContext context) => Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 500), child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [Container(width: 160, height: 160, decoration: BoxDecoration(borderRadius: BorderRadius.circular(42), gradient: LinearGradient(colors: [color.withValues(alpha: .34), const Color(0xff13131e)]), border: Border.all(color: color.withValues(alpha: .4))), child: Icon(icon, size: 72, color: color)), const SizedBox(height: 34), Text(title, textAlign: TextAlign.center, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800)), const SizedBox(height: 12), Text(description, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white60, fontSize: 15, height: 1.5))]))); }
