import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:locate_your_dentist/api/api.dart';
import 'package:locate_your_dentist/common_widgets/common_textstyles.dart';
import 'package:locate_your_dentist/common_widgets/platform_helper.dart';
import 'package:locate_your_dentist/modules/auth/login_screen/service_locations.dart';
import 'package:locate_your_dentist/utills/constants.dart';
import 'package:locate_your_dentist/utills/search_history.dart';
import '../modules/auth/login_screen/login_controller.dart';
import 'color_code.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:shimmer/shimmer.dart';
import 'package:get/get.dart';

// Shared empty-state for lists/pages with nothing to show, used across both
// mobile and web screens so "No data found" always gets a consistent
// icon + message instead of a bare Text widget.
Widget buildEmptyState(
  BuildContext context, {
  String message = "No data found",
  IconData icon = Icons.inbox_outlined,
}) {
  return Center(
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 56, color: AppColors.grey),
          const SizedBox(height: 12),
          Text(
            message,
            textAlign: TextAlign.center,
            style: AppTextStyles.caption(context, color: AppColors.grey),
          ),
        ],
      ),
    ),
  );
}

// Plan models have no free-text "description" field, so both the mobile and
// web plan pages explain what each plan TYPE unlocks via this fixed text,
// keyed by the same planType string already used to pick each plan's list
// ("BasePlan", "AddOnsPlan", "JobPlan", "WebinarPlan", "PostImagePlan").
String planTypeDescription(String planType) {
  switch (planType) {
    case "BasePlan":
      return "Lets the public view your clinic's details like mobile number, photos, Google Map location, and videos.";
    case "AddOnsPlan":
      return "Displays your listing first in search results based on filters.";
    case "JobPlan":
      return "Lets you post jobs for job seekers.";
    case "WebinarPlan":
      return "Displays your webinar details for job seekers.";
    case "PostImagePlan":
      return "Displays your ads and for job seekers and Patients,Dental Communities.";
    default:
      return "";
  }
}

class DoctorCardWidget extends StatelessWidget {
  final dynamic doctor;
  final double size;
  final bool planActive;
  final bool isAdminUser;
  final String addOnsPlanStatus;

  const DoctorCardWidget({
    super.key,
    required this.doctor,
    required this.size,
    required this.planActive,
    required this.isAdminUser,
    required this.addOnsPlanStatus,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(10),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: Colors.grey.withValues(alpha: .12),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          children: [
            /// Top Section
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: doctor.logoImages.isNotEmpty
                      ? Image.network(
                          doctor.logoImages.first,
                          width: size * 0.22,
                          height: size * 0.22,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) {
                            return Container(
                              width: size * 0.22,
                              height: size * 0.22,
                              color: Colors.grey.shade200,
                              child: const Icon(
                                Icons.image,
                                color: Colors.grey,
                                size: 40,
                              ),
                            );
                          },
                        )
                      : Container(
                          width: size * 0.2,
                          height: size * 0.2,
                          color: Colors.grey.shade200,
                          child: const Icon(
                            Icons.person,
                            size: 50,
                            color: Colors.grey,
                          ),
                        ),
                ),

                const SizedBox(width: 12),

                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      /// Doctor Name
                      Text(
                        "Dr. ${doctor.name}",
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),

                      const SizedBox(height: 4),

                      /// Clinic Name
                      Text(
                        doctor.details["name"] ?? "",
                        style: const TextStyle(
                          color: Colors.blue,
                          fontWeight: FontWeight.w600,
                        ),
                      ),

                      const SizedBox(height: 4),

                      /// Address
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          IconButton(
                            icon: Icon(
                              Icons.location_on,
                              color: Colors.red,
                              size: 18,
                            ),
                            onPressed: () {
                              if (doctor.location.toString().isNotEmpty &&
                                  (planActive == true &&
                                          doctor?.details["plan"]?["basePlan"]?["details"]?["location"] ==
                                              true ||
                                      isAdminUser)) {
                                if (PlatformHelper.platform == 'Android' ||
                                    PlatformHelper.platform == 'iOS') {
                                  Get.toNamed(
                                    '/webViewProfilePage',
                                    arguments: {
                                      "url": doctor.location.toString() ?? "",
                                      "clinicName":
                                          doctor.details["name"].toString() ??
                                          "",
                                    },
                                  );
                                }
                              }
                            },
                          ),
                          const SizedBox(width: 1),
                          Expanded(
                            child: Text(
                              "${doctor.address['addressLine1'] ?? ''}, "
                              "${doctor.address['addressLine2'] ?? ''}, "
                              "${doctor.address['area'] ?? ''}, "
                              "${doctor.address['city'] ?? ''}, "
                              "${doctor.address['district'] ?? ''}, ",
                              // "${doctor.address['state'] ?? ''}",
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyles.caption(
                                context,
                                color: AppColors.grey,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 10),

            /// Buttons
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Api.userInfo.write('selectUId', doctor.userId);

                      Get.toNamed('/clinicProfilePage');
                    },
                    icon: const Icon(
                      Icons.person,
                      color: AppColors.primary,
                      size: 20,
                    ),
                    label: const Text(
                      "View Profile",
                      style: TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: AppColors.primary),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                  ),
                ),

