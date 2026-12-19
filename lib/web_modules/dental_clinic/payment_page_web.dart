import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:locate_your_dentist/api/api.dart';
import 'package:locate_your_dentist/common_widgets/color_code.dart';
import 'package:locate_your_dentist/common_widgets/common-alertdialog.dart';
import 'package:locate_your_dentist/common_widgets/common_textstyles.dart';
import 'package:locate_your_dentist/modules/plans/plan_controller.dart';
import 'package:locate_your_dentist/service_paymentt/payment_service.dart';
import 'package:locate_your_dentist/web_modules/common/common_side_bar.dart';
import 'package:locate_your_dentist/web_modules/common/common_widgets_web.dart';

class CheckoutScreenWeb extends StatefulWidget {
  const CheckoutScreenWeb({super.key});

  @override
  _CheckoutScreenWebState createState() => _CheckoutScreenWebState();
}

class _CheckoutScreenWebState extends State<CheckoutScreenWeb> {
  final PlanController planController = Get.put(PlanController());
  final paymentService = PaymentService();

  late final double amount;
  late final String name,
      planName,
      planType,
      mobileNumber,
      email,
      startDate,
      endDate,
      userId,
      planId;

  @override
  void initState() {
    super.initState();

    final args = (Get.arguments as Map<String, dynamic>?) ?? {};
    amount = (args['amount'] ?? 0).toDouble();
    name = args['name'] ?? '';
    planName = args['planName'] ?? '';
    planType = args['planType'] ?? '';
    mobileNumber = args['mobileNumber'] ?? '';
    email = args['email'] ?? '';
    startDate = args['startDate'] ?? '';
    endDate = args['endDate'] ?? '';
    userId = args['userId'] ?? '';
    planId = args['planId'] ?? '';

    if (!kIsWeb) {
      // Mobile only: initialize Razorpay callbacks
      (paymentService as dynamic).initRazorpay(
        onSuccess: _handlePaymentSuccess,
        onError: _handlePaymentError,
        onWallet: _handleExternalWallet,
      );
    }

    loadData();
  }

  void loadData() async {
    await planController.getCompanyDetails();
    await planController.getGstDetails(context);
  }

  @override
  void dispose() {
    if (!kIsWeb) {
      (paymentService as dynamic).dispose();
    }
    super.dispose();
  }

  void startPayment() {
    if (kIsWeb) {
      (paymentService as dynamic).startPayment(
        amount,
        name: name,
        planName: planName,
        planType: planType,
        email: email,
        mobileNumber: mobileNumber,
        onSuccess: (String paymentId) => _handleWebPaymentSuccess(paymentId),
        onDismiss: (String reason) => _handleWebPaymentError(reason),
      );
    } else {
      paymentService.startPayment(
        amount,
        name: name,
        planName: planName,
        planType: planType,
        email: email,
        mobileNumber: mobileNumber,
      );
    }
  }

  Future<void> _handleWebPaymentSuccess(String paymentId) async {
    if (!mounted) return;
    try {
      bool planSaved = false;
      switch (name) {
        case 'basePlan':
          planSaved = await planController.createUserPlans(
            userId,
            planId,
            planName,
            amount.toString(),
            startDate,
            endDate,
            '',
            '',
            '',
            '',
            context,
          );
          break;
        case 'addonsPlan':
          planSaved = await planController.createUserAddonsPlans(
            userId,
            planId,
            planName,
            amount.toString(),
            startDate,
            endDate,
            context,
          );
          break;
        case 'jobPlan':
          planSaved = await planController.createUserJobPlans(
            userId,
            planId,
            planName,
            amount.toString(),
            startDate,
            endDate,
            context,
          );
          break;
        case 'webinarPlan':
          planSaved = await planController.createUserWebinarPlans(
            userId,
            planId,
            planName,
            amount.toString(),
            startDate,
            endDate,
            context,
          );
          break;
        case 'posterPlan':
          planSaved = await planController.createUserPostImagePlans(
            userId,
            planId,
            planName,
            amount.toString(),
            startDate,
            endDate,
            context,
          );
          break;
      }
      if (!mounted) return;
      if (planSaved) {
        showPaymentPopupMessage(
          context,
          true,
          'Payment Successful!',
          onContinuePressed: () => Get.offAllNamed('/viewPlanPageWeb'),
        );
      } else {
        showPaymentPopupMessage(
          context,
          false,
          'Payment was received, but activating your plan failed. Please '
          'contact support with your payment reference so we can fix this.',
        );
      }
    } catch (e) {
      if (!mounted) return;
      showPaymentPopupMessage(
        context,
        false,
        'Payment was received, but activating your plan failed. Please '
        'contact support with your payment reference so we can fix this.',
      );
    }
  }

