import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:locate_your_dentist/api/api.dart';
import 'package:locate_your_dentist/common_widgets/common_textfield.dart';
import 'package:locate_your_dentist/common_widgets/common_textstyles.dart';
import 'package:locate_your_dentist/common_widgets/custom_toast.dart';
import 'package:locate_your_dentist/common_widgets/common-alertdialog.dart';
import 'package:locate_your_dentist/modules/auth/login_screen/login_controller.dart';
import 'package:get/get.dart';
import 'package:animated_custom_dropdown/custom_dropdown.dart';
import 'package:locate_your_dentist/modules/auth/login_screen/service_locations.dart';
import 'package:locate_your_dentist/modules/dashboard/jobController.dart';
import 'package:locate_your_dentist/modules/plans/plan_controller.dart';
import 'package:locate_your_dentist/web_modules/common/common_side_bar.dart';
import '../../common_widgets/color_code.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'package:geocoding/geocoding.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:flutter/foundation.dart' show kIsWeb, Uint8List;
import 'dart:io' show File;
import '../../main.dart';

class RegisterWebPage extends StatefulWidget {
  const RegisterWebPage({super.key});
  @override
  State<RegisterWebPage> createState() => _RegisterWebPageState();
}

class _RegisterWebPageState extends State<RegisterWebPage> {
  final GlobalKey<ScaffoldState> _scaffoldKeyRegister =
      GlobalKey<ScaffoldState>();
  int currentStep = 0;
  bool _isSubmittingRegistration = false;
  String? _selectedUserTypeKey;
  final ImagePicker _picker = ImagePicker();
  final _formKeyRegisterWeb = GlobalKey<FormState>();
  final loginController = Get.put(LoginController());
  final jobController = Get.put(JobController());
  String? branchId;
  final planController = Get.put(PlanController());
  late QuillController _controller;
  final FocusNode _focusNode = FocusNode();
  final ScrollController _scrollController = ScrollController();
  final List<Map<String, String>> allItems = [
    {"key": "Admin", "value": "admin"},
    {"key": "Super Admin", "value": "superAdmin"},
    {"key": "Dentist", "value": "Dental Clinic"},
    {"key": "Dental Lab", "value": "Dental Lab"},
    {"key": "Dental Shop", "value": "Dental Shop"},
    {"key": "Dental Mechanic", "value": "Dental Mechanic"},
    {"key": "Dental jobSeekers", "value": "Job Seekers"},
    {"key": "Dental Professionals", "value": "Dental Consultant"},
  ];
  List<Map<String, String>> get filteredItems {
    final userType = Api.userInfo.read('userType');

    if (userType == "superAdmin") {
      return allItems;
    } else if (userType == "admin") {
      return allItems.where((e) => e["key"] != "Super Admin").toList();
    } else {
      return allItems
          .where((e) => e["key"] != "Admin" && e["key"] != "Super Admin")
          .toList();
    }
  }