                if ((planActive &&
                        doctor.details["plan"]?["basePlan"]?["details"]?["mobileNumber"] ==
                            true) ||
                    isAdminUser) ...[
                  const SizedBox(width: 10),

                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        await launchUrl(
                          Uri.parse("tel:${doctor.mobileNumber}"),
                        );
                      },
                      icon: const Icon(
                        Icons.call,
                        color: Colors.green,
                        size: 20,
                      ),
                      label: const Text(
                        "Call Now",
                        style: TextStyle(
                          color: Colors.green,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Colors.green),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),

            if (addOnsPlanStatus == "true")
              const Padding(
                padding: EdgeInsets.only(top: 10),
                child: Align(
                  alignment: Alignment.centerRight,
                  child: Text(
                    "* Sponsored",
                    style: TextStyle(
                      color: Colors.orange,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class ProfileImageWidget extends StatelessWidget {
  final double size;

  const ProfileImageWidget({super.key, required this.size});

  @override
  Widget build(BuildContext context) {
    final imagePath = Api.userInfo.read('profileImage');
    const defaultImage = 'assets/images/lp3.jpg';

    final radius = size * 0.14;

    if (imagePath == null ||
        imagePath.toString().trim().isEmpty ||
        imagePath.toString().toLowerCase() == "null") {
      return CircleAvatar(
        radius: radius,
        backgroundImage: const AssetImage(defaultImage),
      );
    }
    final fullUrl = "${AppConstants.baseUrl}$imagePath";
    return CircleAvatar(
      radius: radius,
      backgroundColor: Colors.grey.shade200,
      child: ClipOval(
        child: Image.network(
          fullUrl,
          width: radius * 2,
          height: radius * 2,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) {
            return Image.asset(
              defaultImage,
              width: radius * 2,
              height: radius * 2,
              fit: BoxFit.cover,
            );
          },
        ),
      ),
    );
  }
}

void confirmRemoveImage(BuildContext context, int index, VoidCallback onTap) {
  showDialog(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Center(
        child: Text(
          "Remove Image",
          style: AppTextStyles.caption(
            fontWeight: FontWeight.bold,
            context,
            color: AppColors.black,
          ),
        ),
      ),
      content: Text(
        "Are you sure you want to remove?",
        style: AppTextStyles.caption(context, color: AppColors.black),
      ),
      actions: [
        TextButton(
          onPressed: () {
            Navigator.of(ctx).pop();
          },
          child: Text(
            "Cancel",
            style: AppTextStyles.caption(context, color: AppColors.black),
          ),
        ),
        TextButton(
          onPressed: onTap,
          child: Text(
            "Remove",
            style: AppTextStyles.caption(context, color: Colors.red),
          ),
        ),
      ],
    ),
  );
}

class DistanceFilterChips extends StatelessWidget {
  final double selectedKm;
  final ValueChanged<double> onSelect;
  final List<double> options;
  final Color unselectedChipColor;
  final Color unselectedTextColor;

  const DistanceFilterChips({
    super.key,
    required this.selectedKm,
    required this.onSelect,
    this.options = const [5, 10, 15, 20],
    this.unselectedChipColor = const Color(0xFFF8FAFC),
    this.unselectedTextColor = AppColors.black,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: options.map((km) {
        final bool isSelected = selectedKm == km;
        return ChoiceChip(
          label: Text("Around ${km.round()} Km"),
          selected: isSelected,
          selectedColor: AppColors.primary,
          backgroundColor: unselectedChipColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(
              color: isSelected ? AppColors.primary : Colors.grey.shade300,
            ),
          ),
          labelStyle: AppTextStyles.caption(
            context,
            color: isSelected ? AppColors.white : unselectedTextColor,
            fontWeight: FontWeight.w600,
          ),
          onSelected: (_) => onSelect(isSelected ? 0 : km),
        );
      }).toList(),
    );
  }
}

class CommonSearchTextField extends StatelessWidget {
  final TextEditingController controller;
  final String hintText;
  final Function(String)? onSubmitted;
  final bool isDense;
  final EdgeInsetsGeometry? contentPadding;
  final Color? borderColor;
  final TextStyle? hintStyle;

  const CommonSearchTextField({
    super.key,
    required this.controller,
    required this.hintText,
    this.onSubmitted,
    this.isDense = true,
    this.contentPadding,
    this.borderColor,
    this.hintStyle,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      decoration: InputDecoration(
        hintText: hintText,
        hintStyle:
            hintStyle ??
            const TextStyle(
              color: AppColors.black,
              fontWeight: FontWeight.bold,
            ),
        // Outer border
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: borderColor ?? AppColors.grey),
        ),

        // Border when focused
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: borderColor ?? AppColors.primary),
        ),
        isDense: isDense,
        contentPadding:
            contentPadding ?? const EdgeInsets.symmetric(vertical: 8),
      ),
      style: AppTextStyles.caption(
        context,
        color: AppColors.black,
        fontWeight: FontWeight.normal,
      ),
      cursorColor: AppColors.primary,
      onSubmitted: onSubmitted,
    );
  }
}

