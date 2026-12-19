import 'package:flutter/material.dart';
import 'package:locate_your_dentist/api/api.dart';
import 'package:locate_your_dentist/common_widgets/common-alertdialog.dart';
import 'package:locate_your_dentist/common_widgets/common_bottom_navigation.dart';
import 'package:locate_your_dentist/common_widgets/common_shimmer.dart';
import 'package:locate_your_dentist/common_widgets/common_textstyles.dart';
import 'package:locate_your_dentist/common_widgets/common_widget_all.dart';
import 'package:locate_your_dentist/modules/auth/login_screen/login_controller.dart';
import 'package:locate_your_dentist/modules/plans/plan_controller.dart';
import 'package:locate_your_dentist/utills/constants.dart';
import '../../common_widgets/blinks_texts.dart';
import '../../common_widgets/color_code.dart';
import 'package:get/get.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';
import 'package:intl/intl.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';

class ViewPlan extends StatefulWidget {
  const ViewPlan({super.key});
  @override
  State<ViewPlan> createState() => _ViewPlanState();
}

class _ViewPlanState extends State<ViewPlan> {
  List<Map<String, dynamic>> planDetails = [];
  bool selectPlan = false;
  int? selectedIndex;
  String? userType;
  String? selectedString;
  final PlanController planController = Get.put(PlanController());
  final LoginController loginController = Get.put(LoginController());
  late Razorpay _razorpay;
  Map<String, String> calculatePlanDates(String durationStr) {
    int duration = int.tryParse(durationStr) ?? 0;
    DateTime start = DateTime.now();
    DateTime end = start.add(Duration(days: duration));
    // YYYY-MM-DD, matching the backend's own calculatePlanDates
    // (userController.js, toISOString().split('T')[0]) used for the
    // auto-assigned Free plan - previously this produced D-M-YYYY instead,
    // so the same user's different plan types ended up with inconsistent
    // date formats in the same document.
    String iso(DateTime d) =>
        "${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}";
    return {"startDate": iso(start), "endDate": iso(end)};
  }

  void openCheckout({
    required double amount,
    required String name,
    required String description,
    required String contact,
    required String email,
  }) {
    var options = {
      'key': AppConstants.razorPayKey,
      'amount': (amount * 100).toInt(),
      'name': name,
      'description': description,
      'prefill': {'contact': contact, 'email': email},
      'external': {
        'wallets': ['paytm'],
      },
    };
    try {
      _razorpay.open(options);
    } catch (e) {
      debugPrint('Error opening Razorpay: $e');
    }
  }

  void loadData(userType) async {
    print('cv${Api.userInfo.read('userType') ?? ""}');
    // await  loginController.getProfileByUserId(Api.userInfo.read('userId')??"", context);
    await planController.getBasePlanList(userType, context);
    await planController.getAddOnPlansList(userType, context);
    await planController.getJobPlansList(userType, context);
    await planController.getWebinarPlansList(userType, context);
    await planController.getPostImagePlanList(userType, context);
    await loginController.getBranchDetails(context);
  }

