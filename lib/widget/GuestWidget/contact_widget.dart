import 'package:appuniparthenope/app_localizations.dart';
import 'package:appuniparthenope/main.dart';
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

class ContactSection extends StatelessWidget {
  const ContactSection({super.key});

  Future<void> _launchURL(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      throw 'Could not launch $url';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8.0),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              AppLocalizations.of(context).translate('contact_section_title'),
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: AppColors.primaryColor,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _buildContactCard(
                  'assets/icon/contact/fb.png',
                  'https://www.facebook.com/Parthenope/?locale=it_IT',
                ),
                const SizedBox(width: 10),
                _buildContactCard(
                  'assets/icon/contact/ig.png',
                  'https://www.instagram.com/uniparthenope/',
                ),
                const SizedBox(width: 10),
                _buildContactCard(
                  'assets/icon/contact/linkedin.png',
                  "https://www.linkedin.com/school/universit%C3%A0-degli-studi-di-napoli-'parthenope'/",
                ),
                const SizedBox(width: 10),
                _buildContactCard(
                  'assets/icon/contact/uniparthenope.png',
                  'https://www.uniparthenope.it/',
                ),
                const SizedBox(width: 10),
                _buildContactCard(
                  'assets/icon/contact/youtube.png',
                  'https://www.youtube.com/channel/UCNBZALzU97MuIKSMS_gnO6A',
                ),
              ],
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Icon(
                  Icons.phone_outlined,
                  color: AppColors.primaryColor,
                  size: 20,
                ),
                SizedBox(width: 4),
                Text(
                  AppLocalizations.of(context).translate('contact_phone_number'),
                  style: TextStyle(fontSize: 12, color: AppColors.primaryColor),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(
                  Icons.place,
                  color: AppColors.primaryColor,
                  size: 20,
                ),
                SizedBox(width: 4),
                Text(
                  AppLocalizations.of(context).translate('contact_address_line'),
                  style: TextStyle(fontSize: 12, color: AppColors.primaryColor),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(
                  Icons.maps_home_work_outlined,
                  color: AppColors.primaryColor,
                  size: 20,
                ),
                SizedBox(width: 4),
                Text(
                  AppLocalizations.of(context).translate('contact_headquarters_line'),
                  style: TextStyle(fontSize: 12, color: AppColors.primaryColor),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                FaIcon(
                  FontAwesomeIcons.fileInvoice,
                  color: AppColors.primaryColor,
                  size: 20,
                ),
                SizedBox(width: 4),
                Text(
                  AppLocalizations.of(context).translate('contact_vat_line'),
                  style: TextStyle(fontSize: 12, color: AppColors.primaryColor),
                ),
              ],
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildContactCard(String assetPath, String url) {
    return GestureDetector(
      onTap: () => _launchURL(url),
      child: Container(
        width: 60,
        height: 60,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8.0),
          boxShadow: const [
            BoxShadow(
              color: Colors.black26,
              blurRadius: 4.0,
              offset: Offset(2, 2),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(8.0),
          child: Image.asset(
            assetPath,
            fit: BoxFit.cover,
          ),
        ),
      ),
    );
  }
}