class SearchHistoryChips extends StatelessWidget {
  final List<SearchHistoryEntry> history;
  final ValueChanged<SearchHistoryEntry> onSelect;
  final ValueChanged<SearchHistoryEntry>? onRemove;
  final Color chipColor;
  final Color textColor;
  final Color iconColor;

  const SearchHistoryChips({
    super.key,
    required this.history,
    required this.onSelect,
    this.onRemove,
    this.chipColor = const Color(0xFFF8FAFC),
    this.textColor = AppColors.black,
    this.iconColor = AppColors.grey,
  });

  @override
  Widget build(BuildContext context) {
    if (history.isEmpty) return const SizedBox.shrink();
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: history.map((entry) {
        return InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => onSelect(entry),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(
              color: chipColor,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.grey.shade300),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.history, size: 14, color: iconColor),
                const SizedBox(width: 6),
                Text(
                  entry.label,
                  style: AppTextStyles.caption(context, color: textColor),
                ),
                if (onRemove != null) ...[
                  const SizedBox(width: 6),
                  InkWell(
                    onTap: () => onRemove!(entry),
                    child: Icon(Icons.close, size: 14, color: iconColor),
                  ),
                ],
              ],
            ),
          ),
        );
      }).toList(),
    );
  }
}

String timeAgo(DateTime date) {
  final Duration diff = DateTime.now().difference(date);

  if (diff.inSeconds < 60) {
    return "just now";
  } else if (diff.inMinutes < 60) {
    return "${diff.inMinutes} minutes ago";
  } else if (diff.inHours < 24) {
    return "${diff.inHours} hours ago";
  } else if (diff.inDays < 7) {
    return "${diff.inDays} days ago";
  } else if (diff.inDays < 30) {
    return "${(diff.inDays / 7).floor()} weeks ago";
  } else if (diff.inDays < 365) {
    return "${(diff.inDays / 30).floor()} months ago";
  } else {
    return "${(diff.inDays / 365).floor()} years ago";
  }
}

class CommonListTile extends StatelessWidget {
  final String title;
  final VoidCallback? onTap;
  const CommonListTile({super.key, required this.title, required this.onTap});