  final int maxFiles = 3;
  bool isPicking = false;
  @override
  void initState() {
    super.initState();
    _controller = QuillController.basic();
    loginController.pinCodeController.addListener(_onPinCodeChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _refresh();
    });
  }

  @override
  void dispose() {
    loginController.pinCodeController.removeListener(_onPinCodeChanged);
    _focusNode.dispose();
    _scrollController.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _onPinCodeChanged() {
    if (loginController.pinCodeController.text.trim().length == 6) {
      _fetchLatLngFromAddress();
    }
  }

  Future<void> _fetchLatLngFromAddress() async {
    final state = loginController.selectedState ?? '';
    final district = loginController.selectedDistrict ?? '';
    final pincode = loginController.pinCodeController.text.trim();
    if (state.isEmpty && district.isEmpty && pincode.length != 6) return;

    final location = await loginController.getLatLng(
      state: state,
      district: district,
      taluka: loginController.selectedTaluka ?? '',
      area: loginController.selectedVillage ?? '',
      pincode: pincode,
    );
    if (location != null) {
      loginController.latitude = location['latitude'];
      loginController.longitude = location['longitude'];
      loginController.update();
    }
  }

  Future<void> setProfileData(user) async {
    loginController.selectedState = user.address?.state ?? "";
    loginController.selectedDistrict = user.address?.district ?? "";
    loginController.selectedTaluka = user.address?.city ?? "";
    loginController.selectedVillage = user.address?.area ?? "";

    await loginController.fetchStates();

    if (loginController.selectedState!.isNotEmpty) {
      await loginController.fetchDistricts(loginController.selectedState!);
    }
    if (loginController.selectedDistrict!.isNotEmpty) {
      await loginController.fetchTalukas([loginController.selectedDistrict!]);
    }
    if (loginController.selectedTaluka!.isNotEmpty) {
      await loginController.fetchVillages([loginController.selectedTaluka!]);
    }

    loginController.update();
  }

  Map<String, int> getPlanLimits() {
    if (loginController.userData.isEmpty) {
      loginController.maxFilesImage = 2;
      loginController.maxFilesVideo = 1;
      loginController.filesImageSize = 0;
      loginController.filesVideoSize = 0;
      loginController.update();
      return {};
    }

    final userData = loginController.userData.first;

    final planDetails = userData.details["plan"]?["basePlan"]?["details"];

    loginController.maxFilesImage =
        int.tryParse(planDetails?["imageCount"]?.toString() ?? "2") ?? 2;

    loginController.maxFilesVideo =
        int.tryParse(planDetails?["videoCount"]?.toString() ?? "1") ?? 1;

    loginController.filesImageSize =
        int.tryParse(planDetails?["imageSize"]?.toString() ?? "0") ?? 0;

    loginController.filesVideoSize =
        int.tryParse(planDetails?["videoSize"]?.toString() ?? "0") ?? 0;

    loginController.update();

    print('Max Images: ${loginController.maxFilesImage}');
    print('Max Videos: ${loginController.maxFilesVideo}');

    return {};
  }

  Future<void> _refresh() async {
    final isNewRegistration =
        Api.userInfo.read('token') == null || Get.arguments?['userId'] == "0";
    // Editing an existing profile already has an address on file and
    // geocodes it from the typed fields (_fetchLatLngFromAddress) — asking
    // for a fresh GPS fix here only risks a permission/location error
    // dialog with nothing useful to show for it. Only prompt for current
    // location on a brand-new registration, where there's no address yet.
    if (isNewRegistration) {
      await getLocation();
    }
    loadJobDescription(loginController.descriptionData);
    await loginController.fetchStates();
    if (loginController.userData.isNotEmpty) {
      await setProfileData(loginController.userData.first);
      getPlanLimits();
      if (Api.userInfo.read('token') == null) {
        loginController.clearProfileData();
      }
      _syncSelectedUserTypeKey();
    }
    await jobController.getJobCategoryLists("", context);
    setState(() {
      branchId = Get.arguments?['branchId'] ?? "";
    });
    print('userid is${Get.arguments?['userId']}ss');
    if (Get.arguments?['userId'] == "0") loginController.clearProfileData();
  }

  void _syncSelectedUserTypeKey() {
    final currentValue = loginController.selectedUserType;
    if (currentValue == null || currentValue.isEmpty) return;
    final match = filteredItems.where((e) => e["value"] == currentValue);
    if (match.isNotEmpty) {
      _selectedUserTypeKey = match.first["key"];
    }
  }

  Future<void> getLocation() async {
    const AndroidInitializationSettings androidInit =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const DarwinInitializationSettings darwinInit =
        DarwinInitializationSettings(
          requestAlertPermission: true,
          requestBadgePermission: true,
          requestSoundPermission: true,
        );
    const InitializationSettings initSettings = InitializationSettings(
      android: androidInit,
      iOS: darwinInit,
      macOS: darwinInit,
    );
    await flutterLocalNotificationsPlugin.initialize(settings: initSettings);
    final position = await LocationService.getCurrentLocationWithPrompt(
      context,
    );
    if (position != null) {
      loginController.latitude = position.latitude;
      loginController.longitude = position.longitude;
      final address = await getAddressFromLatLng(
        position.latitude,
        position.longitude,
      );
      planController.currentLocation = address;
      planController.update();
      loginController.update();
    }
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

  void loadJobDescription(dynamic data) {
    try {
      List<Map<String, dynamic>> delta = [
        {"insert": "\n"},
      ];
      if (data != null && data.toString().trim().isNotEmpty) {
        if (data is String) {
          delta = List<Map<String, dynamic>>.from(jsonDecode(data.trim()));
        } else if (data is List) {
          delta = List<Map<String, dynamic>>.from(data);
        }
      }
      _controller.document = Document.fromJson(delta);
      if (mounted) setState(() {});
    } catch (e) {
      _controller.document = Document.fromJson([
        {"insert": "\n"},
      ]);
      if (mounted) setState(() {});
    }
  }

  Future<void> pickLogo() async {
    final XFile? image = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 80,
    );
    if (image == null) return;
    loginController.logoImages1.clear();
    if (kIsWeb) {
      loginController.logoImages1.add(
        AppImage2(bytes: await image.readAsBytes()),
      );
    } else {
      loginController.logoImages1.add(AppImage2(file: File(image.path)));
    }
    loginController.update();
  }

  Future<void> pickCertificates() async {
    if (isPicking) return;
    isPicking = true;
    final remaining = maxFiles - loginController.certificates1.length;
    if (remaining <= 0) {
      Get.snackbar("Error", "Maximum $maxFiles files allowed");
      isPicking = false;
      return;
    }
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'jpg', 'png', 'jpeg'],
        allowMultiple: true,
        withData: true,
      );
      if (result != null && result.files.isNotEmpty) {
        for (final file in result.files.take(remaining)) {
          if (kIsWeb) {
            loginController.certificates1.add(
              AppImage2(bytes: file.bytes, name: file.name),
            );
          } else if (file.path != null) {
            loginController.certificates1.add(
              AppImage2(file: File(file.path!)),
            );
          }
        }
        loginController.update();
      }
    } finally {
      isPicking = false;
    }
  }

  Future<void> pickMedia(String source) async {
    final isVideo = source == "video";

    if (kIsWeb) {
      final result = await FilePicker.platform.pickFiles(
        type: isVideo ? FileType.video : FileType.image,
        withData: true,
        withReadStream: true,
      );
      if (result == null || result.files.isEmpty) return;
      final file = result.files.first;
      Uint8List? bytes = file.bytes;
      if (bytes == null && file.readStream != null) {
        final chunks = <int>[];
        await for (final chunk in file.readStream!) {
          chunks.addAll(chunk);
        }
        bytes = Uint8List.fromList(chunks);
      }
      if (bytes == null) {
        Get.snackbar("Error", "Could not read file. Try a smaller file.");
        return;
      }
      loginController.images1.add(AppImage2(bytes: bytes, isVideo: isVideo));
    } else {
      XFile? pickedFile = isVideo
          ? await _picker.pickVideo(source: ImageSource.gallery)
          : await _picker.pickImage(
              source: ImageSource.gallery,
              imageQuality: 80,
            );
      if (pickedFile == null) return;
      loginController.images1.add(
        AppImage2(file: File(pickedFile.path), isVideo: isVideo),
      );
    }
    loginController.update();
  }

  List<Step> getSteps(bool isMobile) {
    return [
      Step(
        title: Text(isMobile ? "" : "Personal"),
        content: _step1(isMobile),
        isActive: currentStep >= 0,
      ),
      Step(
        title: Text(isMobile ? "" : "Professional"),
        content: _step2(isMobile),
        isActive: currentStep >= 1,
      ),
      Step(
        title: Text(isMobile ? "" : "Uploads"),
        content: _step3(),
        isActive: currentStep >= 2,
      ),
      if (loginController.selectedUserType == 'Job Seekers')
        Step(
          title: Text(isMobile ? "" : "Education"),
          content: _step4(),
          isActive: currentStep >= 3,
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final double width = MediaQuery.of(context).size.width;
    final bool isDesktop = width >= 1100;
    final bool isMobile = width < 700;
    final bool isLoggedIn = Api.userInfo.read('token') != null;
    return Scaffold(
      key: _scaffoldKeyRegister,
      backgroundColor: AppColors.scaffoldBg,
      drawer: (isLoggedIn && !isDesktop)
          ? const Drawer(width: 250, child: AdminSideBar())
          : null,
      body: Row(
        children: [
          if (isLoggedIn && isDesktop) const AdminSideBar(),
          Expanded(
            child: Form(
              key: _formKeyRegisterWeb,
              child: Stack(
                children: [
                  SingleChildScrollView(
                    child: Center(
                      child: Padding(
                        padding: EdgeInsets.only(
                          left: isMobile ? 10 : 35,
                          right: isMobile ? 10 : 35,
                          top: (isLoggedIn && !isDesktop)
                              ? 56
                              : (isMobile ? 10 : 35),
                          bottom: isMobile ? 10 : 35,
                        ),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 1200),
                          child: Container(
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(20),
                              boxShadow: const [
                                BoxShadow(
                                  color: Colors.black12,
                                  blurRadius: 6,
                                  offset: Offset(0, 3),
                                ),
                              ],
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const SizedBox(height: 20),
                                Padding(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: isMobile ? 12.0 : 0,
                                  ),
                                  child: Text(
                                    loginController
                                            .fullNameController
                                            .text
                                            .isNotEmpty
                                        ? "Edit Details"
                                        : "Register New User",
                                    style: AppTextStyles.body(
                                      context,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.black,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                if (loginController
                                    .fullNameController
                                    .text
                                    .isEmpty)
                                  Padding(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: isMobile ? 12.0 : 0,
                                    ),
                                    child: Text(
                                      "Fill in the details to create a new account",
                                      style: AppTextStyles.caption(
                                        context,
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.grey,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                  ),
                                Theme(
                                  data: Theme.of(context).copyWith(
                                    colorScheme: const ColorScheme.light(
                                      primary: AppColors.primary,
                                    ),
                                  ),
                                  child: Stepper(
                                    key: ValueKey(
                                      loginController.selectedUserType,
                                    ),
                                    type: StepperType.vertical,
                                    physics:
                                        const NeverScrollableScrollPhysics(),
                                    steps: getSteps(isMobile),
                                    currentStep: currentStep,
                                    onStepContinue: () async {
                                      int lastStep =
                                          loginController.selectedUserType ==
                                              'Job Seekers'
                                          ? 3
                                          : 2;
                                      if (currentStep == lastStep) {
                                        if (_formKeyRegisterWeb.currentState!
                                            .validate()) {
                                          await _handleRegistration();
                                        } else {
                                          final missing =
                                              _missingRequiredFields();
                                          if (missing.isNotEmpty) {
                                            showMissingFieldsDialog(
                                              context,
                                              missing,
                                            );
                                          } else {
                                            // Every field is filled in, but a
                                            // format validator on an earlier
                                            // (now-collapsed) step failed -
                                            // e.g. password missing a special
                                            // character, mismatched confirm
                                            // password, or an invalid mobile
                                            // number. _missingRequiredFields()
                                            // can't see that, so without this
                                            // the user just sees nothing
                                            // happen when they press Submit.
                                            setState(() => currentStep = 0);
                                            showCustomToast(
                                              context,
                                              "Please review the highlighted fields - one of them doesn't match the required format.",
                                            );
                                          }
                                        }
                                      } else {
                                        setState(() => currentStep++);
                                      }
                                    },
                                    onStepCancel: () {
                                      if (currentStep > 0) {
                                        setState(() => currentStep--);
                                      }
                                    },
                                    controlsBuilder: (context, details) {
                                      return Padding(
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 20,
                                        ),
                                        child: Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            if (currentStep != 0)
                                              OutlinedButton(
                                                onPressed: details.onStepCancel,
                                                child: const Text("Back"),
                                              ),
                                            const SizedBox(width: 20),
                                            // ElevatedButton(
                                            //   onPressed: details.onStepContinue,
                                            //   style: ElevatedButton.styleFrom(
                                            //     backgroundColor: AppColors.primary,
                                            //     foregroundColor: Colors.white,
                                            //   ),
                                            //   child: Text(
                                            //     currentStep == (loginController.selectedUserType == 'Job Seekers' ? 3 : 2)
                                            //         ? "Submit"
                                            //         : "Next",
                                            //   ),
                                            // ),
                                            ElevatedButton(
                                              onPressed:
                                                  loginController
                                                      .isLoadingRegister
                                                  ? null
                                                  : details.onStepContinue,
                                              style: ElevatedButton.styleFrom(
                                                backgroundColor:
                                                    AppColors.primary,
                                                foregroundColor: Colors.white,
                                              ),
                                              child:
                                                  loginController
                                                      .isLoadingRegister
                                                  ? const SizedBox(
                                                      height: 20,
                                                      width: 20,
                                                      child:
                                                          CircularProgressIndicator(
                                                            strokeWidth: 2,
                                                            color: Colors.white,
                                                          ),
                                                    )
                                                  : Text(
                                                      currentStep ==
                                                              (loginController
                                                                          .selectedUserType ==
                                                                      'Job Seekers'
                                                                  ? 3
                                                                  : 2)
                                                          ? "Submit"
                                                          : "Next",
                                                    ),
                                            ),
                                          ],
                                        ),
                                      );
                                    },
                                  ),
                                ),
                                const SizedBox(height: 10),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (isLoggedIn && !isDesktop)
                    Positioned(
                      top: 10,
                      left: 10,
                      child: IconButton(
                        icon: Icon(Icons.menu, color: AppColors.black),
                        onPressed: () =>
                            _scaffoldKeyRegister.currentState?.openDrawer(),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<String> _missingRequiredFields() {
    final missing = <String>[];
    final isNewRegistration =
        Api.userInfo.read('token') == null || Get.arguments?['userId'] == "0";

    if (loginController.fullNameController.text.trim().isEmpty) {
      missing.add("Full Name");
    }
    if (loginController.dobController.text.trim().isEmpty) missing.add("DOB");
    if (loginController.emailController.text.trim().isEmpty) {
      missing.add("Email");
    }
    if (loginController.mobileController.text.trim().isEmpty) {
      missing.add("Mobile");
    }
    if (isNewRegistration) {
      if (loginController.passwordController.text.trim().isEmpty) {
        missing.add("Password");
      }
      if (loginController.confirmPasswordController.text.trim().isEmpty) {
        missing.add("Confirm Password");
      }
    }
    if ((loginController.selectedUserType ?? '').isEmpty) {
      missing.add("User Type");
    }
    if (loginController.addressLine1Controller.text.trim().isEmpty) {
      missing.add("Address Line 1");
    }
    if (loginController.addressLine2Controller.text.trim().isEmpty) {
      missing.add("Address Line 2");
    }
    if ((loginController.selectedState ?? '').isEmpty) missing.add("State");
    if ((loginController.selectedDistrict ?? '').isEmpty) {
      missing.add("District");
    }
    if ((loginController.selectedTaluka ?? '').isEmpty) {
      missing.add("Taluka/Town");
    }
    if ((loginController.selectedVillage ?? '').isEmpty) missing.add("Area");
    if (loginController.pinCodeController.text.trim().isEmpty) {
      missing.add("Pin Code");
    }

    return missing;
  }

  Future<void> _handleRegistration() async {
    if (_isSubmittingRegistration) return;
    _isSubmittingRegistration = true;
    try {
      await _submitRegistration();
    } finally {
      _isSubmittingRegistration = false;
    }
  }

  Future<void> _submitRegistration() async {
    if ((loginController.selectedUserType ?? '').isEmpty) {
      showCustomToast(context, "Please select a user type before submitting");
      setState(() => currentStep = 0);
      return;
    }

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

    final confirmed = await showConfirmRegistrationDialog(context, details);
    if (!confirmed) return;

    // final imageBytes = await _convertAppImages(loginController.editImages);
    final imageBytes = await _convertAppImage2s(loginController.images1);
    final logoBytes = await _convertAppImage2s(loginController.logoImages1);
    final certBytes = await _convertAppImage2s(loginController.certificates1);

    final oldImageUrls = loginController.images1
        .where((e) => e.url != null && e.bytes == null && e.file == null)
        .map((e) => e.url!)
        .toList();
    final oldCertUrls = loginController.certificates1
        .where((e) => e.url != null && e.bytes == null && e.file == null)
        .map((e) => e.url!)
        .toList();
    if (loginController.latitude == null || loginController.longitude == null) {
      final location = await loginController.getLatLng(
        state: loginController.selectedState ?? '',
        district: loginController.selectedDistrict ?? '',
        taluka: loginController.selectedTaluka ?? '',
        area: loginController.selectedVillage ?? '',
        pincode: loginController.pinCodeController.text,
      );

      print(location);
      if (location != null) {
        loginController.latitude = location['latitude'];
        loginController.longitude = location['longitude'];
        print('lat${loginController.latitude}');
      }
    }
    await loginController.registerUser(
      userId:
          (Api.userInfo.read('token') == null ||
              Get.arguments?['userId'] == "0" ||
              Get.arguments?['branchId'] == "0")
          ? "0"
          : (loginController.userData.isNotEmpty
                ? loginController.userData.first.userId ?? ""
                : ""),
      userType: loginController.selectedUserType!,
      fullName: loginController.fullNameController.text,
      dob: loginController.dobController.text,
      mobile: loginController.mobileController.text,
      email: loginController.emailController.text,
      confirmPassword: loginController.confirmPasswordController.text,
      addressLine1: loginController.addressLine1Controller.text ?? '',
      addressLine2: loginController.addressLine2Controller.text ?? '',
      taluk: loginController.selectedState ?? '',
      district: loginController.selectedDistrict ?? '',
      city: loginController.selectedTaluka ?? '',
      area: loginController.selectedVillage ?? '',
      pinCode: loginController.pinCodeController.text,
      typeName: loginController.typeNameController.text,
      image: imageBytes,
      logoImage: logoBytes,
      certificate: certBytes,
      oldImageUrl: oldImageUrls,
      oldCertificatesUrl: oldCertUrls,
      location: loginController.locationController.text,
      website: loginController.websiteController.text,
      description: jsonEncode(_controller.document.toDelta().toJson()),
      adminId: Get.arguments?['branchId'] == "0"
          ? Api.userInfo.read('userId')
          : loginController.selectUserId,
      isAdmin: Get.arguments?['branchId'] == "0" ? "true" : "false",
      latitude: loginController.latitude?.toString() ?? "",
      longitude: loginController.longitude?.toString() ?? "",
      jobCategory: loginController.selectedUserType == 'Job Seekers'
          ? (loginController.selectedCategories ?? [])
          : [],
      details: {
        "gender": loginController.selectedGender ?? "",
        if (loginController.selectedUserType == 'Dental Clinic' ||
            loginController.selectedUserType == 'Dental Consultant') ...{
          "course": loginController.selectedCourse ?? "",
          "otherCourse": loginController.otherCourseController.text,
          "registrationNumber":
              loginController.registrationNumberController.text,
        },
        if (loginController.selectedUserType == 'Dental Consultant' ||
            loginController.selectedUserType == 'Dental Lab') ...{
          "availableTiming": loginController.buildAvailableTimingPayload(),
          "availableLocations": loginController.selectedAvailableLocations,
          "degreeName": loginController.selectedDegree ?? "",
          "otherDegree": loginController.otherDegreeController.text,
        },
      },
      context: context,
    );
  }

  Future<List<Uint8List>> _convertAppImage2s(List<AppImage2> images) async {
    List<Uint8List> res = [];
    for (var img in images) {
      if (kIsWeb && img.bytes != null) {
        res.add(img.bytes!);
      } else if (img.file != null)
        res.add(await img.file!.readAsBytes());
    }
    return res;
  }

  Widget _responsiveRow(bool isMobile, Widget first, Widget second) {
    if (isMobile) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [first, const SizedBox(height: 15), second],
      );
    }
    return Row(
      children: [
        Expanded(child: first),
        const SizedBox(width: 15),
        Expanded(child: second),
      ],
    );
  }

  Widget _step1(bool isMobile) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _responsiveRow(
          isMobile,
          CustomTextField(
            hint: "Full Name",
            controller: loginController.fullNameController,
          ),
          CustomTextField(
            hint: "DOB",
            controller: loginController.dobController,
            readOnly: true,
            onTap: () async {
              DateTime? p = await showDatePicker(
                context: context,
                initialDate: DateTime(2000),
                firstDate: DateTime(1900),
                lastDate: DateTime.now(),
              );
              if (p != null) {
                loginController.dobController.text =
                    "${p.day}-${p.month}-${p.year}";
              }
            },
          ),
        ),
        const SizedBox(height: 15),
        Row(
          children: [
            Text(
              "Gender",
              style: AppTextStyles.caption(
                context,
                fontWeight: FontWeight.bold,
              ),
            ),
            ...loginController.genderList.map(
              (gender) => Expanded(
                child: RadioListTile<String>(
                  value: gender,
                  groupValue: loginController.selectedGender,
                  activeColor: AppColors.primary,
                  contentPadding: EdgeInsets.zero,
                  title: Text(gender, style: AppTextStyles.caption(context)),
                  onChanged: (val) {
                    setState(() {
                      loginController.selectedGender = val;
                    });
                  },
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 15),
        if (branchId != "0")
          _responsiveRow(
            isMobile,
            CustomTextField(
              hint: "Email",
              controller: loginController.emailController,
            ),
            CustomTextField(
              hint: "Mobile",
              controller: loginController.mobileController,
              maxLength: 10,
              keyboardType: TextInputType.number,
            ),
          )
        else
          CustomTextField(
            hint: "Mobile",
            controller: loginController.mobileController,
            maxLength: 10,
            keyboardType: TextInputType.number,
          ),
        if (Api.userInfo.read('token') == null) ...[
          const SizedBox(height: 15),
          _responsiveRow(
            isMobile,
            CustomTextField(
              hint: "Password",
              controller: loginController.passwordController,
              isPassword: true,
            ),
            CustomTextField(
              hint: "Confirm Password",
              controller: loginController.confirmPasswordController,
              isPassword: true,
            ),
          ),
        ],
        const SizedBox(height: 15),
        if (Api.userInfo.read('userType') != null)
          _responsiveRow(
            isMobile,
            CustomTextField(
              hint: "Google map Link",
              icon: Icons.location_on,
              controller: loginController.locationController,
              validator: (value) => null,
              // fillColor: AppColors.white,
              // borderColor: AppColors.grey,
            ),
            // const SizedBox(height: 15),
            Column(
              children: [
                CustomTextField(
                  hint: "Website Link",
                  icon: Icons.web,
                  controller: loginController.websiteController,
                  validator: (value) => null,
                  // fillColor: AppColors.white,
                  // borderColor: AppColors.grey,
                ),
                Text(
                  '**Not Mandatory **',
                  style: AppTextStyles.caption(
                    context,
                    color: Colors.redAccent,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _step2(bool isMobile) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // CustomDropdownField(
        //   hint: "User Type",
        //   items: filteredItems,
        //   selectedValue: loginController.selectedUserType,
        //   onChanged: (v) =>
        //       setState(() => loginController.selectedUserType = v),
        // ),
        CustomDropdownField(
          hint: "User Type",
          items: filteredItems.map((e) => e["key"]!).toList(),
          selectedValue: _selectedUserTypeKey,
          onChanged: (value) {
            setState(() {
              _selectedUserTypeKey = value;

              final selected = filteredItems.firstWhere(
                (e) => e["key"] == value,
              );

              loginController.selectedUserType = selected["value"]!;

              print(loginController.selectedUserType); // dentist
            });
          },
        ),
        const SizedBox(height: 15),

        if (loginController.selectedUserType != 'Job Seekers' &&
            loginController.selectedUserType != null &&
            Api.userInfo.read('token') != null)
          Padding(
            padding: const EdgeInsets.only(top: 15, bottom: 15),
            child: CustomTextField(
              hint: loginController.selectedUserType == 'Dental Shop'
                  ? "Shop Name (Optional)"
                  : "${loginController.selectedUserType?.split(' ').sublist(1).join(' ')} Name (Optional)",
              icon: Icons.store,
              controller: loginController.typeNameController,
            ),
          ),
        // const SizedBox(height: 15),
        _responsiveRow(
          isMobile,
          CustomTextField(
            hint: "Address Line 1 (House No, Street Name)",
            icon: Icons.location_on,
            controller: loginController.addressLine1Controller,
            // fillColor: AppColors.white,
            // borderColor: AppColors.grey,
          ),
          // const SizedBox(height: 15),
          CustomTextField(
            hint: "Address Line 2 (Landmark, Area, Building)",
            icon: Icons.location_on,
            controller: loginController.addressLine2Controller,
            // fillColor: AppColors.white,
            // borderColor: AppColors.grey,
          ),
        ),
        const SizedBox(height: 15),
        _responsiveRow(
          isMobile,
          _buildStateDropdown(),
          _buildDistrictDropdown(),
        ),
        const SizedBox(height: 15),
        _responsiveRow(isMobile, _buildTalukaDropdown(), _buildAreaDropdown()),
        const SizedBox(height: 15),
        CustomTextField(
          hint: "Pin Code",
          controller: loginController.pinCodeController,
          maxLength: 6,
        ),
        const SizedBox(height: 15),
        if (loginController.selectedUserType == 'Dental Consultant' ||
            loginController.selectedUserType == 'Dental Lab')
          GetBuilder<LoginController>(
            builder: (controller) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 15),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Available Timing',
                      style: AppTextStyles.caption(
                        context,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: ['Morning', 'Evening'].map((timing) {
                        final selected = controller.selectedAvailableTiming
                            .contains(timing);
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              FilterChip(
                                label: Text(timing),
                                selected: selected,
                                onSelected: (val) {
                                  if (val) {
                                    controller.selectedAvailableTiming.add(
                                      timing,
                                    );
                                  } else {
                                    controller.selectedAvailableTiming.remove(
                                      timing,
                                    );
                                    controller.timingFrom.remove(timing);
                                    controller.timingTo.remove(timing);
                                  }
                                  controller.update();
                                },
                              ),
                              if (selected) ...[
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    Expanded(
                                      child: OutlinedButton(
                                        onPressed: () => controller.pickTiming(
                                          context,
                                          timing,
                                          true,
                                        ),
                                        child: Text(
                                          controller.timingFrom[timing] != null
                                              ? controller.formatTimeOfDay(
                                                  controller.timingFrom[timing],
                                                )
                                              : "From",
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: OutlinedButton(
                                        onPressed: () => controller.pickTiming(
                                          context,
                                          timing,
                                          false,
                                        ),
                                        child: Text(
                                          controller.timingTo[timing] != null
                                              ? controller.formatTimeOfDay(
                                                  controller.timingTo[timing],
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
                    const SizedBox(height: 15),
                    Text(
                      'Available Location (max 5)',
                      style: AppTextStyles.caption(
                        context,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 10),
                    if (controller.selectedAvailableLocations.isNotEmpty)
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: controller.selectedAvailableLocations.map((
                          loc,
                        ) {
                          return Chip(
                            label: Text(loc),
                            onDeleted: () =>
                                controller.removeAvailableLocation(loc),
                          );
                        }).toList(),
                      ),
                    if (controller.selectedAvailableLocations.length < 5) ...[
                      const SizedBox(height: 10),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Expanded(
                            child: CustomTextField(
                              hint: "Add a location",
                              icon: Icons.location_on,
                              controller:
                                  loginController.availableLocationController,
                            ),
                          ),
                          IconButton(
                            icon: Icon(
                              Icons.add_circle,
                              color: AppColors.primary,
                            ),
                            onPressed: () => controller.addAvailableLocation(),
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 15),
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
                            controller.degreeList.contains(
                              controller.selectedDegree,
                            )
                            ? controller.selectedDegree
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
                          closedFillColor: Colors.grey[100],
                          expandedFillColor: Colors.white,
                          closedBorder: Border.all(
                            color: AppColors.white,
                            width: 1.5,
                          ),
                          expandedBorder: Border.all(
                            color: AppColors.primary,
                            width: 1.5,
                          ),
                        ),
                        onChanged: (val) {
                          controller.selectedDegree = val;
                          if (val != 'Other Specialities') {
                            controller.otherDegreeController.clear();
                          }
                          controller.update();
                        },
                      ),
                    ),
                    if (controller.selectedDegree == 'Other Specialities') ...[
                      const SizedBox(height: 15),
                      CustomTextField(
                        hint: "Specify Speciality",
                        icon: Icons.edit,
                        controller: controller.otherDegreeController,
                      ),
                    ],
                  ],
                ),
              );
            },
          ),
        if (loginController.selectedUserType == 'Dental Clinic' ||
            loginController.selectedUserType == 'Dental Consultant')
          GetBuilder<LoginController>(
            builder: (controller) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 15),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Course',
                      style: AppTextStyles.caption(
                        context,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Row(
                      children: controller.courseList.map((course) {
                        return Expanded(
                          child: RadioListTile<String>(
                            value: course,
                            groupValue: controller.selectedCourse,
                            activeColor: AppColors.primary,
                            contentPadding: EdgeInsets.zero,
                            title: Text(
                              course,
                              style: AppTextStyles.caption(context),
                            ),
                            onChanged: (val) {
                              controller.selectedCourse = val;
                              if (val != 'Others') {
                                controller.otherCourseController.clear();
                              }
                              controller.update();
                            },
                          ),
                        );
                      }).toList(),
                    ),
                    if (controller.selectedCourse == 'Others') ...[
                      const SizedBox(height: 15),
                      CustomTextField(
                        hint: "Specify Course",
                        icon: Icons.edit,
                        controller: controller.otherCourseController,
                      ),
                    ],
                    const SizedBox(height: 15),
                    CustomTextField(
                      hint: "Dental Council Registration Number",
                      icon: Icons.badge_outlined,
                      controller: controller.registrationNumberController,
                      validator: (value) => null,
                    ),
                  ],
                ),
              );
            },
          ),
        if (Api.userInfo.read('token') != null) _buildRichTextEditor(),
      ],
    );
  }

  Widget _buildRichTextEditor() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text("Description"),
        const SizedBox(height: 5),
        Container(
          decoration: BoxDecoration(
            border: Border.all(color: Colors.grey.shade300),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Column(
            children: [
              QuillSimpleToolbar(
                controller: _controller,
                config: const QuillSimpleToolbarConfig(
                  embedButtons: [],
                  showBackgroundColorButton: false,
                ),
              ),
              const Divider(height: 1),
              SizedBox(
                height: 300,
                child: QuillEditor(
                  controller: _controller,
                  scrollController: _scrollController,
                  focusNode: _focusNode,
                  config: const QuillEditorConfig(
                    placeholder: "Description...",
                    padding: EdgeInsets.all(10),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStateDropdown() {
    return GetBuilder<LoginController>(
      builder: (c) {
        final stateItems = c.states.map((e) => e.toString()).toList();
        return CustomDropdown<String>.search(
          hintText: "State",
          items: stateItems,
          decoration: CustomDropdownDecoration(
            closedFillColor: Colors.grey[100],
            expandedFillColor: Colors.white,
            closedBorder: Border.all(color: AppColors.white, width: 1.5),
            expandedBorder: Border.all(color: AppColors.primary, width: 1.5),
            closedBorderRadius: BorderRadius.circular(10),
            expandedBorderRadius: BorderRadius.circular(10),
            hintStyle: AppTextStyles.caption(context, color: AppColors.grey),
            headerStyle: AppTextStyles.caption(context, color: Colors.black),
            listItemStyle: AppTextStyles.caption(context, color: Colors.black),
          ),
          initialItem: stateItems.contains(c.selectedState)
              ? c.selectedState
              : null,
          onChanged: (v) {
            if (v != null) {
              c.selectedState = v;
              c.selectedDistrict = null;
              c.selectedTaluka = null;
              c.selectedVillage = null;
              c.latitude = null;
              c.longitude = null;
              c.districts.clear();
              c.talukas.clear();
              c.villages.clear();
              c.fetchDistricts(v);
              c.update();
            }
          },
        );
      },
    );
  }

  Widget _buildDistrictDropdown() {
    return GetBuilder<LoginController>(
      builder: (c) {
        final districtItems = c.districts.map((e) => e.toString()).toList();
        return CustomDropdown<String>.search(
          hintText: "District",
          items: districtItems,
          decoration: CustomDropdownDecoration(
            closedFillColor: Colors.grey[100],
            expandedFillColor: Colors.white,
            closedBorder: Border.all(color: AppColors.white, width: 1.5),
            expandedBorder: Border.all(color: AppColors.primary, width: 1.5),
            closedBorderRadius: BorderRadius.circular(10),
            expandedBorderRadius: BorderRadius.circular(10),
            hintStyle: AppTextStyles.caption(context, color: AppColors.grey),
            headerStyle: AppTextStyles.caption(context, color: Colors.black),
            listItemStyle: AppTextStyles.caption(context, color: Colors.black),
          ),
          initialItem: districtItems.contains(c.selectedDistrict)
              ? c.selectedDistrict
              : null,
          onChanged: (v) {
            if (v != null) {
              c.selectedDistrict = v;
              c.selectedTaluka = null;
              c.selectedVillage = null;
              c.latitude = null;
              c.longitude = null;
              c.talukas.clear();
              c.villages.clear();
              c.fetchTalukas([v]);
              c.update();
              _fetchLatLngFromAddress();
            }
          },
        );
      },
    );
  }

  Widget _buildTalukaDropdown() {
    return GetBuilder<LoginController>(
      builder: (c) {
        final talukaItems = c.talukas.map((e) => e.toString()).toList();
        final selectedTaluka = talukaItems.contains(c.selectedTaluka)
            ? c.selectedTaluka
            : null;
        return CustomDropdown<String>.search(
          hintText: "Taluka",
          items: talukaItems,
          initialItem: selectedTaluka,
          decoration: CustomDropdownDecoration(
            closedFillColor: Colors.grey[100],
            expandedFillColor: Colors.white,
            closedBorder: Border.all(color: AppColors.white, width: 1.5),
            expandedBorder: Border.all(color: AppColors.primary, width: 1.5),
            closedBorderRadius: BorderRadius.circular(10),
            expandedBorderRadius: BorderRadius.circular(10),
            hintStyle: AppTextStyles.caption(context, color: AppColors.grey),
            headerStyle: AppTextStyles.caption(context, color: Colors.black),
            listItemStyle: AppTextStyles.caption(context, color: Colors.black),
          ),
          onChanged: (v) {
            if (v != null) {
              c.selectedTaluka = v;
              c.villages.clear();
              c.selectedVillage = null;
              c.latitude = null;
              c.longitude = null;
              c.fetchVillages([v]);
              c.update();
              _fetchLatLngFromAddress();
            }
          },
        );
      },
    );
  }

  Widget _buildAreaDropdown() {
    return GetBuilder<LoginController>(
      builder: (c) {
        final villageItems = c.villages.map((e) => e.toString()).toList();
        final selectedVillage = villageItems.contains(c.selectedVillage)
            ? c.selectedVillage
            : null;
        return CustomDropdown<String>.search(
          hintText: "Area",
          items: villageItems,
          initialItem: selectedVillage,
          decoration: CustomDropdownDecoration(
            closedFillColor: Colors.grey[100],
            expandedFillColor: Colors.white,
            closedBorder: Border.all(color: AppColors.white, width: 1.5),
            expandedBorder: Border.all(color: AppColors.primary, width: 1.5),
            closedBorderRadius: BorderRadius.circular(10),
            expandedBorderRadius: BorderRadius.circular(10),
            hintStyle: AppTextStyles.caption(context, color: AppColors.grey),
            headerStyle: AppTextStyles.caption(context, color: Colors.black),
            listItemStyle: AppTextStyles.caption(context, color: Colors.black),
          ),
          onChanged: (v) {
            if (v != null) {
              c.selectedVillage = v;
              c.update();
              _fetchLatLngFromAddress();
            }
          },
        );
      },
    );
  }

  Widget _step3() {
    return Column(
      children: [
        Text(
          "Upload Certificate",
          style: AppTextStyles.caption(context, fontWeight: FontWeight.bold),
        ),
        Text(
          '* This field is optional. You can upload your certificate after registration.',
          style: AppTextStyles.caption(context, color: Colors.redAccent),
        ),
        const SizedBox(height: 10),
        _buildCertificatePicker(),
        const SizedBox(height: 20),
        Text(
          "Upload Image",
          style: AppTextStyles.caption(context, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 5),
        Text(
          '* This field is optional. You can upload your certificate after registration.',
          style: AppTextStyles.caption(context, color: Colors.redAccent),
        ),
        const SizedBox(height: 10),

        _buildImagePicker(),
        const SizedBox(height: 20),
        if (Api.userInfo.read('userId') != null)
          Column(
            children: [
              Text(
                "Upload Video",
                style: AppTextStyles.caption(
                  context,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 10),

              _buildVideoPicker(),
              const SizedBox(height: 20),
            ],
          ),
        Text(
          "Logo / Profile Image",
          style: AppTextStyles.caption(context, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 5),
        Text(
          '* This field is optional. You can upload your certificate after registration.',
          style: AppTextStyles.caption(context, color: Colors.redAccent),
        ),
        const SizedBox(height: 10),
        _buildLogoPicker(),
      ],
    );
  }

  Widget _buildCertificatePicker() {
    return GetBuilder<LoginController>(
      builder: (c) {
        return Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            ...c.certificates1.map(
              (img) => _buildThumb(img, () {
                c.certificates1.remove(img);
                c.update();
              }),
            ),
            if (c.certificates1.length < maxFiles)
              _buildAddThumb(pickCertificates),
          ],
        );
      },
    );
  }

  Widget _buildImagePicker() {
    return GetBuilder<LoginController>(
      builder: (c) {
        final imageItems = c.images1.where((img) => !img.isVideo).toList();
        return Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            ...imageItems.map(
              (img) => _buildThumb(img, () {
                c.images1.remove(img);
                c.update();
              }),
            ),
            if (imageItems.length < c.maxFilesImage)
              _buildAddThumb(() => pickMedia("image")),
          ],
        );
      },
    );
  }

  Widget _buildVideoPicker() {
    return GetBuilder<LoginController>(
      builder: (c) {
        final videoItems = c.images1.where((img) => img.isVideo).toList();
        return Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            ...videoItems.map(
              (img) => _buildThumb(img, () {
                c.images1.remove(img);
                c.update();
              }),
            ),
            if (videoItems.length < c.maxFilesVideo)
              _buildAddThumb(() => pickMedia("video")),
          ],
        );
      },
    );
  }

  Widget _buildLogoPicker() {
    return GetBuilder<LoginController>(
      builder: (c) {
        return Center(
          child: c.logoImages1.isEmpty
              ? _buildAddThumb(pickLogo)
              : _buildThumb(c.logoImages1.first, () {
                  c.logoImages1.clear();
                  c.update();
                }),
        );
      },
    );
  }

  Widget _buildThumb(AppImage2 img, VoidCallback onRem) {
    return Stack(
      children: [
        Container(
          width: 120,
          height: 120,
          decoration: BoxDecoration(
            border: Border.all(color: Colors.grey),
            borderRadius: BorderRadius.circular(8),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: _buildImage(img),
          ),
        ),
        if (img.isVideo)
          const Positioned(
            bottom: 4,
            left: 4,
            child: Icon(Icons.play_circle_fill, color: Colors.white, size: 28),
          ),
        Positioned(
          top: 0,
          right: 0,
          child: GestureDetector(
            onTap: onRem,
            child: const Icon(Icons.cancel, color: Colors.red, size: 20),
          ),
        ),
      ],
    );
  }

  Widget _buildAddThumb(VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 120,
        height: 120,
        decoration: BoxDecoration(
          color: Colors.grey.shade200,
          border: Border.all(color: Colors.grey),
          borderRadius: BorderRadius.circular(8),
        ),
        child: const Icon(Icons.add, color: Colors.grey),
      ),
    );
  }

  Widget _buildImage(AppImage2 image) {
    if (image.isVideo) {
      return Container(
        color: Colors.black87,
        child: const Center(
          child: Icon(Icons.videocam, color: Colors.white, size: 40),
        ),
      );
    }
    if (kIsWeb && image.bytes != null) {
      return Image.memory(
        image.bytes!,
        width: 120,
        height: 120,
        fit: BoxFit.cover,
      );
    }
    if (image.file != null) {
      return Image.file(
        image.file!,
        width: 120,
        height: 120,
        fit: BoxFit.cover,
      );
    }
    if (image.url != null && image.url!.isNotEmpty) {
      final url = image.url!.toLowerCase();
      if (url.endsWith('.mp4') ||
          url.endsWith('.mov') ||
          url.endsWith('.avi')) {
        return Container(
          color: Colors.black87,
          child: const Center(
            child: Icon(Icons.videocam, color: Colors.white, size: 40),
          ),
        );
      }
      return Image.network(
        image.url!,
        width: 120,
        height: 120,
        fit: BoxFit.cover,
      );
    }
    return const Icon(Icons.image);
  }

  Widget _step4() {
    return Column(
      children: [
        const Text(
          "Education Details",
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        CustomTextField(
          hint: "UG College",
          controller: loginController.ugCollege,
        ),
        const SizedBox(height: 10),
        CustomTextField(
          hint: "UG Degree",
          controller: loginController.ugDegree,
        ),
        const SizedBox(height: 20),
        ElevatedButton(
          onPressed: () => loginController.addExperienceField(),
          child: const Text("Add Experience"),
        ),
        GetBuilder<LoginController>(
          builder: (c) => Column(
            children: [
              for (int i = 0; i < c.experienceList.length; i++) _expField(i),
            ],
          ),
        ),
      ],
    );
  }

  Widget _expField(int i) {
    final exp = loginController.experienceList[i];
    return Card(
      margin: const EdgeInsets.only(top: 10),
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text("Experience ${i + 1}"),
                IconButton(
                  icon: const Icon(Icons.delete, color: Colors.red),
                  onPressed: () => loginController.removeExperienceField(i),
                ),
              ],
            ),
            CustomTextField(hint: "Company", controller: exp.companyName),
            const SizedBox(height: 10),
            CustomTextField(hint: "Years", controller: exp.experience),
          ],
        ),
      ),
    );
  }
}
