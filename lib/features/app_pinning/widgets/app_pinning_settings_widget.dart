import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:ppdelistore/common/widgets/confirmation_dialog_widget.dart';
import 'package:ppdelistore/common/widgets/custom_button_widget.dart';
import 'package:ppdelistore/common/widgets/switch_button_widget.dart';
import 'package:ppdelistore/features/app_pinning/controllers/app_pinning_controller.dart';
import 'package:ppdelistore/util/dimensions.dart';
import 'package:ppdelistore/util/images.dart';
import 'package:ppdelistore/util/styles.dart';

/// Manager only section inside the existing Settings screen.
class AppPinningSettingsWidget extends StatelessWidget {
  const AppPinningSettingsWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return GetBuilder<AppPinningController>(
      builder: (AppPinningController controller) {
        if (!controller.isManager) {
          return const SizedBox.shrink();
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('app_pinning_section'.tr, style: robotoBold),
            const SizedBox(height: Dimensions.paddingSizeSmall),
            SwitchButtonWidget(
              icon: Icons.lock,
              title: 'app_pinning_title'.tr,
              description: 'app_pinning_description'.tr,
              isButtonActive: controller.enabled,
              onTap: () => controller.toggle(),
            ),
            const SizedBox(height: Dimensions.paddingSizeSmall),
            _StatusLine(controller: controller),
            if (controller.status.isActive) ...[
              const SizedBox(height: Dimensions.paddingSizeSmall),
              CustomButtonWidget(
                buttonText: 'app_pinning_stop_action'.tr,
                icon: Icons.lock_open,
                isBorder: true,
                color: Theme.of(context).primaryColor,
                textColor: Theme.of(context).primaryColor,
                borderColor: Theme.of(context).primaryColor,
                onPressed: () => _confirmDisable(context, controller),
              ),
              const SizedBox(height: Dimensions.paddingSizeExtraSmall),
              Text(
                'app_pinning_stop_manual_required'.tr,
                style: robotoRegular.copyWith(
                  fontSize: Dimensions.fontSizeSmall,
                  color: Theme.of(context).hintColor,
                ),
              ),
            ],
          ],
        );
      },
    );
  }

  void _confirmDisable(
    BuildContext context,
    AppPinningController controller,
  ) {
    Get.dialog(
      ConfirmationDialogWidget(
        icon: Images.warning,
        title: 'app_pinning_stop_action'.tr,
        description: 'app_pinning_disable_confirm'.tr,
        onYesPressed: () {
          Get.back();
          controller.disable();
        },
      ),
    );
  }
}

class _StatusLine extends StatelessWidget {
  final AppPinningController controller;
  const _StatusLine({required this.controller});

  @override
  Widget build(BuildContext context) {
    final bool isPinned = controller.status.isActive;
    final bool isError =
        !controller.status.supported || controller.status.error != null;
    final Color color = isPinned
        ? Colors.green
        : isError
        ? Theme.of(context).colorScheme.error
        : Theme.of(context).hintColor;

    return Row(
      children: [
        Icon(
          isPinned
              ? Icons.check_circle
              : isError
              ? Icons.error_outline
              : Icons.info_outline,
          size: 18,
          color: color,
        ),
        const SizedBox(width: Dimensions.paddingSizeExtraSmall),
        Expanded(
          child: Text(
            controller.statusMessageKey.tr,
            style: robotoMedium.copyWith(
              fontSize: Dimensions.fontSizeSmall,
              color: color,
            ),
          ),
        ),
      ],
    );
  }
}