  @override
  Widget build(BuildContext context) {
    double s = MediaQuery.of(context).size.width;
    return GestureDetector(
      onTap: onTap,
      child: ListTile(
        title: Text(
          title,
          style: AppTextStyles.subtitle(context, color: AppColors.black),
        ),
        trailing: IconButton(
          onPressed: onTap,
          icon: Icon(
            Icons.arrow_forward_ios,
            color: AppColors.black,
            size: s * 0.04,
          ),
        ),
      ),
    );
  }
}

Widget buildActiveFilters(bool isMobile, dynamic context) {
  final loginController = Get.put(LoginController());
  bool hasFilters =
      loginController.selectedDistance != null ||
      loginController.selectedState != null ||
      loginController.selectedDistrict != null ||
      loginController.selectedTaluka != null ||
      loginController.selectedJobType != null ||
      loginController.selectedSalary != null ||
      loginController.filterUserType != null ||
      loginController.selectedCategories.isNotEmpty;
  if (!hasFilters) return const SizedBox.shrink();
  return Padding(
    padding: const EdgeInsets.only(bottom: 20),
    child: Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        if (loginController.filterUserType != null)
          InputChip(
            label: Text(
              loginController.filterUserType!,
              style: AppTextStyles.caption(context),
            ),
            onDeleted: () {
              loginController.filterUserType = null;
              loginController.filterSelectedDegree = null;
              loginController.filterSelectedAvailableLocations = [];
              loginController.filterSelectedTimingSlots = [];
              loginController.update();
            },
          ),
        if (loginController.selectedState != null)
          InputChip(
            label: Text(
              loginController.selectedState!,
              style: AppTextStyles.caption(context),
            ),
            onDeleted: () {
              loginController.selectedState = null;
              loginController.update();
            },
          ),
        ...loginController.selectedDistricts.map(
          (district) => InputChip(
            label: Text(district, style: AppTextStyles.caption(context)),
            onDeleted: () {
              loginController.selectedDistricts.remove(district);
              loginController.update();
            },
          ),
        ),
        ...loginController.selectedTalukas.map(
          (taluka) => InputChip(
            label: Text(taluka, style: AppTextStyles.caption(context)),
            onDeleted: () {
              loginController.selectedTalukas.remove(taluka);
              loginController.update();
            },
          ),
        ),
        ...loginController.selectedVillages.map(
          (village) => InputChip(
            label: Text(village, style: AppTextStyles.caption(context)),
            onDeleted: () {
              loginController.selectedVillages.remove(village);
              loginController.update();
            },
          ),
        ),
        TextButton(
          onPressed: () => _clearAllFilters(context),
          child: const Text(
            "Clear All",
            style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
          ),
        ),
      ],
    ),
  );
}

void _clearAllFilters(dynamic context) async {
  final loginController = Get.put(LoginController());
  loginController.selectedCategories.clear();
  loginController.selectedState = loginController.selectedDistrict =
      loginController.selectedTaluka = loginController.selectedVillage =
          loginController.selectedUserType = loginController.selectedDistance =
              loginController.selectedJobType = loginController.selectedSalary =
                  null;
  loginController.selectedVillages.clear();
  loginController.selectedDistricts.clear();
  loginController.selectedTalukas.clear();
  loginController.update();
  await loginController.getProfileDetails(
    "",
    "",
    [],
    [],
    [],
    "",
    "",
    "",
    "",
    "",
    context,
  );
}

Future<void> sendEmail(String email) async {
  final Uri emailUri = Uri(scheme: 'mailto', path: email);

  if (await canLaunchUrl(emailUri)) {
    await launchUrl(emailUri);
  } else {
    print('Could not launch $emailUri');
  }
}

String pageUserType(String userType) {
  String page;
  switch (userType) {
    case "Dental Clinic":
      page = "dentalClinicDashboard";
      break;
    case "Dental Shop":
      page = "mechanicDashboard";
      break;
    case "Dental Mechanic":
      page = "mechanicDashboard";
      break;
    case "Dental Lab":
      page = "mechanicDashboard";
      break;
    case "Dental Consultant":
      page = "mechanicDashboard";
      break;
    case "Job Seekers":
      page = "jobSeekerDashboard";
      break;
    case "admin":
      page = "superAdminDashboardMobile";
      break;
    case "superAdmin":
      page = "superAdminDashboardMobile";
      break;
    default:
      page = "patientDashboard";
  }
  return page;
}

