import 'package:flutter/material.dart';
import 'package:locate_your_dentist/api/api.dart';
import 'package:locate_your_dentist/common_widgets/common_textfield.dart';
import 'package:locate_your_dentist/common_widgets/common_textstyles.dart';
import 'package:locate_your_dentist/modules/auth/login_screen/login_controller.dart';
import 'package:get/get.dart';
import 'package:locate_your_dentist/modules/plans/plan_controller.dart';
import 'package:locate_your_dentist/web_modules/common/common_widgets_web.dart';
import '../../../common_widgets/color_code.dart';
import '../common/common_side_bar.dart';
import 'package:animated_custom_dropdown/custom_dropdown.dart';

class AddBranchesWeb extends StatefulWidget {
  const AddBranchesWeb({super.key});
  @override
  State<AddBranchesWeb> createState() => _AddBranchesWebState();
}

class _AddBranchesWebState extends State<AddBranchesWeb> {
  final loginController = Get.put(LoginController());
  final planController = Get.put(PlanController());
  final _formKeyBranchProfileWeb = GlobalKey<FormState>();
  final GlobalKey<ScaffoldState> _scaffoldKeyBranch =
      GlobalKey<ScaffoldState>();
  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> setProfileData(user) async {
    loginController.selectedState = user.address["state"] ?? "";
    loginController.selectedDistrict = user.address["district"] ?? "";
    loginController.selectedTaluka = user.address["city"] ?? "";
    loginController.selectedVillage = user.address["area"] ?? "";
    print('fgf${user.address["district"] ?? ""}');
    await loginController.fetchStates();
    if (loginController.selectedState != null &&
        loginController.selectedState!.isNotEmpty) {
      await loginController.fetchDistricts(loginController.selectedState!);
    }
    if (loginController.selectedDistrict != null &&
        loginController.selectedDistrict!.isNotEmpty) {
      await loginController.fetchTalukas([loginController.selectedDistrict!]);
    }
    if (loginController.selectedTaluka != null &&
        loginController.selectedTaluka!.isNotEmpty) {
      await loginController.fetchVillages([loginController.selectedTaluka!]);
    }

    loginController.update();
  }

  Future<void> _refresh() async {
    await loginController.getBranchDetails(context);
    //loginController.getProfileByUserId(Api.userInfo.read('userId')??"", context);
    // This page only lists branches and navigates to RegisterWebPage to
    // actually add/edit one — it never reads latitude/longitude itself.
    // Fetching the admin's current GPS position here was pure pollution of
    // shared controller state: it could silently overwrite a branch's
    // address-geocoded coordinates with the admin's own current location
    // if RegisterWebPage's pincode-based geocoding didn't happen to
    // retrigger. Removed; RegisterWebPage derives coordinates from the
    // branch's own typed address instead.
    if (loginController.userData.isNotEmpty) {
      setProfileData(loginController.userData.first);
    }
  }

