import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import '../routes/app_routes.dart';
import '../theme/app_colors.dart';

class MobileLayoutWrapper extends StatelessWidget {
  final Widget child;

  const MobileLayoutWrapper({
    super.key,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppRoutes.router.routerDelegate,
      builder: (context, _) {
        String location =
            AppRoutes.router.routerDelegate.currentConfiguration.uri.path;
        if (location.isEmpty) {
          location = AppRoutes.router.routeInformationProvider.value.uri.path;
        }
        if (location.isEmpty && kIsWeb) {
          location = Uri.base.path;
        }

        final isFullWidth =
            location.startsWith('/root') ||
            location.startsWith('/admin') ||
            location.startsWith('/cashier');

        return LayoutBuilder(
          builder: (context, constraints) {
            final constrainToMobile =
                !isFullWidth && constraints.maxWidth > 480;

            return Container(
              color: constrainToMobile ? AppColors.grey200 : Colors.transparent,
              alignment: Alignment.center,
              child: Container(
                width: constrainToMobile ? 450 : constraints.maxWidth,
                height: double.infinity,
                decoration: constrainToMobile
                    ? BoxDecoration(
                        color: Colors.white,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.08),
                            blurRadius: 20,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      )
                    : null,
                child: child,
              ),
            );
          },
        );
      },
    );
  }
}