  void _handleWebPaymentError(String reason) {
    if (!mounted) return;
    showPaymentPopupMessage(context, false, 'Payment Failed!');
  }

  void _handlePaymentSuccess(response) {
    print("SUCCESS: ${response.paymentId}");
  }

  void _handlePaymentError(response) {
    print("ERROR: ${response.message}");
  }

  void _handleExternalWallet(response) {
    print("WALLET: ${response.walletName}");
  }

  final GlobalKey<ScaffoldState> _scaffoldKeyPayment =
      GlobalKey<ScaffoldState>();

  String formatDate(String date) {
    if (date.isEmpty) return '';
    try {
      final parts = date.split('-');
      final dt = DateTime(
        int.parse(parts[2]),
        int.parse(parts[1]),
        int.parse(parts[0]),
      );
      return DateFormat('MMM d, yyyy').format(dt);
    } catch (e) {
      return date;
    }
  }

  @override
  Widget build(BuildContext context) {
    double size = MediaQuery.of(context).size.width;
    final double width = MediaQuery.of(context).size.width;
    final bool isDesktop = width >= 1100;
    final bool isMobileLayout = width < 760;
    final bool isLoggedIn = Api.userInfo.read('token') != null;
    return Scaffold(
      backgroundColor: AppColors.scaffoldBg,
      key: _scaffoldKeyPayment,
      drawer: (isLoggedIn && !isDesktop)
          ? const Drawer(width: 250, child: AdminSideBar())
          : null,
      appBar: CommonWebAppBar(
        height: width * 0.03 > 60 ? width * 0.03 : 60,
        title: "LOCATE YOUR DENTIST",
        onLogout: () {},
        onNotification: () {},
      ),
      body: Row(
        children: [
          if (isLoggedIn && isDesktop) const AdminSideBar(),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 900),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 1,
                      child: Container(
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: SingleChildScrollView(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (isLoggedIn && !isDesktop)
                                Padding(
                                  padding: const EdgeInsets.only(
                                    top: 10,
                                    left: 10,
                                  ),
                                  child: IconButton(
                                    icon: Icon(
                                      Icons.menu,
                                      color: AppColors.black,
                                      size: 16,
                                    ),
                                    onPressed: () => _scaffoldKeyPayment
                                        .currentState
                                        ?.openDrawer(),
                                  ),
                                ),

                              Text(
                                "Order Summary",
                                style: AppTextStyles.caption(
                                  context,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),

                              const SizedBox(height: 20),
                              _infoTile("PlanType", planType),
                              _infoTile("Plan", planName),
                              _infoTile("Start Date", formatDate(startDate)),
                              _infoTile("End Date", formatDate(endDate)),
                              _infoTile("User ID", userId),
                              _infoTile("Mobile", mobileNumber),
                              _infoTile("Email", email),

                              const Divider(height: 40),

                              Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: AppColors.primary.withValues(
                                    alpha: 0.08,
                                  ),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    const Text(
                                      "Total Amount",
                                      style: TextStyle(fontSize: 16),
                                    ),
                                    Text(
                                      "₹ ${amount.toStringAsFixed(2)}",
                                      style: const TextStyle(
                                        fontSize: 20,
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.primary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              SizedBox(height: 20),
                              Center(
                                child: Container(
                                  width: size,
                                  padding: const EdgeInsets.all(24),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(16),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black12,
                                        blurRadius: 10,
                                      ),
                                    ],
                                  ),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(
                                        Icons.payment,
                                        size: 60,
                                        color: AppColors.primary,
                                      ),

                                      const SizedBox(height: 20),

                                      Text(
                                        "Secure Payment",
                                        style: AppTextStyles.subtitle(context),
                                      ),

                                      const SizedBox(height: 10),

                                      const Text(
                                        "You will be redirected to a secure payment gateway.",
                                        textAlign: TextAlign.center,
                                        style: TextStyle(color: Colors.grey),
                                      ),

                                      const SizedBox(height: 30),

                                      Center(
                                        child: SizedBox(
                                          width: 200,
                                          child: ElevatedButton(
                                            onPressed: startPayment,
                                            style: ElevatedButton.styleFrom(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    vertical: 16,
                                                  ),
                                              backgroundColor:
                                                  AppColors.primary,
                                              shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(12),
                                              ),
                                            ),
                                            child: const Text(
                                              "Pay Now",
                                              style: TextStyle(
                                                color: Colors.white,
                                                fontSize: 16,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoTile(String title, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(title, style: const TextStyle(color: Colors.grey)),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  Widget _row(String title, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(title, style: const TextStyle(color: Colors.grey)),
          Text(value, style: const TextStyle(fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}