String pageUserTypeWeb(String userType) {
  String page;
  switch (userType) {
    case "Dental Clinic":
      page = "dentalClinicDashboardWeb";
      break;
    case "Dental Shop":
      page = "dentalMechanicDashboardWebPage";
      break;
    case "Dental Mechanic":
      page = "dentalMechanicDashboardWebPage";
      break;
    case "Dental Lab":
      page = "dentalMechanicDashboardWebPage";
      break;
    case "Dental Consultant":
      page = "dentalClinicDashboardWeb";
      break;
    case "Job Seekers":
      page = "jobSeekerDashboardWeb";
      break;
    case "admin":
      page = "superAdminWebDashboard";
      break;
    case "superAdmin":
      page = "superAdminWebDashboard";
      break;
    default:
      page = "";
  }
  return page;
}

Color getStatusColor(String status) {
  switch (status.toLowerCase()) {
    case "shortlisted":
      return Colors.green;
    case "rejected":
      return Colors.red;
    case "viewed":
      return Colors.orange;
    case "applied":
      return Colors.blue;
    default:
      return Colors.grey;
  }
}

Color getRandomColor(String seed) {
  final colors = [
    Colors.red,
    Colors.blue,
    Colors.green,
    Colors.orange,
    Colors.purple,
    Colors.teal,
    Colors.indigo,
    Colors.brown,
  ];

  final hash = seed.hashCode;
  return colors[hash % colors.length];
}

String profilePage(String userType) {
  String page;
  switch (userType) {
    case "Dental Clinic":
      page = "clinicProfilePage";
      break;
    case "Dental Shop":
      page = "labProfilePage";
      break;
    case "Dental Mechanic":
      page = "labProfilePage";
      break;
    case "Dental Lab":
      page = "labProfilePage";
      break;
    case "Job Seekers":
      page = "jobSeekerViewProfilePage";
      break;
    case "Dental Consultant":
      page = "clinicProfilePage";
      break;
    case "admin":
      page = "patientDashboard";
      break;
    case "superAdmin":
      page = "superAdminDashboard";
      break;
    default:
      page = "patientDashboard";
  }
  return page;
}

String profilePageWeb(String userType) {
  String page;
  switch (userType) {
    case "Dental Clinic":
      page = "clinicProfileWebPage";
      break;
    case "Dental Shop":
      page = "clinicProfileWebPage";
      break;
    case "Dental Mechanic":
      page = "clinicProfileWebPage";
      break;
    case "Dental Lab":
      page = "clinicProfileWebPage";
      break;
    case "Job Seekers":
      page = "jobSeekerViewProfilePage";
      break;
    case "Dental Consultant":
      page = "clinicProfileWebPage";
      break;
    case "admin":
      page = "clinicProfileWebPage";
      break;
    case "superAdmin":
      page = "clinicProfileWebPage";
      break;
    default:
      page = "patientDashboard";
  }
  return page;
}

String imgUserType(String userType) {
  String page;
  switch (userType) {
    case "Dental Clinic":
      page = "assets/images/Dental_clinic.jpg";
      break;
    case "Dental Shop":
      page = "assets/images/dental_shop.jpg";
      break;
    case "Dental Mechanic":
      page = "assets/images/lp3.jpg";
      break;
    case "Dental Lab":
      page = "assets/images/Dental_Lab02.jpg";
      break;
    case "Dental Consultant":
      page = "assets/images/doctor1.jpg";
      break;
    case "Dental Consultant":
      page = "assets/images/hospital2.png";
      break;
    case "Dental Consultant":
      page = "assets/images/hospital2.png";
      break;
    default:
      page = "assets/images/hospital2.png";
  }
  return page;
}

