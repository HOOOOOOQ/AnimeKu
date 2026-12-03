import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SplashPage extends StatefulWidget { const SplashPage({super.key}); @override State<SplashPage> createState() => _SplashPageState(); }
class _SplashPageState extends State<SplashPage> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..forward();
  @override void initState() { super.initState(); Timer(const Duration(milliseconds: 1350), () => _route()); }
  Future<void> _route() async { try { final prefs = await SharedPreferences.getInstance(); if (mounted) context.go(prefs.getBool('animeku.onboardingSeen') == true ? '/' : '/onboarding'); } catch (error) { debugPrint('Onboarding preference unavailable: $error'); if (mounted) context.go('/onboarding'); } }
  @override void dispose() { _controller.dispose(); super.dispose(); }
  @override Widget build(BuildContext context) => Scaffold(body: Center(child: FadeTransition(opacity: CurvedAnimation(parent: _controller, curve: Curves.easeOut), child: ScaleTransition(scale: Tween<double>(begin: .8, end: 1).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutBack)), child: Column(mainAxisSize: MainAxisSize.min, children: [Container(width: 78, height: 78, decoration: BoxDecoration(borderRadius: BorderRadius.circular(24), gradient: const LinearGradient(colors: [Color(0xffc084fc), Color(0xff4f46e5)]), boxShadow: const [BoxShadow(color: Color(0x553f20bb), blurRadius: 35)]), child: Image.asset('assets/branding/animeku-icon.png', fit: BoxFit.cover, errorBuilder: (_, __, ___) => const Icon(Icons.bolt_rounded, size: 46, color: Colors.white))), const SizedBox(height: 20), const Text('ANIMEKU', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 21, letterSpacing: 5)), const SizedBox(height: 24), const SizedBox(width: 92, child: LinearProgressIndicator(minHeight: 2, color: Color(0xffa78bfa), backgroundColor: Color(0xff22222d)))])))));
}
