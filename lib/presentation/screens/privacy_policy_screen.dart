import 'package:flutter/material.dart';
import 'package:video_compressor/core/constants/privacy_policy.dart';
import 'package:video_compressor/core/extension/theme_ext.dart';
import 'package:video_compressor/presentation/widgets/app_bar.dart';
import 'package:video_compressor/presentation/widgets/custom_text_wg.dart';

class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const CustomAppBar(title: 'Privacy policy'),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                CustomText(
                  text: PrivacyPolicy.updated,
                  textSize: 13,
                  color: context.softText,
                ),
                const SizedBox(height: 12),
                const CustomText(
                  text: PrivacyPolicy.intro,
                  textSize: 15,
                  lineHeight: 1.5,
                ),
                for (final (title, body) in PrivacyPolicy.sections) ...[
                  const SizedBox(height: 22),
                  Semantics(
                    header: true,
                    child: CustomText(
                      text: title,
                      textSize: 16,
                      shouldBold: true,
                    ),
                  ),
                  const SizedBox(height: 6),
                  CustomText(text: body, textSize: 15, lineHeight: 1.5),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