String imgUserTypeNew(String userType) {
  String page;
  switch (userType) {
    case "Admin":
      page = "assets/images/dental_clinic1.png";
      break;
    case "Super Admin":
      page = "assets/images/dental_clinic1.png";
      break;
    case "Dental Clinic":
      page = "assets/images/dental_clinic1.png";
      break;
    case "Dental Shop":
      page = "assets/images/dental_shop1.png";
      break;
    case "Dental Mechanic":
      page = "assets/images/dental_mechanic1.png";
      break;
    case "Dental Lab":
      page = "assets/images/dental_lab1.png";
      break;
    case "Dental Consultant":
      page = "assets/images/dental_Prof1.png";
      break;
    // case "Dental Consultant":
    //   page = "assets/images/dental_prof1.png";
    //   break;
    // case "Dental Consultant":
    //   page = "assets/images/dental_prof1.png";
    //   break;
    default:
      page = "assets/images/job_seeker1.png";
  }
  return page;
}

Future<void> launchCallWeb(String phone) async {
  final Uri uri = Uri.parse('tel:$phone');

  await launchUrl(uri, mode: LaunchMode.externalApplication);
}

Future<void> getLocation() async {
  final position = await LocationService.getCurrentLocation();
  final loginController = Get.put(LoginController());

  if (position != null) {
    loginController.latitude = position.latitude;
    loginController.longitude = position.longitude;
    print('latitude ${loginController.latitude}');
    print('longitude ${loginController.longitude}');
  } else {
    Get.snackbar('Location', 'Unable to get location');
  }
}

Future<void> launchCall(String input) async {
  Uri uri;
  if (RegExp(r'^\+?\d+$').hasMatch(input)) {
    final phone = input.startsWith('+') ? input : '+$input';
    uri = Uri(scheme: 'tel', path: phone);
  } else if (!input.startsWith('http')) {
    uri = Uri.parse('https://$input');
  } else {
    uri = Uri.parse(input);
  }
  try {
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      debugPrint('Cannot launch $uri');
    }
  } catch (e) {
    debugPrint('Launch error: $e');
  }
}

class CommonSettingContainer extends StatefulWidget {
  final String images;
  final String? url;
  const CommonSettingContainer({super.key, required this.images, this.url});
  @override
  State<CommonSettingContainer> createState() => _CommonSettingContainerState();
}

class _CommonSettingContainerState extends State<CommonSettingContainer> {
  @override
  Widget build(BuildContext context) {
    double s = MediaQuery.of(context).size.width;
    return GestureDetector(
      onTap: widget.url == null ? null : () => launchCall(widget.url!),
      child: Container(
        height: s * 0.13,
        width: s * 0.12,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.grey, width: 0.3),
          color: AppColors.white,
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: Padding(
            padding: const EdgeInsets.all(8.0),
            child: Image.asset(
              widget.images,
              color: AppColors.black,
              fit: BoxFit.cover,
              //height: s * 1,width: s*0.0006,
            ),
          ),
        ),
      ),
    );
  }
}

class CommonContactContainer extends StatefulWidget {
  final IconData icons;
  final VoidCallback? onTap;
  final String? title;
  const CommonContactContainer({
    super.key,
    required this.icons,
    this.onTap,
    this.title,
  });
  @override
  State<CommonContactContainer> createState() => _CommonContactContainerState();
}

class _CommonContactContainerState extends State<CommonContactContainer> {
  @override
  Widget build(BuildContext context) {
    double s = MediaQuery.of(context).size.width;
    bool isWeb = PlatformHelper.platform == "Web";

    return Container(
      height: !isWeb ? s * 0.25 : (s * 0.08).clamp(60.0, 100.0),
      width: !isWeb ? s * 0.26 : (s * 0.1).clamp(80.0, 150.0),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.grey, width: 0.3),
        color: AppColors.white,
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: ShaderMask(
              shaderCallback: (Rect bounds) {
                return const LinearGradient(
                  colors: [AppColors.primary, AppColors.secondary],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ).createShader(bounds);
              },
              child: IconButton(
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                onPressed: widget.onTap,
                icon: Icon(
                  widget.icons,
                  color: AppColors.white,
                  size: !isWeb ? s * 0.08 : 24.0,
                ),
              ),
            ),
          ),
          SizedBox(height: !isWeb ? s * 0.02 : 4.0),
          Flexible(
            child: Text(
              widget.title.toString(),
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: AppTextStyles.caption(context, color: AppColors.grey),
            ),
          ),
        ],
      ),
    );
  }
}