  @override
  Widget build(BuildContext context) {
    final double width = MediaQuery.of(context).size.width;
    final double size = MediaQuery.of(context).size.width;
    final bool isDesktop = width >= 1100;
    final bool isTablet = width >= 700 && width < 1100;
    final bool isMobile = width < 700;
    return Scaffold(
      key: _scaffoldKeyBranch,
      appBar: CommonWebAppBar(
        height: isMobile ? 60 : (isTablet ? 70 : 80),
        title: "LOCATE YOUR DENTIST",
        onLogout: () {},
        onNotification: () {},
      ),
      body: GetBuilder<LoginController>(
        init: LoginController(),
        builder: (controller) {
          return RefreshIndicator(
            onRefresh: _refresh,
            child: Row(
              children: [
                if (isDesktop) const AdminSideBar(),

                Expanded(
                  child: Center(
                    child: SingleChildScrollView(
                      child: Form(
                        key: _formKeyBranchProfileWeb,
                        child: Padding(
                          padding: const EdgeInsets.all(10.0),
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 1000),
                            child: Container(
                              width: double.infinity,
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(12),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Colors.black12,
                                    blurRadius: 6,
                                    offset: Offset(0, 3),
                                  ),
                                ],
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(10.0),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisAlignment: MainAxisAlignment.start,
                                  children: [
                                    SizedBox(height: size * 0.01),
                                    if (!isDesktop)
                                      Align(
                                        alignment: Alignment.centerLeft,
                                        child: IconButton(
                                          icon: const Icon(
                                            Icons.menu,
                                            color: AppColors.black,
                                          ),
                                          onPressed: () {
                                            _scaffoldKeyBranch.currentState
                                                ?.openDrawer();
                                          },
                                        ),
                                      ),

                                    Center(
                                      child: Text(
                                        "Add Branches",
                                        style: AppTextStyles.subtitle(
                                          context,
                                          color: AppColors.black,
                                        ),
                                      ),
                                    ),
                                    SizedBox(height: 20),
                                    GetBuilder<LoginController>(
                                      init: LoginController(),
                                      builder: (controller) {
                                        return Column(
                                          children: [
                                            for (
                                              int i = 0;
                                              i <
                                                  loginController
                                                      .branchList
                                                      .length;
                                              i++
                                            )
                                              _branchListFields(i, size),
                                            Padding(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 10,
                                                    vertical: 1,
                                                  ),
                                              child: Container(
                                                //height:size
                                                width: 200,
                                                decoration: BoxDecoration(
                                                  gradient:
                                                      const LinearGradient(
                                                        colors: [
                                                          AppColors.primary,
                                                          AppColors.secondary,
                                                        ],
                                                        begin:
                                                            Alignment.topLeft,
                                                        end: Alignment
                                                            .bottomRight,
                                                      ),
                                                  borderRadius:
                                                      BorderRadius.circular(12),
                                                ),
                                                child: ElevatedButton(
                                                  onPressed: () async {
                                                    //loginController.userData.clear();
                                                    // loginController.clearProfileData();
                                                    // loginController.getProfileByUserId(vv, context);
                                                    Api.userInfo.write(
                                                      'selectUId',
                                                      Api.userInfo.read(
                                                        'userId',
                                                      ),
                                                    );
                                                    Get.toNamed(
                                                      '/registerPageWeb',
                                                      arguments: {
                                                        'branchId': '0',
                                                      },
                                                    );
                                                  },
                                                  style: ElevatedButton.styleFrom(
                                                    backgroundColor:
                                                        Colors.transparent,
                                                    shadowColor:
                                                        Colors.transparent,
                                                    elevation: 4,
                                                    shape: RoundedRectangleBorder(
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                            12,
                                                          ),
                                                    ),
                                                    padding:
                                                        const EdgeInsets.symmetric(
                                                          vertical: 14,
                                                          horizontal: 20,
                                                        ),
                                                  ),
                                                  child: Center(
                                                    child: Row(
                                                      mainAxisSize:
                                                          MainAxisSize.min,
                                                      children: [
                                                        Icon(
                                                          Icons.add,
                                                          size: 13,
                                                          color:
                                                              AppColors.white,
                                                        ),
                                                        const SizedBox(
                                                          width: 8,
                                                        ),
                                                        Flexible(
                                                          child: Text(
                                                            "Add Branches",
                                                            style:
                                                                AppTextStyles.caption(
                                                                  context,
                                                                  color:
                                                                      AppColors
                                                                          .white,
                                                                ),
                                                            overflow:
                                                                TextOverflow
                                                                    .ellipsis,
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ],
                                        );
                                      },
                                    ),
                                    SizedBox(height: size * 0.02),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
      //  bottomNavigationBar: const CommonBottomNavigation(currentIndex: 0),
    );
  }

  Widget _branchListFields(int index, size) {
    final loginController = Get.put(LoginController());
    final exp = loginController.branchList[index];

    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  "Branch ${index + 1}",
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),

                GetBuilder<LoginController>(
                  builder: (controller) {
                    return IconButton(
                      icon: Icon(
                        Icons.edit,
                        color: Colors.red,
                        size: MediaQuery.of(context).size.width * 0.012,
                      ),
                      onPressed: () async {
                        print('id ${exp.userId ?? ""}');

                        if (exp.userId != null && exp.userId!.isNotEmpty) {
                          await loginController.getProfileByUserId(
                            exp.userId!,
                            context,
                          );
                          Get.toNamed('/registerPageWeb');
                        } else {
                          print("UserId is null");
                        }
                      },
                    );
                  },
                ),
              ],
            ),
            CustomTextField(
              hint: "Branch Name",
              controller: exp.branchName,
              readOnly: true,
            ),
            SizedBox(height: size * 0.01),
            CustomTextField(
              hint: "State",
              controller: exp.state,
              readOnly: true,
            ),
            SizedBox(height: size * 0.01),
            CustomTextField(
              hint: "District",
              controller: exp.district,
              readOnly: true,
            ),
            SizedBox(height: size * 0.01),
            CustomTextField(hint: "City", controller: exp.city, readOnly: true),
            SizedBox(height: size * 0.01),
            CustomTextField(hint: "Area", controller: exp.area, readOnly: true),
            SizedBox(height: size * 0.01),
            CustomTextField(
              hint: "Pin Code",
              controller: exp.pincode,
              readOnly: true,
            ),
            SizedBox(height: size * 0.01),
            CustomTextField(
              hint: "Location",
              controller: exp.location,
              readOnly: true,
            ),
            SizedBox(height: size * 0.01),
          ],
        ),
      ),
    );
  }
}
