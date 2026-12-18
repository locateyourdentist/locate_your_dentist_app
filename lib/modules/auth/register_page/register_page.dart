import 'dart:io' show File, Platform;
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:locate_your_dentist/api/api.dart';
import 'package:locate_your_dentist/common_widgets/custom_toast.dart';
import 'package:locate_your_dentist/common_widgets/common-alertdialog.dart';
import 'package:locate_your_dentist/modules/auth/login_screen/login_controller.dart';
import 'package:locate_your_dentist/modules/auth/login_screen/service_locations.dart';
import 'package:locate_your_dentist/modules/dashboard/jobController.dart';
import 'package:locate_your_dentist/modules/profiles/pdf_path_view_page.dart';
import '../../../common_widgets/color_code.dart';
import '../../../common_widgets/common_textfield.dart';
import '../../../common_widgets/common_textstyles.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:animated_custom_dropdown/custom_dropdown.dart';
import 'package:multi_select_flutter/multi_select_flutter.dart';
import 'package:video_compress/video_compress.dart';
import 'package:geocoding/geocoding.dart';
import 'package:shared_preferences/shared_preferences.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});
  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _formKeyRegister = GlobalKey<FormState>();
  final loginController = Get.put(LoginController());
  final ImagePicker _picker = ImagePicker();
  static const String professionalKeyStorage = 'professional_key';
  static const String professionalTypeStorage = 'professional_type';
  int? selectedStateId;
  String? selectedStateCode;
  String? _selectedUserTypeKey;
  Map<String, dynamic> data = {};
  final jobController = Get.put(JobController());
  final List<Map<String, String>> allItems = [
    {"key": "admin", "value": "Admin"},
    {"key": "superAdmin", "value": "Super Admin"},
    {"key": "dentist", "value": "Dental Clinic"},
    {"key": "dentalLab", "value": "Dental Lab"},
    {"key": "dentalShop", "value": "Dental Shop"},
    {"key": "dentalMechanic", "value": "Dental Mechanic"},
    {"key": "Dental jobSeekers", "value": "Job Seekers"},
    {"key": "Dental Professionals", "value": "Dental Consultant"},
  ];
  String uploadImages(String userType) {
    String imageText;
    switch (userType) {
      case "Dental Clinic":
        imageText = "Upload Clinic Images";
        break;
      case "Dental Shop":
        imageText = "Upload Shop Images";
        break;
      case "Dental Mechanic":
        imageText = "Upload Mechanic Shop Images";
        break;
      case "Dental Lab":
        imageText = "Upload Lab Images";
        break;
      default:
        imageText = "";
    }
    return imageText;
  }

  List<Map<String, String>> get filteredItems {
    final String? userType = Api.userInfo.read('userType');

    if (userType == null) {
      return [];
    }

    switch (userType) {
      case "superAdmin":
        return allItems;

      case "admin":
        return allItems.where((e) => e["key"] != "superAdmin").toList();

      default:
        return allItems
            .where((e) => e["key"] != "admin" && e["key"] != "superAdmin")
            .toList();
    }
  }

  String userTypes(String userType) {
    String prefix;
    switch (userType) {
      case "Dental Clinic":
        prefix = "Upload Clinic Certificate/Degree certificate";
        break;
      case "Dental Shop":
        prefix = "Upload Shop Certificate/Degree certificate";
        break;
      case "Dental Lab":
        prefix = "Upload Lab Certificate";
        break;
      case "Dental Consultant":
        prefix = "Upload Degree certificate";
        break;
      case "Job Seekers":
        prefix = "Upload Resume";
        break;
      default:
        prefix = "";
    }
    return prefix;
  }

  String registrationTitle(String? userType) {
    switch (userType) {
      case "Dental Clinic":
        return "Dentist Registration";
      case "Dental Shop":
        return "Shop Registration";
      case "Dental Lab":
        return "Lab Registration";
      case "Dental Mechanic":
        return "Mechanic Registration";
      case "Dental Consultant":
        return "Consultant Registration";
      case "Job Seekers":
        return "Job Seeker Registration";
      default:
        return "Create an Account";
    }
  }

  String registrationSubtitle(String? userType) {
    switch (userType) {
      case "Dental Clinic":
        return "Join our network and make your services accessible to more people.";
      case "Dental Shop":
      case "Dental Lab":
        return "Register your shop or lab with us and be a part of our trusted dental network.";
      case "Dental Mechanic":
        return "Register your workshop and connect with dental professionals near you.";
      case "Dental Consultant":
        return "Share your expertise and get discovered by clinics and patients.";
      case "Job Seekers":
        return "Create your profile and get matched with dental job opportunities.";
      default:
        return "Let's get started by filling out the form below";
    }
  }

  String? confirmPasswordValidator(
    String? value,
    TextEditingController passwordController,
  ) {
    if (value == null || value.isEmpty) {
      return "Confirm Password cannot be empty";
    }
    if (value != passwordController.text) return "Passwords do not match";
    //if(passwordController.text.length>6) return "Password length must be 6 characters";
    return null;
  }

  Future<bool> _showConfirmDetailsDialog() {
    final details = <String, String>{
      "User Type": loginController.selectedUserType ?? '',
      "Full Name": loginController.fullNameController.text,
      "Date of Birth": loginController.dobController.text,
      "Mobile": loginController.mobileController.text,
      "Email": loginController.emailController.text,
      "Name": loginController.typeNameController.text,
      "Address Line 1": loginController.addressLine1Controller.text,
      "Address Line 2": loginController.addressLine2Controller.text,
      "State": loginController.selectedState ?? '',
      "District": loginController.selectedDistrict ?? '',
      "City": loginController.selectedTaluka ?? '',
      "Area": loginController.selectedVillage ?? '',
      "Pincode": loginController.pinCodeController.text,
      "Website": loginController.websiteController.text,
      "Description": loginController.descriptionController.text,
    }..removeWhere((key, value) => value.trim().isEmpty);

    return showConfirmRegistrationDialog(context, details);
  }

  final int maxFiles = 3;
  Future<void> pickImages() async {
    if (loginController.images.length >= maxFiles) {
      Get.snackbar("Error", "Maximum $maxFiles files allowed");
      return;
    }
    try {
      final source = await Get.dialog(
        SimpleDialog(
          title: Center(
            child: Text(
              "Pick Media",
              style: AppTextStyles.caption(
                context,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          children: [
            SimpleDialogOption(
              child: Row(
                children: [
                  const Icon(Icons.image, color: AppColors.grey, size: 20),
                  const SizedBox(width: 10),
                  Text(
                    "Image",
                    style: AppTextStyles.caption(
                      context,
                      fontWeight: FontWeight.normal,
                    ),
                  ),
                ],
              ),
              onPressed: () => Get.back(result: "image"),
            ),
            const Padding(
              padding: EdgeInsets.all(8.0),
              child: Divider(thickness: 0.3, color: AppColors.grey),
            ),
            SimpleDialogOption(
              child: Row(
                children: [
                  const Icon(Icons.image, color: AppColors.grey, size: 20),
                  const SizedBox(width: 10),
                  Text(
                    "Video",
                    style: AppTextStyles.caption(
                      context,
                      fontWeight: FontWeight.normal,
                    ),
                  ),
                ],
              ),
              onPressed: () => Get.back(result: "video"),
            ),
          ],
        ),
      );
      print('sou$source');
      if (source == null) return;
      XFile? pickedFile;
      if (source == "image") {
        pickedFile = await _picker.pickImage(
          source: ImageSource.gallery,
          imageQuality: 80,
        );
      } else if (source == "video") {
        pickedFile = await _picker.pickVideo(source: ImageSource.gallery);
      }

      if (pickedFile == null) return;

      File selectedFile = File(pickedFile.path);

      if (pickedFile.path.endsWith(".mp4") ||
          pickedFile.path.endsWith(".mov")) {
        final compressed = await VideoCompress.compressVideo(
          pickedFile.path,
          quality: VideoQuality.MediumQuality,
        );

        if (compressed?.file != null) {
          selectedFile = compressed!.file!;
          print('video$selectedFile');
        }
      }
      loginController.images.add(selectedFile);
    } catch (e) {
      print("Pick media failed: $e");
      Get.snackbar("Error", "Failed to pick media $e");
    }
  }

  Future<void> pickCertificates() async {
    if (loginController.certificates.length >= 3) {
      Get.snackbar("Error", "Maximum three certificates allowed");
      print("Maximum 3 images allowed.");
      return;
    }

    if (Platform.isAndroid || Platform.isIOS || Platform.isWindows) {
      try {
        final List<XFile> selectedCertificates = await _picker.pickMultiImage();
        if (selectedCertificates != null) {
          int currentCount = loginController.certificates.length;
          int remainingSlots = 3 - currentCount;
          final limitedCertificates = selectedCertificates
              .take(remainingSlots)
              .toList();
          setState(() {
            loginController.certificates.addAll(
              limitedCertificates.map((x) => File(x.path)),
            );
          });
          if (selectedCertificates.length > remainingSlots) {
            Get.snackbar("Error", "Maximum three images allowed");
            print("Only $remainingSlots more images allowed (max 3).");
          }
        }
      } catch (e) {
        print('Error picking images: $e');
      }
    } else {
      print('pickMultiImage not supported on this platform');
    }
  }

  Future<void> pickSingleImage1() async {
    final XFile? pickedImage = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 80,
    );
    if (pickedImage != null) {
      final selectedImageFile = File(pickedImage.path);
      loginController.logoImage.clear();
      loginController.logoImages.add(selectedImageFile);
      //loginController.logoImages.clear();
      loginController.update();
    }
  }

  Widget _fileUploadCard({
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.primaryLight.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.primaryLight2, width: 1.2),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.description_outlined,
              color: AppColors.primary,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.caption(
                    context,
                    color: AppColors.black,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: AppTextStyles.caption(context, color: AppColors.grey),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          OutlinedButton.icon(
            onPressed: onTap,
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.primary,
              side: const BorderSide(color: AppColors.primary, width: 1.2),
              backgroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            ),
            icon: const Icon(Icons.upload_outlined, size: 16),
            label: Text(
              "Choose File",
              style: AppTextStyles.caption(
                context,
                color: AppColors.primary,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSingleImageWidget1({File? file, String? url}) {
    return Stack(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: file != null
              ? Image.file(
                  file,
                  fit: BoxFit.cover,
                  width: double.infinity,
                  height: double.infinity,
                )
              : Image.network(
                  url!,
                  fit: BoxFit.cover,
                  width: double.infinity,
                  height: double.infinity,
                ),
        ),
        Positioned(
          right: 0,
          top: 0,
          child: GestureDetector(
            onTap: () {
              loginController.logoImages.clear();
              loginController.logoImage.clear();
              loginController.update();
            },
            child: const Icon(Icons.cancel, color: Colors.white),
          ),
        ),
        Positioned(
          right: 10,
          bottom: 10,
          child: GestureDetector(
            onTap: () => pickSingleImage1(),
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: Colors.black54,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.edit, color: Colors.white),
            ),
          ),
        ),
      ],
    );
  }

  Future<String> getAddressFromLatLng(double lat, double lng) async {
    try {
      List<Placemark> placemarks = await placemarkFromCoordinates(lat, lng);
      Placemark place = placemarks.first;
      return '${place.subLocality}, ${place.locality} ${place.postalCode}';
    } catch (e) {
      return '';
    }
  }

  Future<void> getLocation() async {
    final position = await LocationService.getCurrentLocation();

    if (position != null) {
      loginController.latitude = position.latitude;
      loginController.longitude = position.longitude;
      print('latitude ${loginController.latitude}');
      print('longitude ${loginController.longitude}');
    } else {
      Get.snackbar('Location', 'Unable to get location');
    }
  }

  Future<void> _loadPreselectedUserType() async {
    final prefs = await SharedPreferences.getInstance();
    final savedType = prefs.getString(professionalTypeStorage);
    if (savedType != null && savedType.isNotEmpty) {
      loginController.selectedUserType = savedType;
      loginController.update();
    }
  }

  @override
  void initState() {
    loginController.clearProfileData();
    loginController.fetchStates();
    jobController.getJobCategoryLists("", context);
    getLocation();
    _loadPreselectedUserType();
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size.width;
    final userType = Api.userInfo.read('userType') ?? "";
    print('dgsw$userType');
    loginController.selectedUserType;
    List<Map<String, String>> dropdownItems;

    if (userType == "superAdmin") {
      dropdownItems = allItems;
    } else if (userType == "admin") {
      dropdownItems = allItems.where((e) => e["key"] != "superAdmin").toList();
    } else {
      dropdownItems = allItems
          .where((e) => e["key"] != "admin" && e["key"] != "superAdmin")
          .toList();
    }
    return Scaffold(
      backgroundColor: const Color(0xFFFDFDFD),
      appBar: AppBar(
        backgroundColor: const Color(0xFFFDFDFD),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: AppColors.black),
          onPressed: () => Get.back(),
        ),
      ),
      body: Form(
        key: _formKeyRegister,
        child: GetBuilder<LoginController>(
          builder: (controller) {
            return LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(10.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.all(12.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Stack(
                                  clipBehavior: Clip.none,
                                  children: [
                                    // Positioned(
                                    //   top: -6,
                                    //   right: 0,
                                    //   child: Icon(
                                    //     Icons.local_hospital_outlined,
                                    //     size: size * 0.12,
                                    //     color: AppColors.primaryLight2
                                    //         .withOpacity(0.5),
                                    //   ),
                                    // ),
                                    SizedBox(
                                      width: double.infinity,
                                      child: Column(
                                        children: [
                                          Container(
                                            width: size * 0.22,
                                            height: size * 0.22,
                                            decoration: BoxDecoration(
                                              shape: BoxShape.circle,
                                              border: Border.all(
                                                color: AppColors.primary,
                                                width: 2,
                                              ),
                                            ),
                                            child: ClipOval(
                                              child: Image.asset(
                                                'assets/images/logolyd.jpg',
                                                fit: BoxFit.cover,
                                                errorBuilder:
                                                    (
                                                      context,
                                                      error,
                                                      stackTrace,
                                                    ) => const Icon(
                                                      Icons.local_hospital,
                                                      color: AppColors.primary,
                                                    ),
                                              ),
                                            ),
                                          ),
                                          SizedBox(height: size * 0.015),
                                          Text(
                                            "LYD",
                                            style: AppTextStyles.headline1(
                                              context,
                                              color: AppColors.black,
                                            ),
                                            textAlign: TextAlign.center,
                                          ),
                                          Text(
                                            "Locate Your Dentist",
                                            style: AppTextStyles.caption(
                                              context,
                                              color: AppColors.primary,
                                              fontWeight: FontWeight.w600,
                                            ),
                                            textAlign: TextAlign.center,
                                          ),
                                          SizedBox(height: size * 0.04),
                                          Text(
                                            registrationTitle(
                                              loginController.selectedUserType,
                                            ),
                                            style: AppTextStyles.subtitle(
                                              context,
                                              color: AppColors.black,
                                            ),
                                            textAlign: TextAlign.center,
                                          ),
                                          SizedBox(height: size * 0.01),
                                          Text(
                                            registrationSubtitle(
                                              loginController.selectedUserType,
                                            ),
                                            textAlign: TextAlign.center,
                                            style: AppTextStyles.caption(
                                              context,
                                              color: AppColors.grey,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                SizedBox(height: size * 0.04),

                                CustomTextField(
                                  hint: "Name",
                                  prefixIcon: Icons.person_outline,
                                  fillColor: Colors.white,
                                  borderColor: AppColors.primaryLight2,
                                  controller:
                                      loginController.fullNameController,
                                ),
                                SizedBox(height: size * 0.03),
                                CustomTextField(
                                  hint: "Date of Birth",
                                  prefixIcon: Icons.calendar_today_outlined,
                                  controller: loginController.dobController,
                                  fillColor: Colors.white,
                                  borderColor: AppColors.primaryLight2,
                                  readOnly: true,
                                  onTap: () async {
                                    DateTime? pickedDate = await showDatePicker(
                                      context: context,
                                      initialDate: DateTime(2000),
                                      firstDate: DateTime(1900),
                                      lastDate: DateTime.now(),
                                    );
                                    if (pickedDate != null) {
                                      loginController.dobController.text =
                                          "${pickedDate.day}-${pickedDate.month}-${pickedDate.year}";
                                    }
                                  },
                                ),
                                SizedBox(height: size * 0.03),
                                Row(
                                  children: [
                                    Text(
                                      "Gender",
                                      style: AppTextStyles.caption(
                                        context,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    ...loginController.genderList.map(
                                      (gender) => Padding(
                                        padding: const EdgeInsets.only(
                                          right: 12,
                                        ),
                                        child: GestureDetector(
                                          onTap: () {
                                            setState(() {
                                              loginController.selectedGender =
                                                  gender;
                                            });
                                          },
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Radio<String>(
                                                value: gender,
                                                groupValue: loginController
                                                    .selectedGender,
                                                activeColor: AppColors.primary,
                                                materialTapTargetSize:
                                                    MaterialTapTargetSize
                                                        .shrinkWrap,
                                                onChanged: (val) {
                                                  setState(() {
                                                    loginController
                                                            .selectedGender =
                                                        val;
                                                  });
                                                },
                                              ),
                                              Text(
                                                gender,
                                                style: AppTextStyles.caption(
                                                  context,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                SizedBox(height: size * 0.03),
                                CustomTextField(
                                  hint: "Email",
                                  prefixIcon: Icons.email_outlined,
                                  fillColor: Colors.white,
                                  borderColor: AppColors.primaryLight2,
                                  controller: loginController.emailController,
                                  keyboardType: TextInputType.emailAddress,
                                ),
                                SizedBox(height: size * 0.03),

                                CustomTextField(
                                  hint: "Mobile Number",
                                  prefixIcon: Icons.phone_outlined,
                                  fillColor: Colors.white,
                                  borderColor: AppColors.primaryLight2,
                                  controller: loginController.mobileController,
                                  keyboardType: TextInputType.number,
                                  maxLength: 10,
                                  validator: (value) {
                                    if (value == null || value.isEmpty) {
                                      return "Mobile Number cannot be empty";
                                    }
                                    if (!RegExp(
                                      r'^[6-9]\d{9}$',
                                    ).hasMatch(value)) {
                                      return "Enter a valid 10-digit mobile number starting with 6-9";
                                    }
                                    return null;
                                  },
                                ),
                                SizedBox(height: size * 0.03),
                                CustomTextField(
                                  hint: "Password",
                                  prefixIcon: Icons.lock_outline,
                                  fillColor: Colors.white,
                                  borderColor: AppColors.primaryLight2,
                                  isPassword: true,
                                  controller:
                                      loginController.passwordController,
                                  validator: (value) {
                                    if (value == null || value.isEmpty) {
                                      return "Password cannot be empty";
                                    }

                                    if (value.length < 4) {
                                      return "Password must be at least 4 characters";
                                    }
                                    if (!RegExp(
                                      r'[!@#$%^&*(),.?":{}|<>]',
                                    ).hasMatch(value)) {
                                      return "Password must contain at least one special character";
                                    }

                                    return null;
                                  },
                                ),
                                SizedBox(height: size * 0.03),

                                CustomTextField(
                                  hint: "Confirm Password",
                                  isPassword: true,
                                  prefixIcon: Icons.lock_outline,
                                  fillColor: Colors.white,
                                  borderColor: AppColors.primaryLight2,
                                  controller:
                                      loginController.confirmPasswordController,
                                  validator: (value) =>
                                      confirmPasswordValidator(
                                        value,
                                        loginController.passwordController,
                                      ),
                                ),

                                SizedBox(height: size * 0.03),

                                // CustomDropdownField(
                                //   hint: "User Type",
                                //   items: filteredItems
                                //       .map((e) => e["key"]!)
                                //       .toList(),
                                //   selectedValue: _selectedUserTypeKey,
                                //   onChanged: (value) {
                                //     setState(() {
                                //       _selectedUserTypeKey = value;

                                //       final selected = filteredItems.firstWhere(
                                //         (e) => e["key"] == value,
                                //       );

                                //       loginController.selectedUserType =
                                //           selected["value"]!;

                                //       print(
                                //         loginController.selectedUserType,
                                //       ); // dentist
                                //     });
                                //   },
                                // ),
                                if (userType == 'superAdmin')
                                  CustomDropdownField(
                                    hint: "User Type",
                                    fillColor: Colors.white,
                                    borderColor: AppColors.primaryLight2,
                                    items: dropdownItems
                                        .map((e) => e["value"]!)
                                        .toList(),
                                    selectedValue:
                                        loginController.selectedUserType,
                                    onChanged: (v) {
                                      setState(() {
                                        loginController.selectedUserType = v;
                                      });
                                    },
                                  ),
                                SizedBox(height: size * 0.03),

                                // CustomDropdownField(
                                //   hint: "Select UserType",
                                //   items: dropdownItems
                                //       .map((e) => e["value"]!)
                                //       .toList(),
                                //   selectedValue: loginController.selectedUserType,
                                //   onChanged: (v) {
                                //     setState(() {
                                //       loginController.selectedUserType = v;
                                //     });
                                //   },
                                // ),
                                if (loginController.selectedUserType != null &&
                                    loginController
                                        .selectedUserType!
                                        .isNotEmpty &&
                                    loginController.selectedUserType !=
                                        'Job Seekers')
                                  Column(
                                    children: [
                                      SizedBox(height: size * 0.03),
                                      // if(loginController.selectedUserType !='Job Seekers')
                                      CustomTextField(
                                        hint:
                                            loginController.selectedUserType ==
                                                'Job Seekers'
                                            ? "College Name"
                                            : "${loginController.selectedUserType?.split(' ').sublist(1).join(' ')} Name",
                                        fillColor: Colors.white,
                                        borderColor: AppColors.primaryLight2,
                                        icon: Icons.store,
                                        controller:
                                            loginController.typeNameController,
                                      ),
                                    ],
                                  ),
                                SizedBox(height: size * 0.03),
                                CustomTextField(
                                  hint:
                                      "Address Line 1 (House No, Street Name)",
                                  prefixIcon: Icons.location_on_outlined,
                                  fillColor: Colors.white,
                                  borderColor: AppColors.primaryLight2,
                                  controller:
                                      loginController.addressLine1Controller,
                                ),
                                SizedBox(height: size * 0.03),
                                CustomTextField(
                                  hint:
                                      "Address Line 2 (Landmark, Area, Building)",
                                  prefixIcon: Icons.location_on_outlined,
                                  fillColor: Colors.white,
                                  borderColor: AppColors.primaryLight2,
                                  controller:
                                      loginController.addressLine2Controller,
                                ),
                                SizedBox(height: size * 0.03),

                                GetBuilder<LoginController>(
                                  builder: (controller) {
                                    return CustomDropdown<String>.search(
                                      hintText: "Select State",
                                      decoration: CustomDropdownDecoration(
                                        closedFillColor: Colors.white,
                                        expandedFillColor: Colors.white,
                                        closedBorder: Border.all(
                                          color: AppColors.primaryLight2,
                                          width: 1.5,
                                        ),
                                        expandedBorder: Border.all(
                                          color: AppColors.primary,
                                          width: 2,
                                        ),
                                        closedBorderRadius:
                                            BorderRadius.circular(10),
                                        expandedBorderRadius:
                                            BorderRadius.circular(10),
                                        prefixIcon: const Icon(
                                          Icons.map_outlined,
                                          color: AppColors.grey,
                                        ),
                                        hintStyle: AppTextStyles.caption(
                                          context,
                                          color: AppColors.grey,
                                        ),
                                        headerStyle: AppTextStyles.caption(
                                          context,
                                          color: Colors.black,
                                        ),
                                        listItemStyle: AppTextStyles.caption(
                                          context,
                                          color: Colors.black,
                                        ),
                                      ),
                                      items: controller.states
                                          .map((s) => s.toString())
                                          .toList(),
                                      initialItem:
                                          controller.states.contains(
                                            controller.selectedState,
                                          )
                                          ? controller.selectedState
                                          : null,
                                      onChanged: (val) async {
                                        if (val != null) {
                                          controller.selectedState = val;
                                          controller.districts.clear();
                                          controller.selectedDistrict = null;
                                          controller.selectedTaluka = null;
                                          controller.selectedVillage = null;
                                          final state = controller.states
                                              .firstWhere((s) => s == val);
                                          print('state  selected$state');
                                          await controller.fetchDistricts(
                                            state.toString(),
                                          );
                                          controller.update();
                                        }
                                      },
                                    );
                                  },
                                ),

                                SizedBox(height: size * 0.03),

                                GetBuilder<LoginController>(
                                  builder: (controller) {
                                    return CustomDropdown<String>.search(
                                      hintText: "Select District",
                                      items: controller.districts
                                          .map((d) => d.toString())
                                          .toList(),
                                      initialItem:
                                          controller.districts.contains(
                                            controller.selectedDistrict,
                                          )
                                          ? controller.selectedDistrict
                                          : null,
                                      decoration: CustomDropdownDecoration(
                                        hintStyle: AppTextStyles.caption(
                                          context,
                                          color: AppColors.grey,
                                        ),
                                        headerStyle: AppTextStyles.caption(
                                          context,
                                          color: Colors.black,
                                        ),
                                        listItemStyle: AppTextStyles.caption(
                                          context,
                                          color: Colors.black,
                                        ),
                                        closedFillColor: Colors.white,
                                        expandedFillColor: Colors.white,
                                        closedBorder: Border.all(
                                          color: AppColors.primaryLight2,
                                          width: 1.5,
                                        ),
                                        expandedBorder: Border.all(
                                          color: AppColors.primary,
                                          width: 2,
                                        ),
                                        closedBorderRadius:
                                            BorderRadius.circular(10),
                                        expandedBorderRadius:
                                            BorderRadius.circular(10),
                                        prefixIcon: const Icon(
                                          Icons.location_city_outlined,
                                          color: AppColors.grey,
                                        ),
                                      ),
                                      onChanged: (val) async {
                                        if (val != null) {
                                          controller.selectedDistrict = val;
                                          controller.talukas.clear();
                                          controller.selectedTaluka = null;
                                          controller.selectedVillage = null;
                                          final district = controller.districts
                                              .firstWhere((d) => d == val);
                                          print(
                                            'sub district selected$district',
                                          );
                                          await controller.fetchTalukas([
                                            district,
                                          ]);
                                          controller.update();
                                        }
                                      },
                                    );
                                  },
                                ),

                                SizedBox(height: size * 0.03),

                                GetBuilder<LoginController>(
                                  builder: (controller) {
                                    final items = loginController.talukas
                                        .map((t) => t.toString())
                                        .toList();
                                    final initialItem =
                                        items.contains(
                                          loginController.selectedTaluka,
                                        )
                                        ? loginController.selectedTaluka
                                        : null;
                                    return DefaultTextStyle(
                                      style: AppTextStyles.caption(
                                        context,
                                        color: Colors.black,
                                        fontWeight: FontWeight.normal,
                                      ),
                                      child: CustomDropdown<String>.search(
                                        hintText: "Select  taluka/town",
                                        items: items,
                                        initialItem: initialItem,

                                        decoration: CustomDropdownDecoration(
                                          hintStyle: AppTextStyles.caption(
                                            context,
                                            color: AppColors.grey,
                                          ),
                                          headerStyle: AppTextStyles.caption(
                                            context,
                                            color: Colors.black,
                                          ),
                                          listItemStyle: AppTextStyles.caption(
                                            context,
                                            color: Colors.black,
                                          ),
                                          closedFillColor: Colors.white,
                                          expandedFillColor: Colors.white,
                                          closedBorder: Border.all(
                                            color: AppColors.primaryLight2,
                                            width: 1.5,
                                          ),
                                          expandedBorder: Border.all(
                                            color: AppColors.primary,
                                            width: 2,
                                          ),
                                          closedBorderRadius:
                                              BorderRadius.circular(10),
                                          expandedBorderRadius:
                                              BorderRadius.circular(10),
                                          prefixIcon: const Icon(
                                            Icons.holiday_village_outlined,
                                            color: AppColors.grey,
                                          ),
                                        ),
                                        onChanged: (val) async {
                                          setState(
                                            () =>
                                                loginController.selectedTaluka =
                                                    val,
                                          );
                                          if (val != null) {
                                            final taluka = loginController
                                                .talukas
                                                .firstWhere((t) => t == val);
                                            controller.villages.clear();
                                            await loginController.fetchVillages(
                                              [taluka],
                                            );
                                            loginController.update();
                                            print(
                                              'taluka${loginController.selectedTaluka}',
                                            );
                                          }
                                        },
                                      ),
                                    );
                                  },
                                ),

                                SizedBox(height: size * 0.03),
                                GetBuilder<LoginController>(
                                  builder: (controller) {
                                    final items = controller.villages
                                        .map((v) => v.toString())
                                        .toList();
                                    final initialItem =
                                        items.contains(
                                          controller.selectedVillage,
                                        )
                                        ? controller.selectedVillage
                                        : null;
                                    return DefaultTextStyle(
                                      style: AppTextStyles.caption(
                                        context,
                                        color: Colors.black,
                                        fontWeight: FontWeight.normal,
                                      ),
                                      child: CustomDropdown<String>.search(
                                        hintText: "Select Area",
                                        items: items,
                                        initialItem: initialItem,
                                        decoration: CustomDropdownDecoration(
                                          hintStyle: AppTextStyles.caption(
                                            context,
                                            color: AppColors.grey,
                                          ),
                                          headerStyle: AppTextStyles.caption(
                                            context,
                                            color: Colors.black,
                                          ),
                                          listItemStyle: AppTextStyles.caption(
                                            context,
                                            color: Colors.black,
                                          ),
                                          closedFillColor: Colors.white,
                                          expandedFillColor: Colors.white,
                                          closedBorder: Border.all(
                                            color: AppColors.primaryLight2,
                                            width: 1.5,
                                          ),
                                          expandedBorder: Border.all(
                                            color: AppColors.primary,
                                            width: 2,
                                          ),
                                          closedBorderRadius:
                                              BorderRadius.circular(10),
                                          expandedBorderRadius:
                                              BorderRadius.circular(10),
                                          prefixIcon: const Icon(
                                            Icons.pin_drop_outlined,
                                            color: AppColors.grey,
                                          ),
                                        ),
                                        onChanged: (val) {
                                          setState(
                                            () =>
                                                loginController
                                                        .selectedVillage =
                                                    val,
                                          );
                                          loginController.update();
                                          print(
                                            'Area${loginController.selectedArea}',
                                          );
                                        },
                                      ),
                                    );
                                  },
                                ),
                                SizedBox(height: size * 0.03),
                                CustomTextField(
                                  hint: "PinCode",
                                  prefixIcon: Icons.pin_outlined,
                                  fillColor: Colors.white,
                                  borderColor: AppColors.primaryLight2,
                                  controller: loginController.pinCodeController,
                                  keyboardType: TextInputType.number,
                                  maxLength: 6,
                                ),
                                if (loginController.selectedUserType ==
                                    "Job Seekers")
                                  Column(
                                    children: [
                                      SizedBox(height: size * 0.03),
                                      Text(
                                        "Job Category Preferences",
                                        style: AppTextStyles.caption(
                                          fontWeight: FontWeight.bold,
                                          context,
                                        ),
                                      ),
                                      SizedBox(height: size * 0.01),
                                      GetBuilder<JobController>(
                                        builder: (jobController) {
                                          final List<MultiSelectItem<String>>
                                          categoryItems = jobController
                                              .jobCategoryAdmin
                                              .map(
                                                (e) => MultiSelectItem<String>(
                                                  e.name.trim(),
                                                  e.name.trim(),
                                                ),
                                              )
                                              .toList();
                                          return MultiSelectDialogField<String>(
                                            items: categoryItems,
                                            selectedColor: AppColors.primary,
                                            initialValue: loginController
                                                .selectedCategories,

                                            decoration: BoxDecoration(
                                              color: Colors.grey[100],
                                              borderRadius:
                                                  BorderRadius.circular(10),
                                              border: Border.all(
                                                color: AppColors.grey,
                                                width: 0.1,
                                              ),
                                            ),
                                            buttonText: Text(
                                              "Select Job Categories",
                                              style: AppTextStyles.caption(
                                                context,
                                                color: AppColors.grey,
                                                fontWeight: FontWeight.normal,
                                              ),
                                            ),
                                            onConfirm: (results) {
                                              loginController
                                                      .selectedCategories =
                                                  results;
                                              loginController.update();
                                            },
                                          );
                                        },
                                      ),
                                    ],
                                  ),
                                SizedBox(height: size * 0.01),

                                // if (loginController.selectedUserType !=
                                //     "Job Seekers"&&Api.userInfo.read('userType')!=null)
                                //   CustomTextField(
                                //     hint: "location Link",
                                //     prefixIcon: Icons.pin_drop_outlined,
                                //     fillColor: Colors.white,
                                //     borderColor: AppColors.primaryLight2,
                                //     controller:
                                //         loginController.locationController,
                                //   ),
                                // SizedBox(height: size * 0.03),
                                // if (loginController.selectedUserType !=
                                //     "Job Seekers"&&Api.userInfo.read('userType')!=null)
                                // CustomTextField(
                                //   hint: "Website Link",
                                //   prefixIcon: Icons.language_outlined,
                                //   fillColor: Colors.white,
                                //   borderColor: AppColors.primaryLight2,
                                //   controller:
                                //       loginController.websiteController,
                                // ),
                                // Text(
                                //   '**Not Mandatory **',
                                //   style: AppTextStyles.caption(
                                //     context,
                                //     color: Colors.redAccent,
                                //   ),
                                // ),

                                // SizedBox(height: size * 0.01),
                                if (loginController.selectedUserType ==
                                    'Dental Consultant')
                                  GetBuilder<LoginController>(
                                    builder: (controller) {
                                      return Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'Available Timing',
                                            style: AppTextStyles.caption(
                                              context,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                          SizedBox(height: size * 0.01),
                                          Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: ['Morning', 'Evening'].map((
                                              timing,
                                            ) {
                                              final selected = controller
                                                  .selectedAvailableTiming
                                                  .contains(timing);
                                              return Padding(
                                                padding: EdgeInsets.only(
                                                  bottom: size * 0.02,
                                                ),
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    FilterChip(
                                                      label: Text(timing),
                                                      selected: selected,
                                                      onSelected: (val) {
                                                        if (val) {
                                                          controller
                                                              .selectedAvailableTiming
                                                              .add(timing);
                                                        } else {
                                                          controller
                                                              .selectedAvailableTiming
                                                              .remove(timing);
                                                          controller.timingFrom
                                                              .remove(timing);
                                                          controller.timingTo
                                                              .remove(timing);
                                                        }
                                                        controller.update();
                                                      },
                                                    ),
                                                    if (selected) ...[
                                                      SizedBox(
                                                        height: size * 0.015,
                                                      ),
                                                      Row(
                                                        children: [
                                                          Expanded(
                                                            child: OutlinedButton(
                                                              onPressed: () =>
                                                                  controller
                                                                      .pickTiming(
                                                                        context,
                                                                        timing,
                                                                        true,
                                                                      ),
                                                              child: Text(
                                                                controller.timingFrom[timing] !=
                                                                        null
                                                                    ? controller.formatTimeOfDay(
                                                                        controller
                                                                            .timingFrom[timing],
                                                                      )
                                                                    : "From",
                                                              ),
                                                            ),
                                                          ),
                                                          SizedBox(
                                                            width: size * 0.02,
                                                          ),
                                                          Expanded(
                                                            child: OutlinedButton(
                                                              onPressed: () =>
                                                                  controller
                                                                      .pickTiming(
                                                                        context,
                                                                        timing,
                                                                        false,
                                                                      ),
                                                              child: Text(
                                                                controller.timingTo[timing] !=
                                                                        null
                                                                    ? controller.formatTimeOfDay(
                                                                        controller
                                                                            .timingTo[timing],
                                                                      )
                                                                    : "To",
                                                              ),
                                                            ),
                                                          ),
                                                        ],
                                                      ),
                                                    ],
                                                  ],
                                                ),
                                              );
                                            }).toList(),
                                          ),
                                          SizedBox(height: size * 0.03),
                                          Text(
                                            'Available Location (min 2, max 5)',
                                            style: AppTextStyles.caption(
                                              context,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                          SizedBox(height: size * 0.01),
                                          if (controller
                                              .selectedAvailableLocations
                                              .isNotEmpty)
                                            Wrap(
                                              spacing: 8,
                                              runSpacing: 8,
                                              children: controller
                                                  .selectedAvailableLocations
                                                  .map((loc) {
                                                    return Chip(
                                                      label: Text(loc),
                                                      onDeleted: () => controller
                                                          .removeAvailableLocation(
                                                            loc,
                                                          ),
                                                    );
                                                  })
                                                  .toList(),
                                            ),
                                          if (controller
                                                  .selectedAvailableLocations
                                                  .length <
                                              5) ...[
                                            SizedBox(height: size * 0.01),
                                            Row(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.center,
                                              children: [
                                                Expanded(
                                                  child: CustomTextField(
                                                    hint: "Add a location",
                                                    prefixIcon: Icons
                                                        .location_on_outlined,
                                                    fillColor: Colors.white,
                                                    borderColor:
                                                        AppColors.primaryLight2,
                                                    controller: loginController
                                                        .availableLocationController,
                                                  ),
                                                ),
                                                IconButton(
                                                  icon: Icon(
                                                    Icons.add_circle,
                                                    color: AppColors.primary,
                                                  ),
                                                  onPressed: () => controller
                                                      .addAvailableLocation(),
                                                ),
                                              ],
                                            ),
                                          ],
                                          SizedBox(height: size * 0.03),
                                          DefaultTextStyle(
                                            style: AppTextStyles.caption(
                                              context,
                                              color: Colors.black,
                                              fontWeight: FontWeight.normal,
                                            ),
                                            child: CustomDropdown<String>.search(
                                              hintText: "Select Degree",
                                              items: controller.degreeList,
                                              initialItem:
                                                  controller.degreeList
                                                      .contains(
                                                        controller
                                                            .selectedDegree,
                                                      )
                                                  ? controller.selectedDegree
                                                  : null,
                                              decoration:
                                                  CustomDropdownDecoration(
                                                    hintStyle:
                                                        AppTextStyles.caption(
                                                          context,
                                                          color: AppColors.grey,
                                                        ),
                                                    headerStyle:
                                                        AppTextStyles.caption(
                                                          context,
                                                          color: Colors.black,
                                                        ),
                                                    listItemStyle:
                                                        AppTextStyles.caption(
                                                          context,
                                                          color: Colors.black,
                                                        ),
                                                    closedFillColor:
                                                        Colors.white,
                                                    expandedFillColor:
                                                        Colors.white,
                                                    closedBorder: Border.all(
                                                      color: AppColors
                                                          .primaryLight2,
                                                      width: 1.5,
                                                    ),
                                                    expandedBorder: Border.all(
                                                      color: AppColors.primary,
                                                      width: 2,
                                                    ),
                                                  ),
                                              onChanged: (val) {
                                                controller.selectedDegree = val;
                                                if (val !=
                                                    'Other Specialities') {
                                                  controller
                                                      .otherDegreeController
                                                      .clear();
                                                }
                                                controller.update();
                                              },
                                            ),
                                          ),
                                          if (controller.selectedDegree ==
                                              'Other Specialities') ...[
                                            SizedBox(height: size * 0.03),
                                            CustomTextField(
                                              hint: "Specify Speciality",
                                              prefixIcon: Icons.edit_outlined,
                                              fillColor: Colors.white,
                                              borderColor:
                                                  AppColors.primaryLight2,
                                              controller: controller
                                                  .otherDegreeController,
                                            ),
                                          ],
                                          SizedBox(height: size * 0.03),
                                        ],
                                      );
                                    },
                                  ),

                                if (loginController.selectedUserType ==
                                        'Dental Clinic' ||
                                    loginController.selectedUserType ==
                                        'Dental Consultant')
                                  GetBuilder<LoginController>(
                                    builder: (controller) {
                                      return Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'Course',
                                            style: AppTextStyles.caption(
                                              context,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                          Row(
                                            children: controller.courseList
                                                .map(
                                                  (course) => Padding(
                                                    padding:
                                                        const EdgeInsets.only(
                                                          right: 12,
                                                        ),
                                                    child: GestureDetector(
                                                      onTap: () {
                                                        controller
                                                                .selectedCourse =
                                                            course;
                                                        if (course !=
                                                            'Others') {
                                                          controller
                                                              .otherCourseController
                                                              .clear();
                                                        }
                                                        controller.update();
                                                      },
                                                      child: Row(
                                                        mainAxisSize:
                                                            MainAxisSize.min,
                                                        children: [
                                                          Radio<String>(
                                                            value: course,
                                                            groupValue: controller
                                                                .selectedCourse,
                                                            activeColor:
                                                                AppColors
                                                                    .primary,
                                                            materialTapTargetSize:
                                                                MaterialTapTargetSize
                                                                    .shrinkWrap,
                                                            onChanged: (val) {
                                                              controller
                                                                      .selectedCourse =
                                                                  val;
                                                              if (val !=
                                                                  'Others') {
                                                                controller
                                                                    .otherCourseController
                                                                    .clear();
                                                              }
                                                              controller
                                                                  .update();
                                                            },
                                                          ),
                                                          Text(
                                                            course,
                                                            style:
                                                                AppTextStyles.caption(
                                                                  context,
                                                                ),
                                                          ),
                                                        ],
                                                      ),
                                                    ),
                                                  ),
                                                )
                                                .toList(),
                                          ),
                                          if (controller.selectedCourse ==
                                              'Others') ...[
                                            SizedBox(height: size * 0.02),
                                            CustomTextField(
                                              hint: "Specify Course",
                                              prefixIcon: Icons.edit_outlined,
                                              fillColor: Colors.white,
                                              borderColor:
                                                  AppColors.primaryLight2,
                                              controller: controller
                                                  .otherCourseController,
                                            ),
                                          ],
                                          SizedBox(height: size * 0.03),
                                          CustomTextField(
                                            hint:
                                                "Dental Council Registration Number",
                                            prefixIcon: Icons.badge_outlined,
                                            fillColor: Colors.white,
                                            borderColor:
                                                AppColors.primaryLight2,
                                            controller: controller
                                                .registrationNumberController,
                                            validator: (value) => null,
                                          ),
                                          SizedBox(height: size * 0.03),
                                        ],
                                      );
                                    },
                                  ),

                                if (loginController.selectedUserType != null &&
                                    loginController.selectedUserType !=
                                        "Dental Mechanic") ...[
                                  SizedBox(height: size * 0.02),
                                  _fileUploadCard(
                                    title: userTypes(
                                      loginController.selectedUserType
                                          .toString(),
                                    ),
                                    subtitle: "PDF, JPG or PNG • up to 3 files",
                                    onTap: () async {
                                      pickCertificates();
                                    },
                                  ),
                                  SizedBox(height: size * 0.01),
                                ],
                                if (loginController.selectedUserType != null &&
                                    loginController.selectedUserType !=
                                        "Dental Mechanic") ...[
                                  SizedBox(
                                    height:
                                        loginController.certificates.isNotEmpty
                                        ? size * 0.35
                                        : 30,
                                    child: loginController.certificates.isEmpty
                                        ? Center(
                                            child: Text(
                                              "No certificate selected",
                                              style: AppTextStyles.caption(
                                                context,
                                                color: AppColors.black,
                                              ),
                                            ),
                                          )
                                        : GridView.builder(
                                            padding: const EdgeInsets.all(10),
                                            gridDelegate:
                                                const SliverGridDelegateWithFixedCrossAxisCount(
                                                  crossAxisCount: 3,
                                                  crossAxisSpacing: 10,
                                                  mainAxisSpacing: 10,
                                                ),
                                            itemCount: loginController
                                                .certificates
                                                .length,
                                            itemBuilder: (context, index) {
                                              final file = loginController
                                                  .certificates[index];
                                              final path = file.path;
                                              final isPdf = path
                                                  .toLowerCase()
                                                  .endsWith(".pdf");
                                              return Stack(
                                                children: [
                                                  GestureDetector(
                                                    onTap: () {
                                                      Navigator.push(
                                                        context,
                                                        MaterialPageRoute(
                                                          builder: (_) =>
                                                              ViewPDFPage(
                                                                pdfUrl: path,
                                                              ),
                                                        ),
                                                      );
                                                    },
                                                    child: ClipRRect(
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                            10,
                                                          ),
                                                      child: isPdf
                                                          ? Container(
                                                              color: Colors
                                                                  .grey[300],
                                                              child: const Center(
                                                                child: Icon(
                                                                  Icons
                                                                      .picture_as_pdf,
                                                                  size: 40,
                                                                  color: Colors
                                                                      .red,
                                                                ),
                                                              ),
                                                            )
                                                          : Image.file(
                                                              file,
                                                              fit: BoxFit.cover,
                                                              width: double
                                                                  .infinity,
                                                              height: double
                                                                  .infinity,
                                                            ),
                                                    ),
                                                  ),
                                                  Positioned(
                                                    right: 0,
                                                    top: 0,
                                                    child: GestureDetector(
                                                      onTap: () {
                                                        setState(() {
                                                          loginController
                                                              .certificates
                                                              .removeAt(index);
                                                        });
                                                      },
                                                      child: const Icon(
                                                        Icons.cancel,
                                                        color: Colors.white,
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              );
                                            },
                                          ),
                                  ),
                                  Center(
                                    child: Text(
                                      "** maximum 3 images/pdf allowed",
                                      style: TextStyle(
                                        color: Colors.redAccent,
                                        fontSize: size * 0.019,
                                        fontWeight: FontWeight.normal,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 5),
                                  Text(
                                    '* This field is optional. You can upload your certificate after registration.',
                                    style: AppTextStyles.caption(
                                      context,
                                      color: Colors.redAccent,
                                    ),
                                  ),
                                ],
                                //SizedBox(height: size * 0.03),
                                if (loginController.selectedUserType ==
                                        'Dental Clinic' ||
                                    loginController.selectedUserType ==
                                        'Dental Shop' ||
                                    loginController.selectedUserType ==
                                        'Dental Mechanic' ||
                                    loginController.selectedUserType ==
                                        'Dental Lab') ...[
                                  SizedBox(height: size * 0.02),
                                  _fileUploadCard(
                                    title: uploadImages(
                                      loginController.selectedUserType
                                          .toString(),
                                    ),
                                    subtitle: "JPG or PNG • up to 3 images",
                                    onTap: () async {
                                      pickImages();
                                    },
                                  ),
                                  SizedBox(height: size * 0.03),
                                ],
                                if (loginController.selectedUserType ==
                                        'Dental Clinic' ||
                                    loginController.selectedUserType ==
                                        'Dental Shop' ||
                                    loginController.selectedUserType ==
                                        'Dental Mechanic' ||
                                    loginController.selectedUserType ==
                                        'Dental Lab') ...[
                                  SizedBox(
                                    height: loginController.images.isNotEmpty
                                        ? size * 0.35
                                        : 30,
                                    child: loginController.images.isEmpty
                                        ? Center(
                                            child: Text(
                                              "No images selected",
                                              style: AppTextStyles.caption(
                                                context,
                                                color: AppColors.black,
                                              ),
                                            ),
                                          )
                                        : GridView.builder(
                                            padding: const EdgeInsets.all(10),
                                            gridDelegate:
                                                const SliverGridDelegateWithFixedCrossAxisCount(
                                                  crossAxisCount: 3,
                                                  crossAxisSpacing: 10,
                                                  mainAxisSpacing: 10,
                                                ),
                                            itemCount:
                                                loginController.images.length,
                                            itemBuilder: (context, index) {
                                              return Stack(
                                                children: [
                                                  ClipRRect(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                          10,
                                                        ),
                                                    child: Image.file(
                                                      loginController
                                                          .images[index],
                                                      fit: BoxFit.cover,
                                                      width: double.infinity,
                                                      height: double.infinity,
                                                    ),
                                                  ),
                                                  Positioned(
                                                    right: 0,
                                                    top: 0,
                                                    child: GestureDetector(
                                                      onTap: () {
                                                        setState(() {
                                                          loginController.images
                                                              .removeAt(index);
                                                        });
                                                      },
                                                      child: const Icon(
                                                        Icons.cancel,
                                                        color: Colors.white,
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              );
                                            },
                                          ),
                                  ),
                                  if (loginController.selectedUserType !=
                                      "Job Seekers")
                                    Center(
                                      child: Text(
                                        "** maximum 3 images allowed **",
                                        style: TextStyle(
                                          color: Colors.redAccent,
                                          fontSize: size * 0.019,
                                          fontWeight: FontWeight.normal,
                                        ),
                                      ),
                                    ),
                                ],
                                SizedBox(height: size * 0.03),
                                GetBuilder<LoginController>(
                                  builder: (controller) {
                                    final bool hasLogoImage =
                                        controller.logoImages.isNotEmpty ||
                                        controller.logoImage.isNotEmpty;
                                    if (!hasLogoImage) {
                                      return _fileUploadCard(
                                        title:
                                            loginController.selectedUserType ==
                                                "Job Seekers"
                                            ? "Upload Profile Image"
                                            : "Upload Logo Image",
                                        subtitle: "JPG or PNG • 1 image",
                                        onTap: () => pickSingleImage1(),
                                      );
                                    }
                                    return SizedBox(
                                      height: size * 0.35,
                                      child: controller.logoImages.isNotEmpty
                                          ? _buildSingleImageWidget1(
                                              file: controller.logoImages.first,
                                            )
                                          : _buildSingleImageWidget1(
                                              url: controller.logoImage.first,
                                            ),
                                    );
                                  },
                                ),
                                SizedBox(height: size * 0.06),

                                SizedBox(
                                  width: double.infinity,
                                  height: 54,
                                  child: Container(
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(14),
                                      color: AppColors.primary,
                                    ),
                                    child: GetBuilder<LoginController>(
                                      builder: (controller) {
                                        return ElevatedButton(
                                          onPressed: controller.isLoading
                                              ? null
                                              : () async {
                                                  if (_formKeyRegister
                                                      .currentState!
                                                      .validate()) {
                                                    final position =
                                                        await LocationService.getCurrentLocation();
                                                    if (position == null) {
                                                      return;
                                                    }
                                                    debugPrint(
                                                      'User location: Lat ${position.latitude}, Lng ${position.longitude}',
                                                    );
                                                    print(
                                                      "FULL NAME = ${loginController.fullNameController.text}",
                                                    );
                                                    print(
                                                      "MOBILE = ${loginController.mobileController.text}",
                                                    );
                                                    print(
                                                      "EMAIL = ${loginController.emailController.text}",
                                                    );
                                                    print(
                                                      "STATE = ${loginController.selectedState.toString()}",
                                                    );
                                                    print(
                                                      "DISTRICT = ${loginController.selectedDistrict.toString()}",
                                                    );
                                                    print(
                                                      "CITY = ${loginController.selectedTaluka.toString()}",
                                                    );
                                                    print(
                                                      "PINCODE = ${loginController.selectedVillage.toString()}",
                                                    );
                                                    print(
                                                      "LAB NAME = ${loginController.typeNameController.text}",
                                                    );
                                                    print(
                                                      "IMAGES = ${loginController.images}",
                                                    );
                                                    print(
                                                      'logo${loginController.logoImages}',
                                                    );
                                                    print(
                                                      "CERTIFICATES = ${loginController.certificates}",
                                                    );
                                                    print(
                                                      'dob ${loginController.dobController}',
                                                    );
                                                    if (loginController
                                                            .selectedUserType ==
                                                        null) {
                                                      showCustomToast(
                                                        context,
                                                        "Please Select usertype",
                                                      );
                                                    }
                                                    if (loginController
                                                            .selectedState ==
                                                        null) {
                                                      showCustomToast(
                                                        context,
                                                        "Please  Select State",
                                                      );
                                                    }
                                                    if (loginController
                                                            .selectedDistrict ==
                                                        null) {
                                                      showCustomToast(
                                                        context,
                                                        "Please Select District",
                                                      );
                                                    }
                                                    if (loginController
                                                            .selectedTaluka ==
                                                        null) {
                                                      showCustomToast(
                                                        context,
                                                        "Please Select Taluka",
                                                      );
                                                    }
                                                    if (loginController
                                                            .selectedVillage ==
                                                        null) {
                                                      showCustomToast(
                                                        context,
                                                        "Please Select Village",
                                                      );
                                                    }
                                                    if ((loginController
                                                                .selectedUserType ==
                                                            'Dental Consultant'
                                                        // loginController
                                                        //         .selectedUserType ==
                                                        //     'Dental Lab'
                                                        ) &&
                                                        loginController
                                                                .selectedAvailableLocations
                                                                .length <
                                                            2) {
                                                      showCustomToast(
                                                        context,
                                                        "Please add at least 2 available locations",
                                                      );
                                                      return;
                                                    }
                                                    Future<List<Uint8List>>
                                                    convertFilesToBytes(
                                                      List<File> files,
                                                    ) async {
                                                      return await Future.wait(
                                                        files.map(
                                                          (file) => file
                                                              .readAsBytes(),
                                                        ),
                                                      );
                                                    }

                                                    final imageBytes =
                                                        loginController
                                                                .selectedUserType ==
                                                            "Job Seekers"
                                                        ? await convertFilesToBytes(
                                                            controller
                                                                .logoImages,
                                                          )
                                                        : await convertFilesToBytes(
                                                            loginController
                                                                .images,
                                                          );

                                                    final logoBytes =
                                                        loginController
                                                                .selectedUserType !=
                                                            "Job Seekers"
                                                        ? await convertFilesToBytes(
                                                            controller
                                                                .logoImages,
                                                          )
                                                        : [];
                                                    final certBytes =
                                                        await convertFilesToBytes(
                                                          loginController
                                                              .certificates,
                                                        );
                                                    // final userType1 =
                                                    //     loginController
                                                    //         .selectedUserType ??
                                                    //     "";
                                                    // print(
                                                    //   'curreNT USER${userType1}',
                                                    // );
                                                    final prefs =
                                                        await SharedPreferences.getInstance();
                                                    await prefs.remove(
                                                      professionalKeyStorage,
                                                    );
                                                    await prefs.remove(
                                                      professionalTypeStorage,
                                                    );
                                                    //print('usertype${loginController.selectedUserType} married${loginController.selectedMartialStatus!}');
                                                    final confirmed =
                                                        await _showConfirmDetailsDialog();
                                                    if (!confirmed) return;
                                                    await loginController.registerUser(
                                                      userId: "0",
                                                      userType: Api.userInfo
                                                          .read('userType'),
                                                      //userType1,
                                                      fullName: loginController
                                                          .fullNameController
                                                          .text,
                                                      dob: loginController
                                                          .dobController
                                                          .text,
                                                      mobile: loginController
                                                          .mobileController
                                                          .text,
                                                      email: loginController
                                                          .emailController
                                                          .text,
                                                      confirmPassword:
                                                          loginController
                                                              .confirmPasswordController
                                                              .text,
                                                      addressLine1:
                                                          loginController
                                                              .addressLine1Controller
                                                              .text ??
                                                          '',
                                                      addressLine2:
                                                          loginController
                                                              .addressLine2Controller
                                                              .text ??
                                                          '',
                                                      taluk:
                                                          loginController
                                                              .selectedState ??
                                                          '',
                                                      district:
                                                          loginController
                                                              .selectedDistrict ??
                                                          '',
                                                      city:
                                                          loginController
                                                              .selectedTaluka ??
                                                          '',
                                                      area:
                                                          loginController
                                                              .selectedVillage ??
                                                          '',
                                                      pinCode: loginController
                                                          .pinCodeController
                                                          .text,
                                                      typeName:
                                                          loginController
                                                              .typeNameController
                                                              .text ??
                                                          "",
                                                      //image: loginController.selectedUserType=="Job Seekers"?controller.logoImages ?? []:loginController.images ?? [],
                                                      image:
                                                          loginController
                                                                  .selectedUserType ==
                                                              "Job Seekers"
                                                          ? logoBytes ?? []
                                                          : imageBytes ?? [],
                                                      certificate: certBytes,
                                                      //loginController.certificates ?? [],
                                                      // location: loginController.locationController.text,
                                                      // website: loginController.websiteController.text,
                                                      description:
                                                          loginController
                                                              .descriptionController
                                                              .text ??
                                                          "N/A",
                                                      //logoImage: loginController.selectedUserType!="Job Seekers"?controller.logoImages ?? []:[],
                                                      logoImage:
                                                          loginController
                                                                  .selectedUserType !=
                                                              "Job Seekers"
                                                          ? logoBytes ?? []
                                                          : [],
                                                      latitude:
                                                          loginController
                                                              .latitude
                                                              .toString() ??
                                                          "",
                                                      longitude:
                                                          loginController
                                                              .longitude
                                                              .toString() ??
                                                          "",
                                                      jobCategory: loginController
                                                          .selectedCategories,
                                                      isAdmin: "false",
                                                      details: {
                                                        "gender":
                                                            loginController
                                                                .selectedGender ??
                                                            "",
                                                        if (loginController
                                                                    .selectedUserType ==
                                                                'Dental Clinic' ||
                                                            loginController
                                                                    .selectedUserType ==
                                                                'Dental Consultant') ...{
                                                          "course":
                                                              loginController
                                                                  .selectedCourse ??
                                                              "",
                                                          "otherCourse":
                                                              loginController
                                                                  .otherCourseController
                                                                  .text,
                                                          "registrationNumber":
                                                              loginController
                                                                  .registrationNumberController
                                                                  .text,
                                                        },
                                                        if (loginController
                                                                    .selectedUserType ==
                                                                'Dental Consultant' ||
                                                            loginController
                                                                    .selectedUserType ==
                                                                'Dental Lab') ...{
                                                          "availableTiming":
                                                              loginController
                                                                  .buildAvailableTimingPayload(),
                                                          "availableLocations":
                                                              loginController
                                                                  .selectedAvailableLocations,
                                                          "degreeName":
                                                              loginController
                                                                  .selectedDegree ??
                                                              "",
                                                          "otherDegree":
                                                              loginController
                                                                  .otherDegreeController
                                                                  .text,
                                                        },
                                                      },
                                                      context: context,
                                                    );
                                                  }
                                                },
                                          style: ElevatedButton.styleFrom(
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(14),
                                            ),
                                            backgroundColor:
                                                AppColors.transparent,
                                          ),
                                          child: controller.isLoading
                                              ? const SizedBox(
                                                  height: 22,
                                                  width: 22,
                                                  child:
                                                      CircularProgressIndicator(
                                                        strokeWidth: 2,
                                                        color: Colors.white,
                                                      ),
                                                )
                                              : Row(
                                                  mainAxisAlignment:
                                                      MainAxisAlignment.center,
                                                  children: [
                                                    Text(
                                                      "Register",
                                                      style: AppTextStyles.body(
                                                        context,
                                                        color: AppColors.white,
                                                        fontWeight:
                                                            FontWeight.bold,
                                                      ),
                                                    ),
                                                    const SizedBox(width: 8),
                                                    const Icon(
                                                      Icons
                                                          .arrow_forward_rounded,
                                                      color: AppColors.white,
                                                      size: 18,
                                                    ),
                                                  ],
                                                ),
                                        );
                                      },
                                    ),
                                  ),
                                ),
                                SizedBox(height: size * 0.03),

                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Expanded(
                                      child: Divider(
                                        color: AppColors.primaryLight2,
                                        thickness: 1,
                                      ),
                                    ),
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                      ),
                                      child: Text(
                                        "Your information is safe with us",
                                        textAlign: TextAlign.center,
                                        style: AppTextStyles.caption(
                                          context,
                                          color: AppColors.grey,
                                        ),
                                      ),
                                    ),
                                    Expanded(
                                      child: Divider(
                                        color: AppColors.primaryLight2,
                                        thickness: 1,
                                      ),
                                    ),
                                  ],
                                ),
                                SizedBox(height: size * 0.03),

                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      "Already have an account? ",
                                      style: AppTextStyles.caption(
                                        context,
                                        color: Colors.black54,
                                      ),
                                    ),
                                    GestureDetector(
                                      onTap: () {
                                        Get.toNamed('/loginPage');
                                      },
                                      child: Text(
                                        "Sign in here",
                                        style: AppTextStyles.caption(
                                          context,
                                          color: AppColors.black,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),

                                Center(
                                  child: TextButton(
                                    onPressed: () {
                                      Get.toNamed('/patientDashboard');
                                    },
                                    child: Text(
                                      "Back To Home",
                                      style: AppTextStyles.body(
                                        context,
                                        color: AppColors.primary,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 60),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}
