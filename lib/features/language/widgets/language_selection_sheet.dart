import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:ppdelistore/features/language/controllers/language_controller.dart';
import 'package:ppdelistore/features/language/domain/models/language_model.dart';
import 'package:ppdelistore/util/dimensions.dart';
import 'package:ppdelistore/util/styles.dart';

/// Bottom sheet that lets the user switch between the supported languages
/// (English / LTR and Arabic / RTL).
class LanguageSelectionSheet extends StatelessWidget {
  const LanguageSelectionSheet({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(Dimensions.radiusExtraLarge),
          topRight: Radius.circular(Dimensions.radiusExtraLarge),
        ),
      ),
      padding: const EdgeInsets.all(Dimensions.paddingSizeDefault),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'language'.tr,
              style: robotoMedium.copyWith(
                fontSize: Dimensions.fontSizeLarge,
              ),
            ),
            const SizedBox(height: Dimensions.paddingSizeDefault),
            GetBuilder<LocalizationController>(
              builder: (LocalizationController controller) {
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final LanguageModel language in controller.languages)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: language.imageUrl != null
                            ? Image.asset(
                                language.imageUrl!,
                                width: 30,
                                height: 30,
                              )
                            : const SizedBox(),
                        title: Text(
                          language.languageName ?? '',
                          style: robotoRegular,
                        ),
                        onTap: () {
                          Get.back();
                          controller.setLanguage(
                            Locale(
                              language.languageCode ?? 'en',
                              language.countryCode ?? 'US',
                            ),
                          );
                        },
                      ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