class AnimatedIconButton extends StatefulWidget {
  final String iconPath;
  final VoidCallback onTap;
  final double size;
  final String text;
  const AnimatedIconButton({
    super.key,
    required this.iconPath,
    required this.onTap,
    required this.text,
    this.size = 60,
  });

  @override
  State<AnimatedIconButton> createState() => _AnimatedIconButtonState();
}

class _AnimatedIconButtonState extends State<AnimatedIconButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnim;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 150),
      lowerBound: 0.0,
      upperBound: 0.1,
    );
    _scaleAnim = Tween<double>(begin: 1.0, end: 1.2).animate(_controller);
  }

  void _onTapDown(TapDownDetails details) => _controller.forward();
  void _onTapUp(TapUpDetails details) {
    _controller.reverse();
    widget.onTap();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: _onTapDown,
      onTapUp: _onTapUp,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (_, child) =>
            Transform.scale(scale: _scaleAnim.value, child: child),
        child: Column(
          children: [
            Container(
              width: widget.size,
              height: widget.size,
              decoration: BoxDecoration(
                //shape: BoxShape.circle,
                borderRadius: BorderRadius.circular(15),
                color: Colors.white,
                border: Border.all(
                  //color: getRandomColor(Jobs.orgName.toString()),
                  color: Colors.grey.shade300,
                  width: 1,
                ),
              ),
              // boxShadow: [
              //   BoxShadow(
              //     color: Colors.black26,
              //     blurRadius: 8,
              //     offset: Offset(0, 1),
              //   ),
              // ],
              child: Center(
                child: Image.asset(
                  widget.iconPath,
                  width: widget.size * 0.6,
                  height: widget.size * 0.6,
                ),
              ),
            ),
            SizedBox(height: widget.size * 0.04),
            Text(
              widget.text,
              style: AppTextStyles.caption(
                context,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Widget shimmerBox({
  double height = 100,
  double width = double.infinity,
  double radius = 10,
}) {
  return Shimmer.fromColors(
    baseColor: Colors.grey.shade300,
    highlightColor: Colors.grey.shade100,
    child: Container(
      height: height,
      width: width,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(radius),
      ),
    ),
  );
}

Widget buildShimmerEmptyWidget(double size) {
  return ListView.builder(
    itemCount: 3,
    shrinkWrap: true,
    scrollDirection: Axis.vertical,
    physics: const NeverScrollableScrollPhysics(),
    itemBuilder: (_, __) => Padding(
      padding: const EdgeInsets.all(10.0),
      child: Shimmer.fromColors(
        baseColor: Colors.grey[300]!,
        highlightColor: Colors.grey[100]!,
        child: Container(
          height: size < 600 ? size * 0.3 : size * 0.13,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            color: Colors.white,
          ),
        ),
      ),
    ),
  );
}

Widget buildActionButton({
  required IconData icon,
  required String label,
  required VoidCallback onTap,
  dynamic context,
}) {
  return InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(18),
    child: Container(
      width: 90,
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
      decoration: BoxDecoration(
        color: AppColors.transparent,
        //color: AppColors.primary.withOpacity(0.08),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: AppColors.transparent,
          // color: AppColors.primary.withOpacity(0.15),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.grey.shade200,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: AppColors.primary, size: 25),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            textAlign: TextAlign.center,
            style: AppTextStyles.caption(
              context,
              color: AppColors.black,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    ),
  );
}

Widget postAdsBannerMobile(BuildContext context) {
  final double size = MediaQuery.of(context).size.width;
  return InkWell(
    onTap: () => Get.toNamed('/salePostPage'),
    borderRadius: BorderRadius.circular(18),
    child: Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primary, AppColors.secondary],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 12,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              Icons.campaign_outlined,
              color: Colors.white,
              size: size * 0.06,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Post your Ads",
                  style: AppTextStyles.body(
                    context,
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  "List items for sale and reach clinics, shops & labs.",
                  style: AppTextStyles.caption(
                    context,
                    color: Colors.white.withValues(alpha: 0.9),
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(30),
            ),
            child: const Icon(
              Icons.arrow_forward,
              size: 16,
              color: AppColors.primary,
            ),
          ),
        ],
      ),
    ),
  );
}

