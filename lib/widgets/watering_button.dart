import 'package:flutter/material.dart';
import 'package:watering_log/theme/app_theme.dart';

class WateringButton extends StatefulWidget {
  const WateringButton({
    super.key,
    required this.onPressed,
    this.isWatering = false,
  });

  final VoidCallback onPressed;
  final bool isWatering;

  @override
  State<WateringButton> createState() => _WateringButtonState();
}

class _WateringButtonState extends State<WateringButton>
    with TickerProviderStateMixin {
  late final AnimationController _splashController;
  late final AnimationController _checkController;
  late final AnimationController _rippleController;

  late final Animation<double> _splashScale;
  late final Animation<double> _splashOpacity;
  late final Animation<double> _checkAnimation;
  late final Animation<double> _rippleScale;
  late final Animation<double> _rippleOpacity;

  bool _showCheck = false;

  @override
  void initState() {
    super.initState();

    // Splash effect on press
    _splashController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _splashScale = Tween<double>(begin: 0.0, end: 1.5).animate(
      CurvedAnimation(parent: _splashController, curve: Curves.easeOut),
    );
    _splashOpacity = Tween<double>(begin: 0.4, end: 0.0).animate(
      CurvedAnimation(parent: _splashController, curve: Curves.easeOut),
    );

    // Check mark reveal
    _checkController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _checkAnimation = CurvedAnimation(
      parent: _checkController,
      curve: Curves.elasticOut,
    );

    // Ripple ring animation
    _rippleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );
    _rippleScale = Tween<double>(begin: 1.0, end: 1.8).animate(
      CurvedAnimation(parent: _rippleController, curve: Curves.easeOut),
    );
    _rippleOpacity = Tween<double>(begin: 0.5, end: 0.0).animate(
      CurvedAnimation(parent: _rippleController, curve: Curves.easeOut),
    );
  }

  @override
  void didUpdateWidget(covariant WateringButton oldWidget) {
    super.didUpdateWidget(oldWidget);

    // When watering finishes (was watering, now isn't), show the check
    if (oldWidget.isWatering && !widget.isWatering) {
      _splashController.stop();
      setState(() => _showCheck = true);
      _checkController.forward().then((_) {
        Future.delayed(const Duration(milliseconds: 800), () {
          if (mounted) {
            _checkController.reverse();
            setState(() => _showCheck = false);
          }
        });
      });
    }
  }

  @override
  void dispose() {
    _splashController.dispose();
    _checkController.dispose();
    _rippleController.dispose();
    super.dispose();
  }

  void _handleTap() {
    if (widget.isWatering) return;

    _splashController.forward(from: 0);
    _rippleController.forward(from: 0);
    widget.onPressed();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 56,
      height: 56,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Ripple ring
          AnimatedBuilder(
            animation: _rippleController,
            builder: (context, _) {
              if (!_rippleController.isAnimating) {
                return const SizedBox.shrink();
              }
              return Transform.scale(
                scale: _rippleScale.value,
                child: Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: AppTheme.accentTeal
                          .withValues(alpha: _rippleOpacity.value),
                      width: 2,
                    ),
                  ),
                ),
              );
            },
          ),

          // Splash effect
          AnimatedBuilder(
            animation: _splashController,
            builder: (context, _) {
              if (!_splashController.isAnimating) {
                return const SizedBox.shrink();
              }
              return Transform.scale(
                scale: _splashScale.value,
                child: Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppTheme.accentTeal
                        .withValues(alpha: _splashOpacity.value),
                  ),
                ),
              );
            },
          ),

          // Main button
          Material(
            color: Colors.transparent,
            shape: const CircleBorder(),
            child: InkWell(
              onTap: _handleTap,
              customBorder: const CircleBorder(),
              splashColor: Colors.white.withValues(alpha: 0.2),
              child: Ink(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      AppTheme.lightGreen,
                      AppTheme.accentTeal,
                    ],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppTheme.accentTeal.withValues(alpha: 0.35),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: _buildButtonContent(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildButtonContent() {
    if (widget.isWatering) {
      return const Center(
        child: SizedBox(
          width: 24,
          height: 24,
          child: CircularProgressIndicator(
            strokeWidth: 2.5,
            valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
          ),
        ),
      );
    }

    if (_showCheck) {
      return ScaleTransition(
        scale: _checkAnimation,
        child: const Icon(
          Icons.check_rounded,
          color: Colors.white,
          size: 28,
        ),
      );
    }

    return const Center(
      child: Icon(
        Icons.water_drop_rounded,
        color: Colors.white,
        size: 26,
      ),
    );
  }
}