  Widget _modernFilterBox({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
        decoration: BoxDecoration(
          color: Colors.grey[100],
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade300),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 5,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.start,
          children: [
            Icon(icon, color: AppColors.primary, size: 22),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                label,
                style: AppTextStyles.caption(
                  context,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const Icon(Icons.keyboard_arrow_down, color: Colors.grey),
          ],
        ),
      ),
    );
  }

  // Shown while a plan list's API call is in flight and nothing has been
  // fetched for it yet, so the page never shows a blank space.
  Widget _buildPlanShimmerList() {
    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: 3,
      itemBuilder: (context, index) {
        return Padding(
          padding: const EdgeInsets.all(10.0),
          child: CommonShimmer.rounded(height: 220),
        );
      },
    );
  }

  @override
  void initState() {
    super.initState();
    selectedIndex = 1;
    selectedString = "Buy Plans";
    final userType = Api.userInfo.read('userType')?.toString() ?? "";
    if (userType != "admin" && userType != "superAdmin") {
      loadData(userType);
    } else {
      planController.selectedUserType = "Dental Clinic";
      loadData(planController.selectedUserType);
    }
    final userId =
        Get.arguments?['selectedUserId'] ?? Api.userInfo.read('userId');
    planController.checkPlansStatus(userId, context);
    //planController.getUploadImages(Api.userInfo.read('userId')??"", Api.userInfo.read('userType')??"", context);
  }

  Future<void> _refresh() async {
    selectedIndex = 1;
    selectedString = "Buy Plans";
    final userType = Api.userInfo.read('userType')?.toString() ?? "";
    if (userType != "admin" && userType != "superAdmin") {
      loadData(userType);
    } else {
      planController.selectedUserType = "Dental Clinic";
      loadData(planController.selectedUserType);
    }
    final userId =
        Get.arguments?['selectedUserId'] ?? Api.userInfo.read('userId');
    planController.checkPlansStatus(userId, context);
    planController.getCompanyDetails();
    planController.getGstDetails(context);
    //planController.getUploadImages(Api.userInfo.read('userId')??"", Api.userInfo.read('userType')??"", context);
  }

  @override
  Widget build(BuildContext context) {
    double s = MediaQuery.of(context).size.width;
    // final currentPlanDetails =
    // planDetails.firstWhere((plan) => plan['planName'] == currentPlan);
    final userType = Api.userInfo.read('userType')?.toString() ?? "";
    final userId = Api.userInfo.read('userId')?.toString() ?? "";
    Map<String, String> calculatePlanDates(String durationStr) {
      int duration = int.tryParse(durationStr) ?? 0;
      DateTime start = DateTime.now();
      DateTime end = start.add(Duration(days: duration));
      // YYYY-MM-DD, matching the backend's own calculatePlanDates
      // (userController.js, toISOString().split('T')[0]) - see the
      // class-level calculatePlanDates above for the full explanation.
      String iso(DateTime d) =>
          "${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}";
      return {"startDate": iso(start), "endDate": iso(end)};
    }

    bool isPosterActive = false;
    if (planController.checkPlanList.isNotEmpty) {
      final firstPlanDetails =
          planController.checkPlanList[0]["details"]?["plan"];
      isPosterActive = firstPlanDetails?["posterPlan"]?["isActive"] ?? false;
    }
    void showUserTypeDialog() {
      final states = [
        "Dental Clinic",
        "Dental Lab",
        "Dental Shop",
        "Dental Mechanic",
        "Dental Consultant",
        "Job Seekers",
      ];
      String? tempSelectedState = planController.selectedUserType;

      showDialog(
        context: context,
        builder: (context) {
          return AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            title: Text(
              "Select UserType",
              style: AppTextStyles.caption(
                context,
                fontWeight: FontWeight.bold,
              ),
            ),
            content: SizedBox(
              width: double.maxFinite,
              height: s * 0.4,
              child: StatefulBuilder(
                builder: (context, setStateDialog) {
                  return ListView(
                    children: states.map((state) {
                      return RadioListTile<String>(
                        title: Text(
                          state,
                          style: AppTextStyles.caption(
                            fontWeight: tempSelectedState == state
                                ? FontWeight.bold
                                : FontWeight.bold,
                            color: tempSelectedState == state
                                ? AppColors.primary
                                : Colors.black,
                            context,
                          ),
                        ),
                        value: state,
                        groupValue: tempSelectedState,
                        activeColor: AppColors.primary,
                        onChanged: (value) {
                          setStateDialog(() {
                            tempSelectedState = value;
                            print('sele view$value');
                            loadData(value);
                          });
                        },
                      );
                    }).toList(),
                  );
                },
              ),
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(context);
                },
                child: const Text("Cancel"),
              ),
              TextButton(
                onPressed: () {
                  setState(() {
                    planController.selectedUserType = tempSelectedState;
                  });

                  Navigator.pop(context);
                },
                child: const Text("OK"),
              ),
            ],
          );
        },
      );
    }

    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        backgroundColor: AppColors.white,
        iconTheme: const IconThemeData(color: AppColors.white),
        leading: Padding(
          padding: const EdgeInsets.all(8.0),
          child: GestureDetector(
            onTap: () {
              Get.back();
            },
            child: Container(
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: [AppColors.primary, AppColors.secondary],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: const Center(
                child: Icon(Icons.arrow_back, color: AppColors.white),
              ),
            ),
          ),
        ),
        title: Text(
          'Choose Your Plan',
          style: AppTextStyles.subtitle(context, color: AppColors.black),
        ),
        actions: [
          if (userType == "superAdmin")
            IconButton(
              onPressed: () {
                Get.toNamed(
                  '/createPlanPage',
                  arguments: {'selectedString': "BasePlan"},
                );
                resetPlanFields();
              },
              icon: Icon(Icons.edit, color: AppColors.black, size: s * 0.06),
            ),
        ],
      ),
      body: GetBuilder<LoginController>(
        builder: (controller) {
          return RefreshIndicator(
            onRefresh: _refresh,
            child: DefaultTabController(
              length: 5,
              child: GetBuilder<PlanController>(
                builder: (controller) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: SingleChildScrollView(
                      child: Column(
                        children: [
                          if (userType != "superAdmin" && userType != "admin")
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Radio(
                                  value: "Active Plans",
                                  groupValue: selectedString,
                                  activeColor: AppColors.primary,
                                  fillColor: WidgetStateProperty.all(
                                    AppColors.primary,
                                  ),
                                  onChanged: (value) {
                                    setState(() {
                                      selectedString = value.toString();
                                    });
                                  },
                                ),
                                Text(
                                  "Active Plans",
                                  style: AppTextStyles.caption(
                                    context,
                                    color: AppColors.black,
                                  ),
                                ),
                                Radio(
                                  value: "Buy Plans",
                                  groupValue: selectedString,
                                  activeColor: AppColors.black,
                                  fillColor: WidgetStateProperty.all(
                                    AppColors.primary,
                                  ),
                                  onChanged: (value) {
                                    setState(() {
                                      selectedString = value.toString();
                                    });
                                  },
                                ),
                                Text(
                                  "Buy Plan",
                                  style: AppTextStyles.caption(
                                    context,
                                    color: AppColors.black,
                                  ),
                                ),
                              ],
                            ),
                          if (selectedString == "Active Plans")
                            PlanDetailsWidget(
                              planList: planController.checkPlanList,
                            ),
                          if (selectedString == "Buy Plans")
                            GetBuilder<PlanController>(
                              builder: (controller) {
                                return Column(
                                  children: [
                                    SizedBox(height: s * 0.03),
                                    if (userType != "admin" &&
                                        userType != "superAdmin")
                                      Center(
                                        child: BlinkingText(
                                          text: "Upgrade your Plan",
                                          style: TextStyle(
                                            color: Colors.red,
                                            fontSize: s * 0.04,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                    SizedBox(height: s * 0.03),
                                    if (isPosterActive &&
                                        planController
                                            .editUploadImage
                                            .isNotEmpty)
                                      TextButton(
                                        onPressed: () {
                                          Get.toNamed('/createPostImages');
                                        },
                                        style: TextButton.styleFrom(
                                          foregroundColor: Colors.white,
                                          backgroundColor: AppColors.primary,
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 10,
                                            vertical: 12,
                                          ),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(
                                              8,
                                            ),
                                          ),
                                        ),
                                        child: Text(
                                          'Scrolling Ads Pick Image',
                                          style: AppTextStyles.caption(
                                            context,
                                            color: AppColors.white,
                                          ),
                                        ),
                                      ),
                                    SizedBox(height: s * 0.01),
                                    if (userType == "superAdmin" ||
                                        userType == "admin")
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.start,
                                        children: [
                                          Text(
                                            'Select UserType',
                                            style: AppTextStyles.caption(
                                              context,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                          const SizedBox(width: 10),
                                          SizedBox(
                                            width: s * 0.6,
                                            child: GestureDetector(
                                              child: _modernFilterBox(
                                                icon: Icons.person_outline,
                                                label:
                                                    planController
                                                        .selectedUserType ??
                                                    "Select User Type",
                                                onTap: showUserTypeDialog,
                                              ),
                                            ),
                                          ),
                                          // GetBuilder<LoginController>(
                                          //     builder: (controller) {
                                          //       return
                                          //         SizedBox(
                                          //       width: s*0.5,
                                          //       child: CustomDropdownField(
                                          //         hint: "Select User Type",
                                          //         //icon: Icons.person_outline,
                                          //         borderColor: AppColors.grey,
                                          //         fillColor: AppColors.white,
                                          //         items: const [
                                          //           "Dental Clinic",
                                          //           "Dental Lab",
                                          //           "Dental Shop",
                                          //           "Dental Mechanic",
                                          //           "Dental Consultant"
                                          //         ],
                                          //         selectedValue: planController.selectedUserType?.isEmpty == true
                                          //             ? null
                                          //             : planController.selectedUserType,
                                          //         onChanged: (value) {
                                          //           setState(() async{
                                          //             planController.selectedUserType = value;
                                          //             await  loginController.getProfileByUserId(planController.selectedUserType.toString(), context);
                                          //             await  planController.getBasePlanList(planController.selectedUserType.toString(),context);
                                          //             await planController.getAddOnPlansList(planController.selectedUserType.toString(),context);
                                          //             await planController.getJobPlansList(planController.selectedUserType.toString(),context);
                                          //             planController.update();
                                          //           });
                                          //         },
                                          //       ),
                                          //     );
                                          //   }
                                          // ),
                                        ],
                                      ),
                                    Align(
                                      alignment: Alignment.topLeft,
                                      child: Padding(
                                        padding: const EdgeInsets.only(
                                          left: 8.0,
                                        ),
                                        child: Text(
                                          "Choose your Plans",
                                          style: AppTextStyles.caption(
                                            context,
                                            color: Colors.grey,
                                          ),
                                        ),
                                      ),
                                    ),
                                    SizedBox(height: s * 0.03),

                                    GetBuilder<PlanController>(
                                      builder: (controller) {
                                        return Container(
                                          height: s * 0.12,
                                          margin: const EdgeInsets.symmetric(
                                            horizontal: 20,
                                          ),
                                          decoration: BoxDecoration(
                                            borderRadius:
                                                const BorderRadius.all(
                                                  Radius.circular(10),
                                                ),
                                            color: Colors.grey.shade100,
                                          ),
                                          child: TabBar(
                                            isScrollable: true,
                                            indicatorSize:
                                                TabBarIndicatorSize.tab,
                                            dividerColor: Colors.transparent,
                                            indicator: BoxDecoration(
                                              gradient: const LinearGradient(
                                                colors: [
                                                  AppColors.primary,
                                                  AppColors.secondary,
                                                ],
                                                begin: Alignment.topLeft,
                                                end: Alignment.bottomRight,
                                              ),
                                              borderRadius:
                                                  BorderRadius.circular(10),
                                            ),
                                            labelColor: AppColors.white,
                                            unselectedLabelColor:
                                                AppColors.black,
                                            tabs: const [
                                              Tab(
                                                child: Row(
                                                  mainAxisAlignment:
                                                      MainAxisAlignment.center,
                                                  children: [Text('BasePlan')],
                                                ),
                                              ),
                                              Tab(
                                                child: Row(
                                                  mainAxisAlignment:
                                                      MainAxisAlignment.center,
                                                  children: [Text('AddOns')],
                                                ),
                                              ),
                                              Tab(
                                                child: Row(
                                                  mainAxisAlignment:
                                                      MainAxisAlignment.center,
                                                  children: [Text('Job Plan')],
                                                ),
                                              ),
                                              Tab(
                                                child: Row(
                                                  mainAxisAlignment:
                                                      MainAxisAlignment.center,
                                                  children: [
                                                    Text('Webinar Plan'),
                                                  ],
                                                ),
                                              ),
                                              Tab(
                                                child: Row(
                                                  mainAxisAlignment:
                                                      MainAxisAlignment.center,
                                                  children: [
                                                    Text('Scrolling Ads Plan'),
                                                  ],
                                                ),
                                              ),
                                            ],
                                          ),
                                        );
                                      },
                                    ),
                                    const SizedBox(height: 10),
                                    GetBuilder<PlanController>(
                                      builder: (controller) {
                                        return SizedBox(
                                          height:
                                              MediaQuery.of(
                                                context,
                                              ).size.height *
                                              0.7,
                                          child: TabBarView(
                                            children: [
                                              controller.isLoading &&
                                                      planController
                                                          .basePlanList
                                                          .isEmpty
                                                  ? _buildPlanShimmerList()
                                                  : planController
                                                        .basePlanList
                                                        .isEmpty
                                                  ? buildEmptyState(
                                                      context,
                                                      message:
                                                          "No plans available",
                                                    )
                                                  : SingleChildScrollView(
                                                      child: AnimationLimiter(
                                                        child: ListView.builder(
                                                          itemCount:
                                                              planController
                                                                  .basePlanList
                                                                  .length,
                                                          shrinkWrap: true,
                                                          physics:
                                                              const NeverScrollableScrollPhysics(),
                                                          itemBuilder:
                                                              (
                                                                BuildContext
                                                                context,
                                                                int index,
                                                              ) {
                                                                final plan =
                                                                    planController
                                                                        .basePlanList[index];
                                                                selectPlan =
                                                                    selectedIndex ==
                                                                    index;
                                                                return GestureDetector(
                                                                  onTap: () {
                                                                    setState(() {
                                                                      selectedIndex =
                                                                          index;
                                                                    });
                                                                  },
                                                                  child: AnimationConfiguration.staggeredList(
                                                                    position:
                                                                        index,
                                                                    duration: const Duration(
                                                                      milliseconds:
                                                                          1300,
                                                                    ),
                                                                    child: SlideAnimation(
                                                                      verticalOffset:
                                                                          120.0,
                                                                      curve: Curves
                                                                          .easeOutBack,
                                                                      child: FadeInAnimation(
                                                                        child: Column(
                                                                          children: [
                                                                            Stack(
                                                                              clipBehavior: Clip.none,
                                                                              children: [
                                                                                Padding(
                                                                                  padding: const EdgeInsets.all(
                                                                                    10.0,
                                                                                  ),
                                                                                  child: Card(
                                                                                    elevation: 6,
                                                                                    color: AppColors.white,
                                                                                    child: Container(
                                                                                      decoration: BoxDecoration(
                                                                                        color: AppColors.white,
                                                                                        borderRadius: BorderRadius.circular(
                                                                                          10,
                                                                                        ),
                                                                                        border: Border.all(
                                                                                          color: selectPlan
                                                                                              ? AppColors.primary
                                                                                              : AppColors.grey,
                                                                                          width: 1.5,
                                                                                        ),
                                                                                        boxShadow: [
                                                                                          BoxShadow(
                                                                                            color: Colors.black.withValues(
                                                                                              alpha: 0.1,
                                                                                            ),
                                                                                            spreadRadius: 1,
                                                                                            blurRadius: 6,
                                                                                            offset: const Offset(
                                                                                              0,
                                                                                              3,
                                                                                            ),
                                                                                          ),
                                                                                        ],
                                                                                      ),
                                                                                      child: Padding(
                                                                                        padding: const EdgeInsets.all(
                                                                                          15.0,
                                                                                        ),
                                                                                        child: Column(
                                                                                          crossAxisAlignment: CrossAxisAlignment.start,
                                                                                          children: [
                                                                                            SizedBox(
                                                                                              height:
                                                                                                  s *
                                                                                                  0.04,
                                                                                            ),
                                                                                            Text(
                                                                                              "Great Place To Start",
                                                                                              style: AppTextStyles.caption(
                                                                                                context,
                                                                                                color: AppColors.grey,
                                                                                              ),
                                                                                            ),
                                                                                            SizedBox(
                                                                                              height:
                                                                                                  s *
                                                                                                  0.01,
                                                                                            ),
                                                                                            SizedBox(
                                                                                              height:
                                                                                                  s *
                                                                                                  0.25,
                                                                                              child: Row(
                                                                                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                                                                                children: [
                                                                                                  Column(
                                                                                                    crossAxisAlignment: CrossAxisAlignment.start,
                                                                                                    children: [
                                                                                                      Text(
                                                                                                        plan.planName ??
                                                                                                            "",
                                                                                                        style: AppTextStyles.body(
                                                                                                          context,
                                                                                                          color: AppColors.primary,
                                                                                                          fontWeight: FontWeight.bold,
                                                                                                        ),
                                                                                                      ),
                                                                                                      Text(
                                                                                                        "₹${plan.price ?? "0"}",
                                                                                                        style: AppTextStyles.body(
                                                                                                          context,
                                                                                                          color: AppColors.black,
                                                                                                          fontWeight: FontWeight.bold,
                                                                                                        ),
                                                                                                      ),
                                                                                                      Container(
                                                                                                        height:
                                                                                                            s *
                                                                                                            0.08,
                                                                                                        decoration: BoxDecoration(
                                                                                                          gradient: const LinearGradient(
                                                                                                            colors: [
                                                                                                              AppColors.primary,
                                                                                                              AppColors.secondary,
                                                                                                            ],
                                                                                                            begin: Alignment.topLeft,
                                                                                                            end: Alignment.bottomRight,
                                                                                                          ),
                                                                                                          borderRadius: BorderRadius.circular(
                                                                                                            10,
                                                                                                          ),
                                                                                                        ),
                                                                                                        child: Center(
                                                                                                          child: Padding(
                                                                                                            padding: const EdgeInsets.all(
                                                                                                              5.0,
                                                                                                            ),
                                                                                                            child: Text(
                                                                                                              "Valid Up to ${plan.duration ?? "0"} days",
                                                                                                              style: AppTextStyles.caption(
                                                                                                                context,
                                                                                                                color: Colors.white,
                                                                                                                fontWeight: FontWeight.normal,
                                                                                                              ),
                                                                                                            ),
                                                                                                          ),
                                                                                                        ),
                                                                                                      ),
                                                                                                    ],
                                                                                                  ),
                                                                                                  IconButton(
                                                                                                    onPressed: () {},
                                                                                                    icon: Icon(
                                                                                                      Icons.bookmarks_rounded,
                                                                                                      size:
                                                                                                          s *
                                                                                                          0.06,
                                                                                                      color: AppColors.primary,
                                                                                                    ),
                                                                                                  ),
                                                                                                  // Image.asset('assets/images/plan.png',scale: 0.05,height: s*0.05,width: s*0.09,)
                                                                                                ],
                                                                                              ),
                                                                                            ),
                                                                                            const Divider(
                                                                                              color: AppColors.grey,
                                                                                              thickness: 0.3,
                                                                                            ),
                                                                                            SizedBox(
                                                                                              height:
                                                                                                  s *
                                                                                                  0.01,
                                                                                            ),
                                                                                            Text(
                                                                                              planTypeDescription(
                                                                                                "BasePlan",
                                                                                              ),
                                                                                              style: AppTextStyles.caption(
                                                                                                context,
                                                                                                color: AppColors.black,
                                                                                              ),
                                                                                            ),
                                                                                            if (plan.features !=
                                                                                                    null &&
                                                                                                plan.features!.isNotEmpty)
                                                                                              Column(
                                                                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                                                                children: plan.features!.map(
                                                                                                  (
                                                                                                    f,
                                                                                                  ) {
                                                                                                    return Padding(
                                                                                                      padding: const EdgeInsets.only(
                                                                                                        bottom: 4,
                                                                                                      ),
                                                                                                      child: Row(
                                                                                                        children: [
                                                                                                          Icon(
                                                                                                            Icons.check_circle,
                                                                                                            color: AppColors.primary,
                                                                                                            size:
                                                                                                                s *
                                                                                                                0.06,
                                                                                                          ),
                                                                                                          const SizedBox(
                                                                                                            width: 6,
                                                                                                          ),
                                                                                                          Expanded(
                                                                                                            child: Text(
                                                                                                              f,
                                                                                                            ),
                                                                                                          ),
                                                                                                        ],
                                                                                                      ),
                                                                                                    );
                                                                                                  },
                                                                                                ).toList(),
                                                                                              ),
                                                                                          ],
                                                                                        ),
                                                                                      ),
                                                                                    ),
                                                                                  ),
                                                                                ),
                                                                                if (selectPlan)
                                                                                  GetBuilder<
                                                                                    PlanController
                                                                                  >(
                                                                                    builder:
                                                                                        (
                                                                                          controller,
                                                                                        ) {
                                                                                          return Positioned(
                                                                                            top: 0,
                                                                                            left: 0,
                                                                                            right: 0,
                                                                                            child: Center(
                                                                                              child:
                                                                                                  GetBuilder<
                                                                                                    PlanController
                                                                                                  >(
                                                                                                    builder:
                                                                                                        (
                                                                                                          controller,
                                                                                                        ) {
                                                                                                          return GestureDetector(
                                                                                                            onTap: () async {
                                                                                                              if (userType ==
                                                                                                                  "superAdmin") {
                                                                                                                Get.toNamed(
                                                                                                                  '/createPlanPage',
                                                                                                                  arguments: {
                                                                                                                    'planName': plan.planName.toString(),
                                                                                                                    'planId': plan.planId.toString(),
                                                                                                                    'price': plan.price.toString(),
                                                                                                                    'duration': plan.duration.toString(),
                                                                                                                    'details': {
                                                                                                                      'images': plan.details?.images,
                                                                                                                      'location': plan.details?.location,
                                                                                                                      'mobileNumber': plan.details?.mobileNumber,
                                                                                                                      'services': plan.details?.services,
                                                                                                                      'video': plan.details?.video,
                                                                                                                      'imageCount': plan.details?.imageCount,
                                                                                                                      'imageSize': plan.details?.imageSize,
                                                                                                                      'videoCount': plan.details?.videoCount,
                                                                                                                      'videoSize': plan.details?.videoSize,
                                                                                                                    },
                                                                                                                    'features': plan.features,
                                                                                                                    'selectedString': "BasePlan",
                                                                                                                    'userType': plan.userType,
                                                                                                                  },
                                                                                                                );
                                                                                                              }
                                                                                                              if (userType !=
                                                                                                                      "admin" &&
                                                                                                                  userType !=
                                                                                                                      "superAdmin") {
                                                                                                                var dates = calculatePlanDates(
                                                                                                                  plan.duration.toString(),
                                                                                                                );
                                                                                                                print(
                                                                                                                  dates["startDate"],
                                                                                                                );
                                                                                                                String startDate = dates["startDate"].toString();
                                                                                                                String endDate = dates["endDate"].toString();
                                                                                                                print(
                                                                                                                  "user${userId}planId${plan.planId.toString()}"
                                                                                                                  "planName${planController.planNameController.text.toString()}start${startDate}end$endDate",
                                                                                                                );
                                                                                                                double amount =
                                                                                                                    plan.price !=
                                                                                                                        null
                                                                                                                    ? double.parse(
                                                                                                                        plan.price!,
                                                                                                                      )
                                                                                                                    : 0.0;
                                                                                                                // await planController.createUserPlans(userId, plan.planId.toString(), plan.planName.toString(), startDate, endDate, context);
                                                                                                                bool isBasePlanActive = false;
                                                                                                                if (planController.checkPlanList.isNotEmpty) {
                                                                                                                  final planDetails = planController.checkPlanList[0]["details"]?["plan"];
                                                                                                                  if (planDetails !=
                                                                                                                      null) {
                                                                                                                    isBasePlanActive =
                                                                                                                        planDetails["basePlan"]?["isActive"] ??
                                                                                                                        false;
                                                                                                                  } else {
                                                                                                                    isBasePlanActive = false;
                                                                                                                  }
                                                                                                                }
                                                                                                                if (isBasePlanActive ==
                                                                                                                    true) {
                                                                                                                  // branchSelector(context);
                                                                                                                  // showBranchDialog(context,
                                                                                                                  // (userId){
                                                                                                                  //   print("Selected branch userId: $userId");
                                                                                                                  showSuccessDialog(
                                                                                                                    context,
                                                                                                                    title: "Alert",
                                                                                                                    message: "Your plan is already activated. If you proceed, your plan will be upgraded and the old plan will be automatically deactivated.",
                                                                                                                    onOkPressed: () {
                                                                                                                      Get.toNamed(
                                                                                                                        '/paymentPage',
                                                                                                                        arguments: {
                                                                                                                          'userId': userId,
                                                                                                                          'planId': plan.planId.toString(),
                                                                                                                          'startDate': startDate,
                                                                                                                          'endDate': endDate,
                                                                                                                          'amount': amount,
                                                                                                                          'name': 'basePlan',
                                                                                                                          'planName': "${plan.planName}",
                                                                                                                          'mobileNumber':
                                                                                                                              Api.userInfo.read(
                                                                                                                                'mobileNumber',
                                                                                                                              ) ??
                                                                                                                              "",
                                                                                                                          'email':
                                                                                                                              Api.userInfo.read(
                                                                                                                                'email',
                                                                                                                              ) ??
                                                                                                                              "",
                                                                                                                        },
                                                                                                                      );
                                                                                                                    },
                                                                                                                  );
                                                                                                                  //  });
                                                                                                                } else {
                                                                                                                  // showBranchDialog(context,(userId){
                                                                                                                  //   print("Selected branch userId: $userId");

                                                                                                                  Get.toNamed(
                                                                                                                    '/paymentPage',
                                                                                                                    arguments: {
                                                                                                                      'userId': userId,
                                                                                                                      'planId': plan.planId.toString(),
                                                                                                                      'startDate': startDate,
                                                                                                                      'endDate': endDate,
                                                                                                                      'amount': amount,
                                                                                                                      'name': 'basePlan',
                                                                                                                      'planName': "${plan.planName}",
                                                                                                                      'mobileNumber':
                                                                                                                          Api.userInfo.read(
                                                                                                                            'mobileNumber',
                                                                                                                          ) ??
                                                                                                                          "",
                                                                                                                      'email':
                                                                                                                          Api.userInfo.read(
                                                                                                                            'email',
                                                                                                                          ) ??
                                                                                                                          "",
                                                                                                                    },
                                                                                                                  );
                                                                                                                  //});
                                                                                                                }
                                                                                                              }
                                                                                                            },
                                                                                                            child: Container(
                                                                                                              decoration: BoxDecoration(
                                                                                                                borderRadius: BorderRadius.circular(
                                                                                                                  10,
                                                                                                                ),
                                                                                                                gradient: const LinearGradient(
                                                                                                                  colors: [
                                                                                                                    AppColors.primary,
                                                                                                                    AppColors.secondary,
                                                                                                                  ],
                                                                                                                  begin: Alignment.topLeft,
                                                                                                                  end: Alignment.bottomRight,
                                                                                                                ),
                                                                                                              ),
                                                                                                              child: Padding(
                                                                                                                padding: const EdgeInsets.all(
                                                                                                                  8.0,
                                                                                                                ),
                                                                                                                child: Text(
                                                                                                                  userType ==
                                                                                                                          "superAdmin"
                                                                                                                      ? 'Edit Plan'
                                                                                                                      : "Buy Now",
                                                                                                                  style: AppTextStyles.caption(
                                                                                                                    context,
                                                                                                                    color: AppColors.white,
                                                                                                                  ),
                                                                                                                ),
                                                                                                              ),
                                                                                                            ),
                                                                                                          );
                                                                                                        },
                                                                                                  ),
                                                                                            ),
                                                                                          );
                                                                                        },
                                                                                  ),
                                                                              ],
                                                                            ),
                                                                          ],
                                                                        ),
                                                                      ),
                                                                    ),
                                                                  ),
                                                                );
                                                              },
                                                        ),
                                                      ),
                                                    ),

                                              GetBuilder<PlanController>(
                                                builder: (controller) {
                                                  if (controller.isLoading &&
                                                      planController
                                                          .addOnsPlanList
                                                          .isEmpty) {
                                                    return _buildPlanShimmerList();
                                                  }
                                                  if (planController
                                                      .addOnsPlanList
                                                      .isEmpty) {
                                                    return buildEmptyState(
                                                      context,
                                                      message:
                                                          "No plans available",
                                                    );
                                                  }
                                                  return SingleChildScrollView(
                                                    child: AnimationLimiter(
                                                      child: ListView.builder(
                                                        itemCount:
                                                            planController
                                                                .addOnsPlanList
                                                                .length,
                                                        shrinkWrap: true,
                                                        physics:
                                                            const NeverScrollableScrollPhysics(),
                                                        //physics: const NeverScrollableScrollPhysics(),
                                                        itemBuilder:
                                                            (
                                                              BuildContext
                                                              context,
                                                              int index,
                                                            ) {
                                                              final plan =
                                                                  planController
                                                                      .addOnsPlanList[index];
                                                              selectPlan =
                                                                  selectedIndex ==
                                                                  index;
                                                              return GestureDetector(
                                                                onTap: () {
                                                                  setState(() {
                                                                    selectedIndex =
                                                                        index;
                                                                  });
                                                                },
                                                                child: AnimationConfiguration.staggeredList(
                                                                  position:
                                                                      index,
                                                                  duration:
                                                                      const Duration(
                                                                        milliseconds:
                                                                            1300,
                                                                      ),
                                                                  child: SlideAnimation(
                                                                    verticalOffset:
                                                                        120.0,
                                                                    curve: Curves
                                                                        .easeOutBack,
                                                                    child: FadeInAnimation(
                                                                      child: Stack(
                                                                        clipBehavior:
                                                                            Clip.none,
                                                                        children: [
                                                                          Padding(
                                                                            padding: const EdgeInsets.all(
                                                                              10.0,
                                                                            ),
                                                                            child: Card(
                                                                              elevation: 6,
                                                                              color: AppColors.white,
                                                                              child: Container(
                                                                                decoration: BoxDecoration(
                                                                                  color: AppColors.white,
                                                                                  borderRadius: BorderRadius.circular(
                                                                                    10,
                                                                                  ),
                                                                                  border: Border.all(
                                                                                    color:
                                                                                        //AppColors.primary,
                                                                                        selectPlan
                                                                                        ? AppColors.primary
                                                                                        : AppColors.grey,
                                                                                    width: 1.5,
                                                                                  ),
                                                                                  boxShadow: [
                                                                                    BoxShadow(
                                                                                      color: Colors.black.withValues(
                                                                                        alpha: 0.1,
                                                                                      ),
                                                                                      spreadRadius: 1,
                                                                                      blurRadius: 6,
                                                                                      offset: const Offset(
                                                                                        0,
                                                                                        3,
                                                                                      ),
                                                                                    ),
                                                                                  ],
                                                                                ),
                                                                                child: Padding(
                                                                                  padding: const EdgeInsets.all(
                                                                                    15.0,
                                                                                  ),
                                                                                  child: Column(
                                                                                    crossAxisAlignment: CrossAxisAlignment.start,
                                                                                    children: [
                                                                                      SizedBox(
                                                                                        height:
                                                                                            s *
                                                                                            0.04,
                                                                                      ),

                                                                                      Text(
                                                                                        "Great Place To Start",
                                                                                        style: AppTextStyles.caption(
                                                                                          context,
                                                                                          color: AppColors.grey,
                                                                                        ),
                                                                                      ),
                                                                                      SizedBox(
                                                                                        height:
                                                                                            s *
                                                                                            0.01,
                                                                                      ),
                                                                                      SizedBox(
                                                                                        height:
                                                                                            s *
                                                                                            0.23,
                                                                                        child: Row(
                                                                                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                                                                          children: [
                                                                                            Column(
                                                                                              crossAxisAlignment: CrossAxisAlignment.start,
                                                                                              children: [
                                                                                                Text(
                                                                                                  plan.addOnsPlanName ??
                                                                                                      "",
                                                                                                  style: AppTextStyles.body(
                                                                                                    context,
                                                                                                    color: AppColors.primary,
                                                                                                    fontWeight: FontWeight.bold,
                                                                                                  ),
                                                                                                ),
                                                                                                Text(
                                                                                                  "₹${plan.price ?? "0"}",
                                                                                                  style: AppTextStyles.body(
                                                                                                    context,
                                                                                                    color: AppColors.black,
                                                                                                    fontWeight: FontWeight.bold,
                                                                                                  ),
                                                                                                ),
                                                                                                Container(
                                                                                                  height:
                                                                                                      s *
                                                                                                      0.08,
                                                                                                  decoration: BoxDecoration(
                                                                                                    gradient: const LinearGradient(
                                                                                                      colors: [
                                                                                                        AppColors.primary,
                                                                                                        AppColors.secondary,
                                                                                                      ],
                                                                                                      begin: Alignment.topLeft,
                                                                                                      end: Alignment.bottomRight,
                                                                                                    ),
                                                                                                    borderRadius: BorderRadius.circular(
                                                                                                      10,
                                                                                                    ),
                                                                                                  ),
                                                                                                  child: Center(
                                                                                                    child: Padding(
                                                                                                      padding: const EdgeInsets.all(
                                                                                                        5.0,
                                                                                                      ),
                                                                                                      child: Text(
                                                                                                        "Valid Up to ${plan.duration ?? "0"} days",
                                                                                                        style: AppTextStyles.caption(
                                                                                                          context,
                                                                                                          color: Colors.white,
                                                                                                          fontWeight: FontWeight.normal,
                                                                                                        ),
                                                                                                      ),
                                                                                                    ),
                                                                                                  ),
                                                                                                ),
                                                                                              ],
                                                                                            ),
                                                                                            IconButton(
                                                                                              onPressed: () {},
                                                                                              icon: Icon(
                                                                                                Icons.bookmarks_rounded,
                                                                                                size:
                                                                                                    s *
                                                                                                    0.06,
                                                                                                color: AppColors.primary,
                                                                                              ),
                                                                                            ),
                                                                                            // Image.asset('assets/images/plan.png',scale: 0.05,height: s*0.05,width: s*0.09,)
                                                                                          ],
                                                                                        ),
                                                                                      ),
                                                                                      const Divider(
                                                                                        color: AppColors.grey,
                                                                                        thickness: 0.3,
                                                                                      ),
                                                                                      SizedBox(
                                                                                        height:
                                                                                            s *
                                                                                            0.01,
                                                                                      ),
                                                                                      Text(
                                                                                        planTypeDescription(
                                                                                          "AddOnsPlan",
                                                                                        ),
                                                                                        style: AppTextStyles.caption(
                                                                                          context,
                                                                                          color: AppColors.black,
                                                                                        ),
                                                                                      ),
                                                                                      if (plan.features !=
                                                                                              null &&
                                                                                          plan.features!.isNotEmpty)
                                                                                        Column(
                                                                                          crossAxisAlignment: CrossAxisAlignment.start,
                                                                                          children: plan.features!.map(
                                                                                            (
                                                                                              f,
                                                                                            ) {
                                                                                              return Padding(
                                                                                                padding: const EdgeInsets.only(
                                                                                                  bottom: 4,
                                                                                                ),
                                                                                                child: Row(
                                                                                                  children: [
                                                                                                    Icon(
                                                                                                      Icons.check_circle,
                                                                                                      color: AppColors.primary,
                                                                                                      size:
                                                                                                          s *
                                                                                                          0.06,
                                                                                                    ),
                                                                                                    const SizedBox(
                                                                                                      width: 6,
                                                                                                    ),
                                                                                                    Expanded(
                                                                                                      child: Text(
                                                                                                        f,
                                                                                                      ),
                                                                                                    ),
                                                                                                  ],
                                                                                                ),
                                                                                              );
                                                                                            },
                                                                                          ).toList(),
                                                                                        ),
                                                                                    ],
                                                                                  ),
                                                                                ),
                                                                              ),
                                                                            ),
                                                                          ),
                                                                          if (selectPlan)
                                                                            GetBuilder<
                                                                              PlanController
                                                                            >(
                                                                              builder:
                                                                                  (
                                                                                    controller,
                                                                                  ) {
                                                                                    return Positioned(
                                                                                      top: 0,
                                                                                      left: 0,
                                                                                      right: 0,
                                                                                      child: Center(
                                                                                        child:
                                                                                            GetBuilder<
                                                                                              PlanController
                                                                                            >(
                                                                                              builder:
                                                                                                  (
                                                                                                    controller,
                                                                                                  ) {
                                                                                                    return GestureDetector(
                                                                                                      onTap: () async {
                                                                                                        if (userType ==
                                                                                                            "superAdmin") {
                                                                                                          Get.toNamed(
                                                                                                            '/createPlanPage',
                                                                                                            arguments: {
                                                                                                              'addOnsPlanName': plan.addOnsPlanName.toString(),
                                                                                                              'addOnsId': plan.addOnsPlanId.toString(),
                                                                                                              // 'planName':plan.planName.toString()
                                                                                                              'price': plan.price.toString(),
                                                                                                              'duration': plan.duration.toString(),
                                                                                                              'details': {
                                                                                                                'state': plan.details?.state,
                                                                                                                'district': plan.details?.district,
                                                                                                                'city': plan.details?.city,
                                                                                                                'area': plan.details?.area,
                                                                                                              },
                                                                                                              'features': plan.features,
                                                                                                              'selectedString': "AddOnsPlan",
                                                                                                              'userType': plan.userType,
                                                                                                            },
                                                                                                          );
                                                                                                        }
                                                                                                        if (userType !=
                                                                                                                "admin" &&
                                                                                                            userType !=
                                                                                                                "superAdmin") {
                                                                                                          var dates = calculatePlanDates(
                                                                                                            plan.duration.toString(),
                                                                                                          );
                                                                                                          print(
                                                                                                            dates["startDate"],
                                                                                                          );
                                                                                                          String startDate = dates["startDate"].toString();
                                                                                                          String endDate = dates["endDate"].toString();
                                                                                                          print(
                                                                                                            "user${userId}planiD${plan.addOnsPlanId.toString()} "
                                                                                                            "planName${planController.planNameController.text.toString()}start${startDate}end$endDate",
                                                                                                          );
                                                                                                          // await planController.createUserAddonsPlans(
                                                                                                          //   userId,
                                                                                                          //   plan.addOnsPlanId.toString(),
                                                                                                          //   plan.addOnsPlanName.toString(),
                                                                                                          //   startDate,endDate,
                                                                                                          //   context,
                                                                                                          // );
                                                                                                          double amount =
                                                                                                              plan.price !=
                                                                                                                  null
                                                                                                              ? double.parse(
                                                                                                                  plan.price!,
                                                                                                                )
                                                                                                              : 0.0;
                                                                                                          bool? isaddonsPlanActive;
                                                                                                          bool? isBasePlanActive;
                                                                                                          if (planController.checkPlanList.isNotEmpty) {
                                                                                                            final planDetails = planController.checkPlanList[0]["details"]?["plan"];

                                                                                                            if (planDetails !=
                                                                                                                null) {
                                                                                                              isBasePlanActive =
                                                                                                                  planDetails["basePlan"]?["isActive"] ??
                                                                                                                  false;
                                                                                                            } else {
                                                                                                              isBasePlanActive = false;
                                                                                                              isaddonsPlanActive = false;
                                                                                                            }
                                                                                                          }
                                                                                                          if (isBasePlanActive ==
                                                                                                              true) {
                                                                                                            final plan = planController.checkPlanList[0]["details"]?["plan"]?["addonsPlan"];
                                                                                                            isaddonsPlanActive =
                                                                                                                plan?["isActive"] ??
                                                                                                                false;
                                                                                                          }
                                                                                                          if (isBasePlanActive ==
                                                                                                                  true &&
                                                                                                              isaddonsPlanActive ==
                                                                                                                  true) {
                                                                                                            showSuccessDialog(
                                                                                                              context,
                                                                                                              title: "Alert",
                                                                                                              message: "Your plan is already activated. If you proceed, your plan will be upgraded and the old plan will be automatically deactivated.",
                                                                                                              onOkPressed: () {
                                                                                                                Get.toNamed(
                                                                                                                  '/paymentPage',
                                                                                                                  arguments: {
                                                                                                                    'userId': userId,
                                                                                                                    'planId': plan.addOnsPlanId.toString(),
                                                                                                                    'startDate': startDate,
                                                                                                                    'endDate': endDate,
                                                                                                                    'amount': amount,
                                                                                                                    'name': 'addonsPlan',
                                                                                                                    'planName': plan.addOnsPlanName.toString(),
                                                                                                                    'mobileNumber':
                                                                                                                        Api.userInfo.read(
                                                                                                                          'mobileNumber',
                                                                                                                        ) ??
                                                                                                                        "",
                                                                                                                    'email':
                                                                                                                        Api.userInfo.read(
                                                                                                                          'email',
                                                                                                                        ) ??
                                                                                                                        "",
                                                                                                                  },
                                                                                                                );
                                                                                                              },
                                                                                                            );
                                                                                                          } else if (isBasePlanActive ==
                                                                                                                  true &&
                                                                                                              isaddonsPlanActive ==
                                                                                                                  false) {
                                                                                                            Get.toNamed(
                                                                                                              '/paymentPage',
                                                                                                              arguments: {
                                                                                                                'userId': userId,
                                                                                                                'planId': plan.addOnsPlanId.toString(),
                                                                                                                'startDate': startDate,
                                                                                                                'endDate': endDate,
                                                                                                                'amount': amount,
                                                                                                                'name': 'addonsPlan',
                                                                                                                'planName': plan.addOnsPlanName.toString(),
                                                                                                                'mobileNumber':
                                                                                                                    Api.userInfo.read(
                                                                                                                      'mobileNumber',
                                                                                                                    ) ??
                                                                                                                    "",
                                                                                                                'email':
                                                                                                                    Api.userInfo.read(
                                                                                                                      'email',
                                                                                                                    ) ??
                                                                                                                    "",
                                                                                                              },
                                                                                                            );
                                                                                                          } else if (isBasePlanActive ==
                                                                                                                  true &&
                                                                                                              isaddonsPlanActive ==
                                                                                                                  false) {
                                                                                                            Get.toNamed(
                                                                                                              '/paymentPage',
                                                                                                              arguments: {
                                                                                                                'userId': userId,
                                                                                                                'planId': plan.addOnsPlanId.toString(),
                                                                                                                'startDate': startDate,
                                                                                                                'endDate': endDate,
                                                                                                                'amount': amount,
                                                                                                                'name': 'addonsPlan',
                                                                                                                'planName': plan.addOnsPlanName.toString(),
                                                                                                                'mobileNumber':
                                                                                                                    Api.userInfo.read(
                                                                                                                      'mobileNumber',
                                                                                                                    ) ??
                                                                                                                    "",
                                                                                                                'email':
                                                                                                                    Api.userInfo.read(
                                                                                                                      'email',
                                                                                                                    ) ??
                                                                                                                    "",
                                                                                                              },
                                                                                                            );
                                                                                                          } else if (isBasePlanActive ==
                                                                                                              false) {
                                                                                                            showSuccessDialog(
                                                                                                              context,
                                                                                                              title: "Alert",
                                                                                                              message: "Oops! Base plan not Activated.please activate base plan..",
                                                                                                              onOkPressed: () {},
                                                                                                            );
                                                                                                          }
                                                                                                          // else {
                                                                                                          //   Get.toNamed('/paymentPage',
                                                                                                          //       arguments: {'userId': userId,
                                                                                                          //         'planId': plan.addOnsPlanId.toString(),
                                                                                                          //         'startDate': startDate,
                                                                                                          //         'endDate': endDate,
                                                                                                          //         'amount': amount,
                                                                                                          //         'name': 'addonsPlan',
                                                                                                          //         'planName': plan.addOnsPlanName.toString(),
                                                                                                          //         'mobileNumber': Api.userInfo.read('mobileNumber') ?? "",
                                                                                                          //         'email': Api.userInfo.read('email') ?? "",
                                                                                                          //       });
                                                                                                          // }
                                                                                                        }
                                                                                                      },
                                                                                                      child: Container(
                                                                                                        decoration: BoxDecoration(
                                                                                                          borderRadius: BorderRadius.circular(
                                                                                                            10,
                                                                                                          ),
                                                                                                          gradient: const LinearGradient(
                                                                                                            colors: [
                                                                                                              AppColors.primary,
                                                                                                              AppColors.secondary,
                                                                                                            ],
                                                                                                            begin: Alignment.topLeft,
                                                                                                            end: Alignment.bottomRight,
                                                                                                          ),
                                                                                                        ),
                                                                                                        child: Padding(
                                                                                                          padding: const EdgeInsets.all(
                                                                                                            8.0,
                                                                                                          ),
                                                                                                          child: Text(
                                                                                                            Api.userInfo.read(
                                                                                                                      'userType',
                                                                                                                    ) ==
                                                                                                                    "superAdmin"
                                                                                                                ? 'Edit Plan'
                                                                                                                : "Buy Now",
                                                                                                            style: AppTextStyles.caption(
                                                                                                              context,
                                                                                                              color: AppColors.white,
                                                                                                            ),
                                                                                                          ),
                                                                                                        ),
                                                                                                      ),
                                                                                                    );
                                                                                                  },
                                                                                            ),
                                                                                      ),
                                                                                    );
                                                                                  },
                                                                            ),
                                                                        ],
                                                                      ),
                                                                    ),
                                                                  ),
                                                                ),
                                                              );
                                                            },
                                                      ),
                                                    ),
                                                  );
                                                },
                                              ),

                                              GetBuilder<PlanController>(
                                                builder: (controller) {
                                                  if (controller.isLoading &&
                                                      planController
                                                          .jobPlanList
                                                          .isEmpty) {
                                                    return _buildPlanShimmerList();
                                                  }
                                                  if (planController
                                                      .jobPlanList
                                                      .isEmpty) {
                                                    return buildEmptyState(
                                                      context,
                                                      message:
                                                          "No plans available",
                                                    );
                                                  }
                                                  return SingleChildScrollView(
                                                    child: AnimationLimiter(
                                                      child: ListView.builder(
                                                        itemCount:
                                                            planController
                                                                .jobPlanList
                                                                .length,
                                                        shrinkWrap: true,
                                                        physics:
                                                            const NeverScrollableScrollPhysics(),
                                                        itemBuilder:
                                                            (
                                                              BuildContext
                                                              context,
                                                              int index,
                                                            ) {
                                                              final plan =
                                                                  planController
                                                                      .jobPlanList[index];
                                                              selectPlan =
                                                                  selectedIndex ==
                                                                  index;
                                                              return AnimationConfiguration.staggeredList(
                                                                position: index,
                                                                duration:
                                                                    const Duration(
                                                                      milliseconds:
                                                                          1300,
                                                                    ),
                                                                child: SlideAnimation(
                                                                  verticalOffset:
                                                                      120.0,
                                                                  curve: Curves
                                                                      .easeOutBack,
                                                                  child: FadeInAnimation(
                                                                    child: GestureDetector(
                                                                      onTap: () {
                                                                        setState(() {
                                                                          selectedIndex =
                                                                              index;
                                                                        });
                                                                      },
                                                                      child: Stack(
                                                                        clipBehavior:
                                                                            Clip.none,
                                                                        children: [
                                                                          Padding(
                                                                            padding: const EdgeInsets.all(
                                                                              10.0,
                                                                            ),
                                                                            child: Card(
                                                                              elevation: 6,
                                                                              color: AppColors.white,
                                                                              child: Container(
                                                                                decoration: BoxDecoration(
                                                                                  color: AppColors.white,
                                                                                  borderRadius: BorderRadius.circular(
                                                                                    10,
                                                                                  ),
                                                                                  border: Border.all(
                                                                                    color:
                                                                                        //AppColors.primary,
                                                                                        selectPlan
                                                                                        ? AppColors.primary
                                                                                        : AppColors.grey,
                                                                                    width: 1.5,
                                                                                  ),
                                                                                  boxShadow: [
                                                                                    BoxShadow(
                                                                                      color: Colors.black.withValues(
                                                                                        alpha: 0.1,
                                                                                      ),
                                                                                      spreadRadius: 1,
                                                                                      blurRadius: 6,
                                                                                      offset: const Offset(
                                                                                        0,
                                                                                        3,
                                                                                      ),
                                                                                    ),
                                                                                  ],
                                                                                ),
                                                                                child: Padding(
                                                                                  padding: const EdgeInsets.all(
                                                                                    15.0,
                                                                                  ),
                                                                                  child: Column(
                                                                                    crossAxisAlignment: CrossAxisAlignment.start,
                                                                                    children: [
                                                                                      SizedBox(
                                                                                        height:
                                                                                            s *
                                                                                            0.04,
                                                                                      ),

                                                                                      Text(
                                                                                        "Great Place To Start",
                                                                                        style: AppTextStyles.caption(
                                                                                          context,
                                                                                          color: AppColors.grey,
                                                                                        ),
                                                                                      ),
                                                                                      SizedBox(
                                                                                        height:
                                                                                            s *
                                                                                            0.01,
                                                                                      ),
                                                                                      SizedBox(
                                                                                        height:
                                                                                            s *
                                                                                            0.23,
                                                                                        child: Row(
                                                                                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                                                                          children: [
                                                                                            Column(
                                                                                              crossAxisAlignment: CrossAxisAlignment.start,
                                                                                              children: [
                                                                                                Text(
                                                                                                  plan.jobPlanName ??
                                                                                                      "",
                                                                                                  style: AppTextStyles.body(
                                                                                                    context,
                                                                                                    color: AppColors.primary,
                                                                                                    fontWeight: FontWeight.bold,
                                                                                                  ),
                                                                                                ),
                                                                                                Text(
                                                                                                  "₹${plan.price ?? "0"}",
                                                                                                  style: AppTextStyles.body(
                                                                                                    context,
                                                                                                    color: AppColors.black,
                                                                                                    fontWeight: FontWeight.bold,
                                                                                                  ),
                                                                                                ),
                                                                                                Container(
                                                                                                  height:
                                                                                                      s *
                                                                                                      0.08,
                                                                                                  decoration: BoxDecoration(
                                                                                                    borderRadius: BorderRadius.circular(
                                                                                                      10,
                                                                                                    ),
                                                                                                    gradient: const LinearGradient(
                                                                                                      colors: [
                                                                                                        AppColors.primary,
                                                                                                        AppColors.secondary,
                                                                                                      ],
                                                                                                      begin: Alignment.topLeft,
                                                                                                      end: Alignment.bottomRight,
                                                                                                    ),
                                                                                                  ),
                                                                                                  child: Center(
                                                                                                    child: Padding(
                                                                                                      padding: const EdgeInsets.all(
                                                                                                        5.0,
                                                                                                      ),
                                                                                                      child: Text(
                                                                                                        "Valid Up to ${plan.duration ?? "0"} days",
                                                                                                        style: AppTextStyles.caption(
                                                                                                          context,
                                                                                                          color: Colors.white,
                                                                                                          fontWeight: FontWeight.normal,
                                                                                                        ),
                                                                                                      ),
                                                                                                    ),
                                                                                                  ),
                                                                                                ),
                                                                                              ],
                                                                                            ),
                                                                                            IconButton(
                                                                                              onPressed: () {},
                                                                                              icon: Icon(
                                                                                                Icons.bookmarks_rounded,
                                                                                                size:
                                                                                                    s *
                                                                                                    0.06,
                                                                                                color: AppColors.primary,
                                                                                              ),
                                                                                            ),
                                                                                            // Image.asset('assets/images/plan.png',scale: 0.05,height: s*0.05,width: s*0.09,)
                                                                                          ],
                                                                                        ),
                                                                                      ),
                                                                                      const Divider(
                                                                                        color: AppColors.grey,
                                                                                        thickness: 0.3,
                                                                                      ),
                                                                                      SizedBox(
                                                                                        height:
                                                                                            s *
                                                                                            0.01,
                                                                                      ),
                                                                                      Text(
                                                                                        planTypeDescription(
                                                                                          "JobPlan",
                                                                                        ),
                                                                                        style: AppTextStyles.caption(
                                                                                          context,
                                                                                          color: AppColors.black,
                                                                                        ),
                                                                                      ),
                                                                                      if (plan.features !=
                                                                                              null &&
                                                                                          plan.features!.isNotEmpty)
                                                                                        Column(
                                                                                          crossAxisAlignment: CrossAxisAlignment.start,
                                                                                          children: plan.features!.map(
                                                                                            (
                                                                                              f,
                                                                                            ) {
                                                                                              return Padding(
                                                                                                padding: const EdgeInsets.only(
                                                                                                  bottom: 4,
                                                                                                ),
                                                                                                child: Row(
                                                                                                  children: [
                                                                                                    Icon(
                                                                                                      Icons.check_circle,
                                                                                                      color: AppColors.primary,
                                                                                                      size:
                                                                                                          s *
                                                                                                          0.06,
                                                                                                    ),
                                                                                                    const SizedBox(
                                                                                                      width: 6,
                                                                                                    ),
                                                                                                    Expanded(
                                                                                                      child: Text(
                                                                                                        f,
                                                                                                      ),
                                                                                                    ),
                                                                                                  ],
                                                                                                ),
                                                                                              );
                                                                                            },
                                                                                          ).toList(),
                                                                                        ),
                                                                                    ],
                                                                                  ),
                                                                                ),
                                                                              ),
                                                                            ),
                                                                          ),
                                                                          if (selectPlan)
                                                                            GetBuilder<
                                                                              PlanController
                                                                            >(
                                                                              builder:
                                                                                  (
                                                                                    controller,
                                                                                  ) {
                                                                                    return Positioned(
                                                                                      top: 0,
                                                                                      left: 0,
                                                                                      right: 0,
                                                                                      child: Center(
                                                                                        child:
                                                                                            GetBuilder<
                                                                                              PlanController
                                                                                            >(
                                                                                              builder:
                                                                                                  (
                                                                                                    controller,
                                                                                                  ) {
                                                                                                    return GestureDetector(
                                                                                                      onTap: () async {
                                                                                                        if (userType ==
                                                                                                            "superAdmin") {
                                                                                                          Get.toNamed(
                                                                                                            '/createPlanPage',
                                                                                                            arguments: {
                                                                                                              'jobPlanName': plan.jobPlanName.toString(),
                                                                                                              'jobPlansId': plan.jobPlansId.toString(),
                                                                                                              // 'planName':plan.planName.toString()
                                                                                                              'price': plan.price.toString(),
                                                                                                              'duration': plan.duration.toString(),
                                                                                                              'details': {
                                                                                                                'state': plan.details?.state,
                                                                                                                'district': plan.details?.district,
                                                                                                                'city': plan.details?.city,
                                                                                                                'area': plan.details?.area,
                                                                                                              },
                                                                                                              'features': plan.features,
                                                                                                              'selectedString': "JobPlan",
                                                                                                              'userType': plan.userType,
                                                                                                            },
                                                                                                          );
                                                                                                          planController.getJobPlansList(
                                                                                                            userType,
                                                                                                            context,
                                                                                                          );
                                                                                                        }
                                                                                                        if (userType !=
                                                                                                                "admin" &&
                                                                                                            userType !=
                                                                                                                "superAdmin") {
                                                                                                          var dates = calculatePlanDates(
                                                                                                            plan.duration.toString(),
                                                                                                          );
                                                                                                          print(
                                                                                                            dates["startDate"],
                                                                                                          );
                                                                                                          print(
                                                                                                            "duration${plan.duration.toString()}",
                                                                                                          );
                                                                                                          print(
                                                                                                            "endDate ${dates["endDate"]}",
                                                                                                          );
                                                                                                          String startDate = dates["startDate"].toString();
                                                                                                          String endDate = dates["endDate"].toString();
                                                                                                          print(
                                                                                                            "user${userId}planiD${plan.jobPlansId.toString()}"
                                                                                                            "planName${planController.planNameController.text.toString()}start${startDate}end$endDate",
                                                                                                          );
                                                                                                          // await planController.createUserJobPlans(
                                                                                                          //   userId,
                                                                                                          //   plan.jobPlansId.toString(),
                                                                                                          //   plan.jobPlanName.toString(),
                                                                                                          //   startDate,endDate,
                                                                                                          //   context,
                                                                                                          // );
                                                                                                          bool? isJobActive;
                                                                                                          bool? isBasePlanActive;
                                                                                                          if (planController.checkPlanList.isNotEmpty) {
                                                                                                            final planDetails = planController.checkPlanList[0]["details"]?["plan"];
                                                                                                            isJobActive =
                                                                                                                planDetails?["jobPlan"]?["isActive"] ??
                                                                                                                false;
                                                                                                            if (planDetails !=
                                                                                                                null) {
                                                                                                              isBasePlanActive =
                                                                                                                  planDetails["basePlan"]?["isActive"] ??
                                                                                                                  false;
                                                                                                            } else {
                                                                                                              isBasePlanActive = false;
                                                                                                            }
                                                                                                          } // );
                                                                                                          if (isJobActive ==
                                                                                                                  true &&
                                                                                                              isBasePlanActive ==
                                                                                                                  true) {
                                                                                                            showSuccessDialog(
                                                                                                              context,
                                                                                                              title: "Alert",
                                                                                                              message: "Your plan is already activated. If you proceed, your plan will be upgraded and the old plan will be automatically deactivated",
                                                                                                              onOkPressed: () {
                                                                                                                double amount =
                                                                                                                    plan.price !=
                                                                                                                        null
                                                                                                                    ? double.parse(
                                                                                                                        plan.price!,
                                                                                                                      )
                                                                                                                    : 0.0;
                                                                                                                Get.toNamed(
                                                                                                                  '/paymentPage',
                                                                                                                  arguments: {
                                                                                                                    'userId': userId,
                                                                                                                    'planId': plan.jobPlansId.toString(),
                                                                                                                    'startDate': startDate,
                                                                                                                    'endDate': endDate,
                                                                                                                    'amount': amount,
                                                                                                                    'name': 'jobPlan',
                                                                                                                    'planName': plan.jobPlanName.toString(),
                                                                                                                    'mobileNumber':
                                                                                                                        Api.userInfo.read(
                                                                                                                          'mobileNumber',
                                                                                                                        ) ??
                                                                                                                        "",
                                                                                                                    'email':
                                                                                                                        Api.userInfo.read(
                                                                                                                          'email',
                                                                                                                        ) ??
                                                                                                                        "",
                                                                                                                  },
                                                                                                                );
                                                                                                              },
                                                                                                            );
                                                                                                          }
                                                                                                          if (isJobActive ==
                                                                                                                  false &&
                                                                                                              isBasePlanActive ==
                                                                                                                  true) {
                                                                                                            double amount =
                                                                                                                plan.price !=
                                                                                                                    null
                                                                                                                ? double.parse(
                                                                                                                    plan.price!,
                                                                                                                  )
                                                                                                                : 0.0;
                                                                                                            Get.toNamed(
                                                                                                              '/paymentPage',
                                                                                                              arguments: {
                                                                                                                'userId': userId,
                                                                                                                'planId': plan.jobPlansId.toString(),
                                                                                                                'startDate': startDate,
                                                                                                                'endDate': endDate,
                                                                                                                'amount': amount,
                                                                                                                'name': 'jobPlan',
                                                                                                                'planName': plan.jobPlanName.toString(),
                                                                                                                'mobileNumber':
                                                                                                                    Api.userInfo.read(
                                                                                                                      'mobileNumber',
                                                                                                                    ) ??
                                                                                                                    "",
                                                                                                                'email':
                                                                                                                    Api.userInfo.read(
                                                                                                                      'email',
                                                                                                                    ) ??
                                                                                                                    "",
                                                                                                              },
                                                                                                            );
                                                                                                          } else if (isBasePlanActive ==
                                                                                                              false) {
                                                                                                            showSuccessDialog(
                                                                                                              context,
                                                                                                              title: "Alert",
                                                                                                              message: "Oops! Base plan not Activated.please activate base plan..",
                                                                                                              onOkPressed: () {},
                                                                                                            );
                                                                                                          }
                                                                                                          //         else {
                                                                                                          //           double amount = plan.price != null ? double.parse(plan.price!) : 0.0;
                                                                                                          //           Get.toNamed('/paymentPage',arguments: {
                                                                                                          //             'userId':userId,
                                                                                                          //             'planId':plan.jobPlansId.toString(),
                                                                                                          //             'startDate':startDate,'endDate':endDate,
                                                                                                          //             'amount': amount,
                                                                                                          //             'name': 'jobPlan',
                                                                                                          //             'planName': plan.jobPlanName.toString(),
                                                                                                          //             'mobileNumber': Api.userInfo.read('mobileNumber') ?? "",
                                                                                                          //             'email': Api.userInfo.read('email') ?? "",});
                                                                                                          // }
                                                                                                        }
                                                                                                      },
                                                                                                      child: Container(
                                                                                                        decoration: BoxDecoration(
                                                                                                          borderRadius: BorderRadius.circular(
                                                                                                            10,
                                                                                                          ),
                                                                                                          gradient: const LinearGradient(
                                                                                                            colors: [
                                                                                                              AppColors.primary,
                                                                                                              AppColors.secondary,
                                                                                                            ],
                                                                                                            begin: Alignment.topLeft,
                                                                                                            end: Alignment.bottomRight,
                                                                                                          ),
                                                                                                        ),
                                                                                                        child: Padding(
                                                                                                          padding: const EdgeInsets.all(
                                                                                                            8.0,
                                                                                                          ),
                                                                                                          child: Text(
                                                                                                            Api.userInfo.read(
                                                                                                                      'userType',
                                                                                                                    ) ==
                                                                                                                    "superAdmin"
                                                                                                                ? 'Edit Plan'
                                                                                                                : "Buy Now",
                                                                                                            style: AppTextStyles.caption(
                                                                                                              context,
                                                                                                              color: AppColors.white,
                                                                                                            ),
                                                                                                          ),
                                                                                                        ),
                                                                                                      ),
                                                                                                    );
                                                                                                  },
                                                                                            ),
                                                                                      ),
                                                                                    );
                                                                                  },
                                                                            ),
                                                                        ],
                                                                      ),
                                                                    ),
                                                                  ),
                                                                ),
                                                              );
                                                            },
                                                      ),
                                                    ),
                                                  );
                                                },
                                              ),
                                              GetBuilder<PlanController>(
                                                builder: (controller) {
                                                  if (controller.isLoading &&
                                                      planController
                                                          .webinarPlanList
                                                          .isEmpty) {
                                                    return _buildPlanShimmerList();
                                                  }
                                                  if (planController
                                                      .webinarPlanList
                                                      .isEmpty) {
                                                    return buildEmptyState(
                                                      context,
                                                      message:
                                                          "No plans available",
                                                    );
                                                  }
                                                  return SingleChildScrollView(
                                                    child: AnimationLimiter(
                                                      child: ListView.builder(
                                                        itemCount:
                                                            planController
                                                                .webinarPlanList
                                                                .length,
                                                        shrinkWrap: true,
                                                        physics:
                                                            const NeverScrollableScrollPhysics(),
                                                        itemBuilder:
                                                            (
                                                              BuildContext
                                                              context,
                                                              int index,
                                                            ) {
                                                              final plan =
                                                                  planController
                                                                      .webinarPlanList[index];
                                                              selectPlan =
                                                                  selectedIndex ==
                                                                  index;
                                                              return GestureDetector(
                                                                onTap: () {
                                                                  setState(() {
                                                                    selectedIndex =
                                                                        index;
                                                                  });
                                                                },
                                                                child: AnimationConfiguration.staggeredList(
                                                                  position:
                                                                      index,
                                                                  duration:
                                                                      const Duration(
                                                                        milliseconds:
                                                                            1300,
                                                                      ),
                                                                  child: SlideAnimation(
                                                                    verticalOffset:
                                                                        120.0,
                                                                    curve: Curves
                                                                        .easeOutBack,
                                                                    child: FadeInAnimation(
                                                                      child: Stack(
                                                                        clipBehavior:
                                                                            Clip.none,
                                                                        children: [
                                                                          Padding(
                                                                            padding: const EdgeInsets.all(
                                                                              10.0,
                                                                            ),
                                                                            child: Card(
                                                                              elevation: 6,
                                                                              color: AppColors.white,
                                                                              child: Container(
                                                                                decoration: BoxDecoration(
                                                                                  color: AppColors.white,
                                                                                  borderRadius: BorderRadius.circular(
                                                                                    10,
                                                                                  ),
                                                                                  border: Border.all(
                                                                                    color: selectPlan
                                                                                        ? AppColors.primary
                                                                                        : AppColors.grey,
                                                                                    width: 1.5,
                                                                                  ),
                                                                                  boxShadow: [
                                                                                    BoxShadow(
                                                                                      color: Colors.black.withValues(
                                                                                        alpha: 0.1,
                                                                                      ),
                                                                                      spreadRadius: 1,
                                                                                      blurRadius: 6,
                                                                                      offset: const Offset(
                                                                                        0,
                                                                                        3,
                                                                                      ),
                                                                                    ),
                                                                                  ],
                                                                                ),
                                                                                child: Padding(
                                                                                  padding: const EdgeInsets.all(
                                                                                    15.0,
                                                                                  ),
                                                                                  child: Column(
                                                                                    crossAxisAlignment: CrossAxisAlignment.start,
                                                                                    children: [
                                                                                      SizedBox(
                                                                                        height:
                                                                                            s *
                                                                                            0.04,
                                                                                      ),

                                                                                      Text(
                                                                                        "Great Place To Start",
                                                                                        style: AppTextStyles.caption(
                                                                                          context,
                                                                                          color: AppColors.grey,
                                                                                        ),
                                                                                      ),
                                                                                      SizedBox(
                                                                                        height:
                                                                                            s *
                                                                                            0.01,
                                                                                      ),
                                                                                      SizedBox(
                                                                                        height:
                                                                                            s *
                                                                                            0.23,
                                                                                        child: Row(
                                                                                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                                                                          children: [
                                                                                            Column(
                                                                                              crossAxisAlignment: CrossAxisAlignment.start,
                                                                                              children: [
                                                                                                Text(
                                                                                                  plan.webinarPlanName ??
                                                                                                      "",
                                                                                                  style: AppTextStyles.body(
                                                                                                    context,
                                                                                                    color: AppColors.primary,
                                                                                                    fontWeight: FontWeight.bold,
                                                                                                  ),
                                                                                                ),
                                                                                                Text(
                                                                                                  "₹${plan.price ?? "0"}",
                                                                                                  style: AppTextStyles.body(
                                                                                                    context,
                                                                                                    color: AppColors.black,
                                                                                                    fontWeight: FontWeight.bold,
                                                                                                  ),
                                                                                                ),
                                                                                                Container(
                                                                                                  height:
                                                                                                      s *
                                                                                                      0.08,
                                                                                                  decoration: BoxDecoration(
                                                                                                    gradient: const LinearGradient(
                                                                                                      colors: [
                                                                                                        AppColors.primary,
                                                                                                        AppColors.secondary,
                                                                                                      ],
                                                                                                      begin: Alignment.topLeft,
                                                                                                      end: Alignment.bottomRight,
                                                                                                    ),
                                                                                                    borderRadius: BorderRadius.circular(
                                                                                                      10,
                                                                                                    ),
                                                                                                  ),
                                                                                                  child: Center(
                                                                                                    child: Padding(
                                                                                                      padding: const EdgeInsets.all(
                                                                                                        5.0,
                                                                                                      ),
                                                                                                      child: Text(
                                                                                                        "Valid Up to ${plan.duration ?? "0"} days",
                                                                                                        style: AppTextStyles.caption(
                                                                                                          context,
                                                                                                          color: Colors.white,
                                                                                                          fontWeight: FontWeight.normal,
                                                                                                        ),
                                                                                                      ),
                                                                                                    ),
                                                                                                  ),
                                                                                                ),
                                                                                              ],
                                                                                            ),
                                                                                            IconButton(
                                                                                              onPressed: () {},
                                                                                              icon: Icon(
                                                                                                Icons.bookmarks_rounded,
                                                                                                size:
                                                                                                    s *
                                                                                                    0.06,
                                                                                                color: AppColors.primary,
                                                                                              ),
                                                                                            ),
                                                                                            // Image.asset('assets/images/plan.png',scale: 0.05,height: s*0.05,width: s*0.09,)
                                                                                          ],
                                                                                        ),
                                                                                      ),
                                                                                      const Divider(
                                                                                        color: AppColors.grey,
                                                                                        thickness: 0.3,
                                                                                      ),
                                                                                      SizedBox(
                                                                                        height:
                                                                                            s *
                                                                                            0.01,
                                                                                      ),
                                                                                      Text(
                                                                                        planTypeDescription(
                                                                                          "WebinarPlan",
                                                                                        ),
                                                                                        style: AppTextStyles.caption(
                                                                                          context,
                                                                                          color: AppColors.black,
                                                                                        ),
                                                                                      ),
                                                                                      //   if (plan.details != null && plan.details!.isNotEmpty)
                                                                                      //     Column(
                                                                                      //       crossAxisAlignment: CrossAxisAlignment.start,
                                                                                      //       children: plan.details!.map((f) {
                                                                                      //         return Padding(
                                                                                      //           padding: const EdgeInsets.only(bottom: 4),
                                                                                      //           child: Row(
                                                                                      //             children: [
                                                                                      //               Icon(Icons.check_circle, color: AppColors.primary,size: s*0.06,),
                                                                                      //               const SizedBox(width: 6),
                                                                                      //               Expanded(child: Text(f)),
                                                                                      //             ],
                                                                                      //           ),
                                                                                      //         );
                                                                                      //       }).toList(),
                                                                                      //     )
                                                                                    ],
                                                                                  ),
                                                                                ),
                                                                              ),
                                                                            ),
                                                                          ),
                                                                          if (selectPlan)
                                                                            GetBuilder<
                                                                              PlanController
                                                                            >(
                                                                              builder:
                                                                                  (
                                                                                    controller,
                                                                                  ) {
                                                                                    return Positioned(
                                                                                      top: 0,
                                                                                      left: 0,
                                                                                      right: 0,
                                                                                      child: Center(
                                                                                        child:
                                                                                            GetBuilder<
                                                                                              PlanController
                                                                                            >(
                                                                                              builder:
                                                                                                  (
                                                                                                    controller,
                                                                                                  ) {
                                                                                                    return GestureDetector(
                                                                                                      onTap: () async {
                                                                                                        if (userType ==
                                                                                                            "superAdmin") {
                                                                                                          Get.toNamed(
                                                                                                            '/createPlanPage',
                                                                                                            arguments: {
                                                                                                              'webinarPlanName': plan.webinarPlanName.toString(),
                                                                                                              'webinarPlanId': plan.webinarPlanId.toString(),
                                                                                                              // 'planName':plan.planName.toString()
                                                                                                              'price': plan.price.toString(),
                                                                                                              'markPrice': plan.details['markPrice'].toString(),
                                                                                                              'duration': plan.duration.toString(),
                                                                                                              'details': {
                                                                                                                // 'state': plan.details?.state,
                                                                                                                // 'district': plan.details?.district,
                                                                                                                // 'city': plan.details?.city,
                                                                                                                // 'area': plan.details?.area,
                                                                                                              },
                                                                                                              // 'features': plan.features,
                                                                                                              'selectedString': "WebinarPlan",
                                                                                                              'userType': plan.userType,
                                                                                                            },
                                                                                                          );
                                                                                                          await planController.getWebinarPlansList(
                                                                                                            userType,
                                                                                                            context,
                                                                                                          );
                                                                                                        }
                                                                                                        if (userType !=
                                                                                                                "admin" &&
                                                                                                            userType !=
                                                                                                                "superAdmin") {
                                                                                                          var dates = calculatePlanDates(
                                                                                                            plan.duration.toString(),
                                                                                                          );
                                                                                                          print(
                                                                                                            dates["startDate"],
                                                                                                          );
                                                                                                          print(
                                                                                                            "duration${plan.duration.toString()}",
                                                                                                          );
                                                                                                          print(
                                                                                                            "endDate ${dates["endDate"]}",
                                                                                                          );
                                                                                                          String startDate = dates["startDate"].toString();
                                                                                                          String endDate = dates["endDate"].toString();
                                                                                                          print(
                                                                                                            "user${userId}planiD${plan.webinarPlanId.toString()}"
                                                                                                            "planName${planController.planNameController.text.toString()}start${startDate}end$endDate",
                                                                                                          );
                                                                                                          // await planController.createUserWebinarPlans(
                                                                                                          //   userId,
                                                                                                          //   plan.webinarPlanId.toString(),
                                                                                                          //   plan.webinarPlanName.toString(),
                                                                                                          //   startDate,endDate,
                                                                                                          //   context,
                                                                                                          bool? isWebinarActive;
                                                                                                          bool? isBasePlanActive;
                                                                                                          if (planController.checkPlanList.isNotEmpty) {
                                                                                                            final planDetails = planController.checkPlanList[0]["details"]?["plan"];
                                                                                                            isWebinarActive =
                                                                                                                planDetails["webinarPlan"]?["isActive"] ??
                                                                                                                false;
                                                                                                            if (planDetails !=
                                                                                                                null) {
                                                                                                              isBasePlanActive =
                                                                                                                  planDetails["basePlan"]?["isActive"] ??
                                                                                                                  false;
                                                                                                            } else {
                                                                                                              isBasePlanActive = false;
                                                                                                            }
                                                                                                          }
                                                                                                          if (isWebinarActive ==
                                                                                                                  true &&
                                                                                                              isBasePlanActive ==
                                                                                                                  true) {
                                                                                                            showSuccessDialog(
                                                                                                              context,
                                                                                                              title: "Alert",
                                                                                                              message: "Your plan is already activated. If you proceed, your plan will be upgraded and the old plan will be automatically deactivated",
                                                                                                              onOkPressed: () {
                                                                                                                double amount = double.parse(
                                                                                                                  plan.price,
                                                                                                                );
                                                                                                                Get.toNamed(
                                                                                                                  '/paymentPage',
                                                                                                                  arguments: {
                                                                                                                    'userId': userId,
                                                                                                                    'planId': plan.webinarPlanId.toString(),
                                                                                                                    'startDate': startDate,
                                                                                                                    'endDate': endDate,
                                                                                                                    'amount': amount,
                                                                                                                    'name': 'webinarPlan',
                                                                                                                    'planName': plan.webinarPlanName.toString(),
                                                                                                                    'mobileNumber':
                                                                                                                        Api.userInfo.read(
                                                                                                                          'mobileNumber',
                                                                                                                        ) ??
                                                                                                                        "",
                                                                                                                    'email':
                                                                                                                        Api.userInfo.read(
                                                                                                                          'email',
                                                                                                                        ) ??
                                                                                                                        "",
                                                                                                                  },
                                                                                                                );
                                                                                                              },
                                                                                                            );
                                                                                                          } else if (isWebinarActive ==
                                                                                                                  false &&
                                                                                                              isBasePlanActive ==
                                                                                                                  true) {
                                                                                                            double amount = double.parse(
                                                                                                              plan.price,
                                                                                                            );
                                                                                                            Get.toNamed(
                                                                                                              '/paymentPage',
                                                                                                              arguments: {
                                                                                                                'userId': userId,
                                                                                                                'planId': plan.webinarPlanId.toString(),
                                                                                                                'startDate': startDate,
                                                                                                                'endDate': endDate,
                                                                                                                'amount': amount,
                                                                                                                'name': 'webinarPlan',
                                                                                                                'planName': plan.webinarPlanName.toString(),
                                                                                                                'mobileNumber':
                                                                                                                    Api.userInfo.read(
                                                                                                                      'mobileNumber',
                                                                                                                    ) ??
                                                                                                                    "",
                                                                                                                'email':
                                                                                                                    Api.userInfo.read(
                                                                                                                      'email',
                                                                                                                    ) ??
                                                                                                                    "",
                                                                                                              },
                                                                                                            );
                                                                                                          } else if (isBasePlanActive ==
                                                                                                              false) {
                                                                                                            showSuccessDialog(
                                                                                                              context,
                                                                                                              title: "Alert",
                                                                                                              message: "Oops! Base plan not Activated.please activate base plan..",
                                                                                                              onOkPressed: () {},
                                                                                                            );
                                                                                                          }

                                                                                                          // else {
                                                                                                          //   double amount = plan
                                                                                                          //       .price != null ? double.parse(plan.price!) : 0.0;
                                                                                                          //   Get.toNamed('/paymentPage',
                                                                                                          //       arguments: {
                                                                                                          //         'userId': userId,
                                                                                                          //         'planId': plan
                                                                                                          //             .webinarPlanId
                                                                                                          //             .toString(),
                                                                                                          //         'startDate': startDate,
                                                                                                          //         'endDate': endDate,
                                                                                                          //         'amount': amount,
                                                                                                          //         'name': 'webinarPlan',
                                                                                                          //         'planName': plan
                                                                                                          //             .webinarPlanName
                                                                                                          //             .toString(),
                                                                                                          //         'mobileNumber': Api
                                                                                                          //             .userInfo
                                                                                                          //             .read(
                                                                                                          //             'mobileNumber') ??
                                                                                                          //             "",
                                                                                                          //         'email': Api
                                                                                                          //             .userInfo
                                                                                                          //             .read(
                                                                                                          //             'email') ??
                                                                                                          //             "",
                                                                                                          //       });
                                                                                                          // }
                                                                                                        }
                                                                                                      },
                                                                                                      child: Container(
                                                                                                        decoration: BoxDecoration(
                                                                                                          borderRadius: BorderRadius.circular(
                                                                                                            10,
                                                                                                          ),
                                                                                                          gradient: const LinearGradient(
                                                                                                            colors: [
                                                                                                              AppColors.primary,
                                                                                                              AppColors.secondary,
                                                                                                            ],
                                                                                                            begin: Alignment.topLeft,
                                                                                                            end: Alignment.bottomRight,
                                                                                                          ),
                                                                                                        ),
                                                                                                        child: Padding(
                                                                                                          padding: const EdgeInsets.all(
                                                                                                            8.0,
                                                                                                          ),
                                                                                                          child: Text(
                                                                                                            Api.userInfo.read(
                                                                                                                      'userType',
                                                                                                                    ) ==
                                                                                                                    "superAdmin"
                                                                                                                ? 'Edit Plan'
                                                                                                                : "Buy Now",
                                                                                                            style: AppTextStyles.caption(
                                                                                                              context,
                                                                                                              color: AppColors.white,
                                                                                                            ),
                                                                                                          ),
                                                                                                        ),
                                                                                                      ),
                                                                                                    );
                                                                                                  },
                                                                                            ),
                                                                                      ),
                                                                                    );
                                                                                  },
                                                                            ),
                                                                        ],
                                                                      ),
                                                                    ),
                                                                  ),
                                                                ),
                                                              );
                                                            },
                                                      ),
                                                    ),
                                                  );
                                                },
                                              ),
                                              GetBuilder<PlanController>(
                                                builder: (controller) {
                                                  if (controller.isLoading &&
                                                      planController
                                                          .postImagePlanList
                                                          .isEmpty) {
                                                    return _buildPlanShimmerList();
                                                  }
                                                  if (planController
                                                      .postImagePlanList
                                                      .isEmpty) {
                                                    return buildEmptyState(
                                                      context,
                                                      message:
                                                          "No plans available",
                                                    );
                                                  }
                                                  return SingleChildScrollView(
                                                    child: AnimationLimiter(
                                                      child: ListView.builder(
                                                        itemCount: planController
                                                            .postImagePlanList
                                                            .length,
                                                        shrinkWrap: true,
                                                        physics:
                                                            const NeverScrollableScrollPhysics(),
                                                        itemBuilder:
                                                            (
                                                              BuildContext
                                                              context,
                                                              int index,
                                                            ) {
                                                              final plan =
                                                                  planController
                                                                      .postImagePlanList[index];
                                                              selectPlan =
                                                                  selectedIndex ==
                                                                  index;
                                                              return AnimationConfiguration.staggeredList(
                                                                position: index,
                                                                duration:
                                                                    const Duration(
                                                                      milliseconds:
                                                                          1300,
                                                                    ),
                                                                child: SlideAnimation(
                                                                  verticalOffset:
                                                                      120.0,
                                                                  curve: Curves
                                                                      .easeOutBack,
                                                                  child: FadeInAnimation(
                                                                    child: GestureDetector(
                                                                      onTap: () {
                                                                        setState(() {
                                                                          selectedIndex =
                                                                              index;
                                                                        });
                                                                      },
                                                                      child: Stack(
                                                                        clipBehavior:
                                                                            Clip.none,
                                                                        children: [
                                                                          Padding(
                                                                            padding: const EdgeInsets.all(
                                                                              10.0,
                                                                            ),
                                                                            child: Card(
                                                                              elevation: 6,
                                                                              color: AppColors.white,
                                                                              child: Container(
                                                                                decoration: BoxDecoration(
                                                                                  color: AppColors.white,
                                                                                  borderRadius: BorderRadius.circular(
                                                                                    10,
                                                                                  ),
                                                                                  border: Border.all(
                                                                                    color: selectPlan
                                                                                        ? AppColors.primary
                                                                                        : AppColors.grey,
                                                                                    width: 1.5,
                                                                                  ),
                                                                                  boxShadow: [
                                                                                    BoxShadow(
                                                                                      color: Colors.black.withValues(
                                                                                        alpha: 0.1,
                                                                                      ),
                                                                                      spreadRadius: 1,
                                                                                      blurRadius: 6,
                                                                                      offset: const Offset(
                                                                                        0,
                                                                                        3,
                                                                                      ),
                                                                                    ),
                                                                                  ],
                                                                                ),
                                                                                child: Padding(
                                                                                  padding: const EdgeInsets.all(
                                                                                    15.0,
                                                                                  ),
                                                                                  child: Column(
                                                                                    crossAxisAlignment: CrossAxisAlignment.start,
                                                                                    children: [
                                                                                      SizedBox(
                                                                                        height:
                                                                                            s *
                                                                                            0.04,
                                                                                      ),

                                                                                      Text(
                                                                                        "Great Place To Start",
                                                                                        style: AppTextStyles.caption(
                                                                                          context,
                                                                                          color: AppColors.grey,
                                                                                        ),
                                                                                      ),
                                                                                      SizedBox(
                                                                                        height:
                                                                                            s *
                                                                                            0.01,
                                                                                      ),
                                                                                      SizedBox(
                                                                                        height:
                                                                                            s *
                                                                                            0.23,
                                                                                        child: Row(
                                                                                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                                                                          children: [
                                                                                            Column(
                                                                                              crossAxisAlignment: CrossAxisAlignment.start,
                                                                                              children: [
                                                                                                Text(
                                                                                                  plan.postPlanName ??
                                                                                                      "",
                                                                                                  style: AppTextStyles.body(
                                                                                                    context,
                                                                                                    color: AppColors.primary,
                                                                                                    fontWeight: FontWeight.bold,
                                                                                                  ),
                                                                                                ),
                                                                                                Text(
                                                                                                  "₹${plan.price ?? "0"}",
                                                                                                  style: AppTextStyles.body(
                                                                                                    context,
                                                                                                    color: AppColors.black,
                                                                                                    fontWeight: FontWeight.bold,
                                                                                                  ),
                                                                                                ),
                                                                                                Container(
                                                                                                  height:
                                                                                                      s *
                                                                                                      0.08,
                                                                                                  decoration: BoxDecoration(
                                                                                                    gradient: const LinearGradient(
                                                                                                      colors: [
                                                                                                        AppColors.primary,
                                                                                                        AppColors.secondary,
                                                                                                      ],
                                                                                                      begin: Alignment.topLeft,
                                                                                                      end: Alignment.bottomRight,
                                                                                                    ),
                                                                                                    borderRadius: BorderRadius.circular(
                                                                                                      10,
                                                                                                    ),
                                                                                                  ),
                                                                                                  child: Center(
                                                                                                    child: Padding(
                                                                                                      padding: const EdgeInsets.all(
                                                                                                        5.0,
                                                                                                      ),
                                                                                                      child: Text(
                                                                                                        "Valid Up to ${plan.duration ?? "0"} days",
                                                                                                        style: AppTextStyles.caption(
                                                                                                          context,
                                                                                                          color: Colors.white,
                                                                                                          fontWeight: FontWeight.normal,
                                                                                                        ),
                                                                                                      ),
                                                                                                    ),
                                                                                                  ),
                                                                                                ),
                                                                                              ],
                                                                                            ),
                                                                                            IconButton(
                                                                                              onPressed: () {},
                                                                                              icon: Icon(
                                                                                                Icons.bookmarks_rounded,
                                                                                                size:
                                                                                                    s *
                                                                                                    0.06,
                                                                                                color: AppColors.primary,
                                                                                              ),
                                                                                            ),
                                                                                            // Image.asset('assets/images/plan.png',scale: 0.05,height: s*0.05,width: s*0.09,)
                                                                                          ],
                                                                                        ),
                                                                                      ),
                                                                                      const Divider(
                                                                                        color: AppColors.grey,
                                                                                        thickness: 0.3,
                                                                                      ),
                                                                                      SizedBox(
                                                                                        height:
                                                                                            s *
                                                                                            0.01,
                                                                                      ),
                                                                                      Text(
                                                                                        planTypeDescription(
                                                                                          "PostImagePlan",
                                                                                        ),
                                                                                        style: AppTextStyles.caption(
                                                                                          context,
                                                                                          color: AppColors.black,
                                                                                        ),
                                                                                      ),
                                                                                      //   if (plan.details != null && plan.details!.isNotEmpty)
                                                                                      //     Column(
                                                                                      //       crossAxisAlignment: CrossAxisAlignment.start,
                                                                                      //       children: plan.details!.map((f) {
                                                                                      //         return Padding(
                                                                                      //           padding: const EdgeInsets.only(bottom: 4),
                                                                                      //           child: Row(
                                                                                      //             children: [
                                                                                      //               Icon(Icons.check_circle, color: AppColors.primary,size: s*0.06,),
                                                                                      //               const SizedBox(width: 6),
                                                                                      //               Expanded(child: Text(f)),
                                                                                      //             ],
                                                                                      //           ),
                                                                                      //         );
                                                                                      //       }).toList(),
                                                                                      //     )
                                                                                    ],
                                                                                  ),
                                                                                ),
                                                                              ),
                                                                            ),
                                                                          ),
                                                                          if (selectPlan)
                                                                            GetBuilder<
                                                                              PlanController
                                                                            >(
                                                                              builder:
                                                                                  (
                                                                                    controller,
                                                                                  ) {
                                                                                    return Positioned(
                                                                                      top: 0,
                                                                                      left: 0,
                                                                                      right: 0,
                                                                                      child: Center(
                                                                                        child:
                                                                                            GetBuilder<
                                                                                              PlanController
                                                                                            >(
                                                                                              builder:
                                                                                                  (
                                                                                                    controller,
                                                                                                  ) {
                                                                                                    return GestureDetector(
                                                                                                      onTap: () async {
                                                                                                        if (userType ==
                                                                                                            "superAdmin") {
                                                                                                          print(
                                                                                                            'dfid${plan.postImagesPlanId.toString()}name${plan.postPlanName.toString()}price${plan.price.toString()}dura${plan.duration.toString()}',
                                                                                                          );
                                                                                                          double amount = double.parse(
                                                                                                            plan.price,
                                                                                                          );

                                                                                                          Get.toNamed(
                                                                                                            '/createPlanPage',
                                                                                                            arguments: {
                                                                                                              'postPlanName': plan.postPlanName.toString(),
                                                                                                              'postImagesPlanId': plan.postImagesPlanId.toString(),
                                                                                                              'price': plan.price.toString(),
                                                                                                              'duration': plan.duration.toString(),
                                                                                                              'details':
                                                                                                                  plan.details ??
                                                                                                                  {},
                                                                                                              // 'features': plan.features,
                                                                                                              'selectedString': "PostImagePlan",
                                                                                                              'userType': plan.userType,
                                                                                                            },
                                                                                                          );
                                                                                                          planController.getPostImagePlanList(
                                                                                                            userType,
                                                                                                            context,
                                                                                                          );
                                                                                                        }
                                                                                                        if (userType !=
                                                                                                                "admin" &&
                                                                                                            userType !=
                                                                                                                "superAdmin") {
                                                                                                          var dates = calculatePlanDates(
                                                                                                            plan.duration.toString(),
                                                                                                          );
                                                                                                          print(
                                                                                                            dates["startDate"],
                                                                                                          );
                                                                                                          print(
                                                                                                            "duration${plan.duration.toString()}",
                                                                                                          );
                                                                                                          print(
                                                                                                            "endDate ${dates["endDate"]}",
                                                                                                          );
                                                                                                          String startDate = dates["startDate"].toString();
                                                                                                          String endDate = dates["endDate"].toString();
                                                                                                          print(
                                                                                                            "user${userId}plan id${plan.postImagesPlanId.toString()}"
                                                                                                            "planName${planController.planNameController.text.toString()}start${startDate}end$endDate",
                                                                                                          );

                                                                                                          bool? isposterPlanActive;
                                                                                                          bool? isBasePlanActive;
                                                                                                          if (planController.checkPlanList.isNotEmpty) {
                                                                                                            final planDetails = planController.checkPlanList[0]["details"]?["plan"];
                                                                                                            isposterPlanActive =
                                                                                                                planDetails?["posterPlan"]?["isActive"] ??
                                                                                                                false;
                                                                                                            if (planDetails !=
                                                                                                                null) {
                                                                                                              isBasePlanActive =
                                                                                                                  planDetails?["basePlan"]?["isActive"] ??
                                                                                                                  false;
                                                                                                            } else {
                                                                                                              isBasePlanActive = false;
                                                                                                            }
                                                                                                          }
                                                                                                          if (isBasePlanActive ==
                                                                                                                  true &&
                                                                                                              isposterPlanActive ==
                                                                                                                  true) {
                                                                                                            showSuccessDialog(
                                                                                                              context,
                                                                                                              title: "Alert",
                                                                                                              message: "Your plan is already activated. If you proceed, your plan will be upgraded and the old plan will be automatically deactivated",
                                                                                                              onOkPressed: () {
                                                                                                                double amount = double.parse(
                                                                                                                  plan.price,
                                                                                                                );
                                                                                                                Get.toNamed(
                                                                                                                  '/paymentPage',
                                                                                                                  arguments: {
                                                                                                                    'userId': userId,
                                                                                                                    'planId': plan.postImagesPlanId.toString(),
                                                                                                                    'startDate': startDate,
                                                                                                                    'endDate': endDate,
                                                                                                                    'amount': amount,
                                                                                                                    'name': 'postPlan',
                                                                                                                    'planName': plan.postPlanName.toString(),
                                                                                                                    'mobileNumber':
                                                                                                                        Api.userInfo.read(
                                                                                                                          'mobileNumber',
                                                                                                                        ) ??
                                                                                                                        "",
                                                                                                                    'email':
                                                                                                                        Api.userInfo.read(
                                                                                                                          'email',
                                                                                                                        ) ??
                                                                                                                        "",
                                                                                                                  },
                                                                                                                );
                                                                                                              },
                                                                                                            );
                                                                                                          } else if (isBasePlanActive ==
                                                                                                                  true &&
                                                                                                              isposterPlanActive ==
                                                                                                                  false) {
                                                                                                            double amount = double.parse(
                                                                                                              plan.price,
                                                                                                            );
                                                                                                            Get.toNamed(
                                                                                                              '/paymentPage',
                                                                                                              arguments: {
                                                                                                                'userId': userId,
                                                                                                                'planId': plan.postImagesPlanId.toString(),
                                                                                                                'startDate': startDate,
                                                                                                                'endDate': endDate,
                                                                                                                'amount': amount,
                                                                                                                'name': 'postPlan',
                                                                                                                'planName': plan.postPlanName.toString(),
                                                                                                                'mobileNumber':
                                                                                                                    Api.userInfo.read(
                                                                                                                      'mobileNumber',
                                                                                                                    ) ??
                                                                                                                    "",
                                                                                                                'email':
                                                                                                                    Api.userInfo.read(
                                                                                                                      'email',
                                                                                                                    ) ??
                                                                                                                    "",
                                                                                                              },
                                                                                                            );
                                                                                                          } else if (isBasePlanActive ==
                                                                                                              false) {
                                                                                                            showSuccessDialog(
                                                                                                              context,
                                                                                                              title: "Alert",
                                                                                                              message: "Oops! Base plan not Activated.please activate base plan..",
                                                                                                              onOkPressed: () {},
                                                                                                            );
                                                                                                          }

                                                                                                          // else {
                                                                                                          //   double amount = plan
                                                                                                          //       .price != null ? double.parse(plan.price!) : 0.0;
                                                                                                          //   Get.toNamed('/paymentPage', arguments: {
                                                                                                          //         'userId': userId, 'planId': plan.postImagesPlanId.toString(),
                                                                                                          //         'startDate': startDate,
                                                                                                          //         'endDate': endDate,
                                                                                                          //         'amount': amount,
                                                                                                          //         'name': 'postPlan',
                                                                                                          //         'planName': plan.postPlanName.toString(),
                                                                                                          //         'mobileNumber': Api.userInfo.read('mobileNumber') ?? "",
                                                                                                          //         'email': Api.userInfo.read('email') ?? "",
                                                                                                          //       });
                                                                                                          // }
                                                                                                        }
                                                                                                      },
                                                                                                      child: Container(
                                                                                                        decoration: BoxDecoration(
                                                                                                          borderRadius: BorderRadius.circular(
                                                                                                            10,
                                                                                                          ),
                                                                                                          gradient: const LinearGradient(
                                                                                                            colors: [
                                                                                                              AppColors.primary,
                                                                                                              AppColors.secondary,
                                                                                                            ],
                                                                                                            begin: Alignment.topLeft,
                                                                                                            end: Alignment.bottomRight,
                                                                                                          ),
                                                                                                        ),
                                                                                                        child: Padding(
                                                                                                          padding: const EdgeInsets.all(
                                                                                                            8.0,
                                                                                                          ),
                                                                                                          child: Text(
                                                                                                            Api.userInfo.read(
                                                                                                                      'userType',
                                                                                                                    ) ==
                                                                                                                    "superAdmin"
                                                                                                                ? 'Edit Plan'
                                                                                                                : "Buy Now",
                                                                                                            style: AppTextStyles.caption(
                                                                                                              context,
                                                                                                              color: AppColors.white,
                                                                                                            ),
                                                                                                          ),
                                                                                                        ),
                                                                                                      ),
                                                                                                    );
                                                                                                  },
                                                                                            ),
                                                                                      ),
                                                                                    );
                                                                                  },
                                                                            ),
                                                                        ],
                                                                      ),
                                                                    ),
                                                                  ),
                                                                ),
                                                              );
                                                            },
                                                      ),
                                                    ),
                                                  );
                                                },
                                              ),
                                            ],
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
                },
              ),
            ),
          );
        },
      ),
      bottomNavigationBar: const CommonBottomNavigation(currentIndex: 0),
    );
  }

  void resetPlanFields() {
    planController.planNameController.clear();
    planController.priceController.clear();
    planController.durationDaysController.clear();
    planController.selectedUserType = "";
    planController.isStateWise = false;
    planController.isDistrictWise = false;
    planController.isCityWise = false;
    planController.isAreaWise = false;
    planController.selectedFeatures.clear();
    planController.isImageAndroid = false;
    planController.isLocationAndroid = false;
    planController.isMobileNumber = false;
    planController.isServices = false;
    planController.selectJobId = '';
  }

  Map<String, double> splitGST(
    double totalPrice,
    double cgstPercent,
    double sgstPercent,
  ) {
    double basePrice = totalPrice / (1 + (cgstPercent + sgstPercent) / 100);
    double cgstAmount = basePrice * cgstPercent / 100;
    double sgstAmount = basePrice * sgstPercent / 100;

    return {
      'basePrice': basePrice,
      'cgstAmount': cgstAmount,
      'sgstAmount': sgstAmount,
      'totalPrice': totalPrice,
    };
  }
}

class PlanDetailsWidget extends StatelessWidget {
  final List<Map<String, dynamic>> planList;
  const PlanDetailsWidget({super.key, required this.planList});
  @override
  Widget build(BuildContext context) {
    if (planList.isEmpty) {
      return const Center(child: Text("No plan details found"));
    }
    final plans = planList.first["details"]?["plan"];
    if (plans == null ||
        (plans["basePlan"] == null &&
            plans["jobPlan"] == null &&
            plans["webinarPlan"] == null &&
            plans["posterPlan"] == null &&
            plans["addonsPlan"] == null)) {
      return const Center(child: Text("No plan data available"));
    }
    final planCards = [
      _planCard("Base Plan", plans["basePlan"], context),
      _planCard("Job Plan", plans["jobPlan"], context),
      _planCard("Webinar Plan", plans["webinarPlan"], context),
      _planCard("Poster Plan", plans["posterPlan"], context),
      _planCard("Add-ons Plan", plans["addonsPlan"], context),
    ];
    return AnimationLimiter(
      child: Column(
        children: List.generate(planCards.length, (index) {
          return AnimationConfiguration.staggeredList(
            position: index,
            duration: const Duration(milliseconds: 700),
            child: SlideAnimation(
              verticalOffset: 80.0,
              curve: Curves.easeOutCubic,
              child: FadeInAnimation(child: planCards[index]),
            ),
          );
        }),
      ),
    );
  }

  Widget _planCard(String title, Map<String, dynamic>? plan, dynamic context) {
    if (plan == null) return const SizedBox();
    final bool isActive = plan["isActive"] == true;
    String formatDate(String date) {
      if (date.isEmpty) return '';
      try {
        final parts = date.split('-');
        // Plans are stored in two different formats depending on when/how
        // they were created: YYYY-MM-DD (current, matches the backend's own
        // calculatePlanDates) or the older D-M-YYYY. Detect by which segment
        // is 4 digits instead of assuming one or the other.
        int day, month, year;
        if (parts[0].length == 4) {
          year = int.parse(parts[0]);
          month = int.parse(parts[1]);
          day = int.parse(parts[2]);
        } else {
          day = int.parse(parts[0]);
          month = int.parse(parts[1]);
          year = int.parse(parts[2]);
        }
        // Some older/test records stored a non-4-digit year; parsing those
        // "succeeds" but produces a nonsense date (e.g. "Jun 17, 0008"), which
        // is more confusing than just showing the raw stored string.
        if (year < 1000) return date;

        final dateTime = DateTime(year, month, day);
        return DateFormat('MMM d, yyyy').format(dateTime);
      } catch (e) {
        return date;
      }
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ExpansionTile(
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(
          isActive ? "Active" : "Expired",
          style: TextStyle(
            color: isActive ? Colors.green : Colors.red,
            fontWeight: FontWeight.bold,
            fontSize: MediaQuery.of(context).size.width * 0.03,
          ),
        ),
        childrenPadding: const EdgeInsets.all(16),
        children: [
          // _row("Plan Name", plan["name"],context),
          // _row("Start Date", formatDate(plan["startDate"]),context),
          // _row("End Date", formatDate(plan["endDate"]),context),
          _row("Plan Name", plan["name"]?.toString() ?? "-", context),

          _row(
            "Start Date",
            plan["startDate"] != null
                ? formatDate(plan["startDate"].toString())
                : "-",
            context,
          ),

          _row(
            "End Date",
            plan["endDate"] != null
                ? formatDate(plan["endDate"].toString())
                : "-",
            context,
          ),
          const SizedBox(height: 8),
          if (plan["details"] != null) _features(plan["details"]),
        ],
      ),
    );
  }

  Widget _row(String label, dynamic value, dynamic context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Text(
            "$label: ",
            style: AppTextStyles.caption(
              context,
              color: AppColors.black,
              fontWeight: FontWeight.bold,
            ),
          ),
          Expanded(
            child: Text(
              value?.toString() ?? "-",
              style: AppTextStyles.caption(context, color: AppColors.black),
            ),
          ),
        ],
      ),
    );
  }

  Widget _features(Map<String, dynamic> details) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: details.entries.map((e) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Row(
            children: [
              Icon(
                e.value == true ? Icons.check_circle : Icons.cancel,
                size: 18,
                color: e.value == true ? Colors.green : Colors.red,
              ),
              const SizedBox(width: 8),
              Text(e.key),
            ],
          ),
        );
      }).toList(),
    );
  }
}