Widget scrollingAdsBannerMobile(BuildContext context) {
  final double size = MediaQuery.of(context).size.width;
  return InkWell(
    onTap: () => Get.toNamed('/createPostImages'),
    borderRadius: BorderRadius.circular(18),
    child: Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFF59E0B), Color(0xFFFFC15E)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 12,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              Icons.view_carousel_outlined,
              color: Colors.white,
              size: size * 0.06,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Scrolling Ads",
                  style: AppTextStyles.body(
                    context,
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  "Create a scrolling ads post for the homepage.",
                  style: AppTextStyles.caption(
                    context,
                    color: Colors.white.withValues(alpha: 0.9),
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(30),
            ),
            child: const Icon(
              Icons.arrow_forward,
              size: 16,
              color: Color(0xFFF59E0B),
            ),
          ),
        ],
      ),
    ),
  );
}

// Shows Available Timing / Available Location / Degree for profile view
// screens. Returns an empty widget when none of those are set.
Widget buildProfessionalDetailsCard(BuildContext context, dynamic user) {
  if (user == null) return const SizedBox.shrink();
  if (user.userType != 'Dental Consultant' &&
      user.userType != 'Dental Lab' &&
      user.userType != 'Dental Clinic') {
    return const SizedBox.shrink();
  }

  final Map details = user.details ?? {};
  final String degree = (details["degreeName"] ?? "").toString();
  final String otherDegree = (details["otherDegree"] ?? "").toString();
  final String gender = (details["gender"] ?? "").toString();
  final String course = (details["course"] ?? "").toString();
  final String otherCourse = (details["otherCourse"] ?? "").toString();
  final String registrationNumber = (details["registrationNumber"] ?? "")
      .toString();
  final List locations = details["availableLocations"] is List
      ? details["availableLocations"] as List
      : [];
  final List timings = details["availableTiming"] is List
      ? details["availableTiming"] as List
      : [];

  if (degree.isEmpty &&
      gender.isEmpty &&
      course.isEmpty &&
      registrationNumber.isEmpty &&
      locations.isEmpty &&
      timings.isEmpty) {
    return const SizedBox.shrink();
  }

  return Container(
    width: double.infinity,
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: Colors.grey.shade50,
      borderRadius: BorderRadius.circular(16),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "Professional Details",
          style: AppTextStyles.caption(
            context,
            color: AppColors.black,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 10),
        if (degree.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Text(
              degree == 'Other Specialities' && otherDegree.isNotEmpty
                  ? "Degree: $degree ($otherDegree)"
                  : "Degree: $degree",
              style: AppTextStyles.caption(context, color: AppColors.black),
            ),
          ),
        if (gender.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Text(
              "Gender: $gender",
              style: AppTextStyles.caption(context, color: AppColors.black),
            ),
          ),
        if (course.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Text(
              course == 'Others' && otherCourse.isNotEmpty
                  ? "Course: $course ($otherCourse)"
                  : "Course: $course",
              style: AppTextStyles.caption(context, color: AppColors.black),
            ),
          ),
        if (registrationNumber.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Text(
              "Registration No: $registrationNumber",
              style: AppTextStyles.caption(context, color: AppColors.black),
            ),
          ),
        if (locations.isNotEmpty) ...[
          Text(
            "Available Locations",
            style: AppTextStyles.caption(
              context,
              color: AppColors.black,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: locations
                .map((loc) => Chip(label: Text(loc.toString())))
                .toList(),
          ),
          const SizedBox(height: 10),
        ],
        if (timings.isNotEmpty) ...[
          Text(
            "Available Timing",
            style: AppTextStyles.caption(
              context,
              color: AppColors.black,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          ...timings.map((slot) {
            final Map slotMap = slot is Map ? slot : {};
            return Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(
                "${slotMap["slot"] ?? ""}: ${slotMap["from"] ?? ""} - ${slotMap["to"] ?? ""}",
                style: AppTextStyles.caption(context, color: AppColors.black),
              ),
            );
          }),
        ],
      ],
    ),
  );
}
