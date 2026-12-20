import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:video_compressor/core/constants/app_constants.dart';
import 'package:video_compressor/core/extension/theme_ext.dart';
import 'package:video_compressor/core/extension/toast_ext.dart';
import 'package:video_compressor/presentation/screens/privacy_policy_screen.dart';
import 'package:video_compressor/presentation/widgets/app_bar.dart';
import 'package:video_compressor/presentation/widgets/app_logo.dart';
import 'package:video_compressor/presentation/widgets/custom_text_wg.dart';

class AboutScreen extends StatefulWidget {
  const AboutScreen({super.key});

  @override
  State<AboutScreen> createState() => _AboutScreenState();
}

class _AboutScreenState extends State<AboutScreen> {
  String _version = '';

  @override
  void initState() {
    super.initState();
    PackageInfo.fromPlatform().then((info) {
      if (mounted) setState(() => _version = info.version);
    });
  }

  Future<void> _copyEmail() async {
    await Clipboard.setData(
      const ClipboardData(text: AppConstants.supportEmail),
    );
    if (mounted) context.toastSuccess('Email address copied');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const CustomAppBar(title: 'About'),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: 28),
              children: [
                const Center(child: AppLogo(size: 84)),
                const SizedBox(height: 14),
                const CustomText(
                  text: AppConstants.appName,
                  textSize: 20,
                  shouldBold: true,
                  shouldCentre: true,
                ),
                const SizedBox(height: 4),
                CustomText(
                  text: _version.isEmpty ? '' : 'Version $_version · by Penpus',
                  textSize: 13,
                  color: context.softText,
                  shouldCentre: true,
                ),
                const SizedBox(height: 24),
                ListTile(
                  leading: const Icon(Icons.privacy_tip_outlined),
                  title: const CustomText(text: 'Privacy policy', textSize: 15),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => const PrivacyPolicyScreen(),
                    ),
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.mail_outline),
                  title: const CustomText(text: 'Contact us', textSize: 15),
                  subtitle: CustomText(
                    text: AppConstants.supportEmail,
                    textSize: 13,
                    color: context.softText,
                  ),
                  trailing: const Icon(Icons.copy, size: 20),
                  onTap: _copyEmail,
                ),
                ListTile(
                  leading: const Icon(Icons.description_outlined),
                  title: const CustomText(
                    text: 'Open-source licences',
                    textSize: 15,
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => showLicensePage(
                    context: context,
                    applicationName: AppConstants.appName,
                    applicationVersion: _version,
                    applicationIcon: const Padding(
                      padding: EdgeInsets.all(12),
                      child: AppLogo(size: 64),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
