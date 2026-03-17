import 'dart:async';

import 'package:flutter_cashfree_pg_sdk/api/cferrorresponse/cferrorresponse.dart';
import 'package:flutter_cashfree_pg_sdk/api/cfpayment/cfwebcheckoutpayment.dart';
import 'package:flutter_cashfree_pg_sdk/api/cfpaymentgateway/cfpaymentgatewayservice.dart';
import 'package:flutter_cashfree_pg_sdk/api/cfsession/cfsession.dart';
import 'package:flutter_cashfree_pg_sdk/api/cftheme/cftheme.dart';
import 'package:flutter_cashfree_pg_sdk/utils/cfenums.dart';

import '../models/app_models.dart';
import '../theme/brand_tokens.dart';

class CashfreePaymentService {
  CashfreePaymentService() : _gateway = CFPaymentGatewayService();

  final CFPaymentGatewayService _gateway;

  Completer<String>? _pendingPayment;

  Future<String> startCheckout(SubscriptionOrder order) async {
    if (_pendingPayment != null && !_pendingPayment!.isCompleted) {
      throw Exception('A payment is already in progress.');
    }

    final completer = Completer<String>();
    _pendingPayment = completer;

    _gateway.setCallback(_verifyPayment, _handleError);

    final session = CFSessionBuilder()
        .setEnvironment(
          order.cfEnvironment == 'production'
              ? CFEnvironment.PRODUCTION
              : CFEnvironment.SANDBOX,
        )
        .setOrderId(order.orderId)
        .setPaymentSessionId(order.paymentSessionId)
        .build();

    final theme = CFThemeBuilder()
        .setNavigationBarBackgroundColorColor('#${BrandTokens.primary.toARGB32().toRadixString(16).substring(2)}')
        .setNavigationBarTextColor('#ffffff')
        .setButtonBackgroundColor('#${BrandTokens.primaryStrong.toARGB32().toRadixString(16).substring(2)}')
        .setButtonTextColor('#ffffff')
        .setPrimaryTextColor('#${BrandTokens.background.toARGB32().toRadixString(16).substring(2)}')
        .build();

    final payment = CFWebCheckoutPaymentBuilder()
        .setSession(session)
        .setTheme(theme)
        .build();

    _gateway.doPayment(payment);

    return completer.future.timeout(
      const Duration(minutes: 10),
      onTimeout: () {
        throw Exception('Payment confirmation timed out. Please verify your order again.');
      },
    );
  }

  void _verifyPayment(String orderId) {
    final completer = _pendingPayment;
    if (completer == null || completer.isCompleted) return;
    completer.complete(orderId);
    _pendingPayment = null;
  }

  void _handleError(CFErrorResponse errorResponse, String orderId) {
    final completer = _pendingPayment;
    if (completer == null || completer.isCompleted) return;
    final sdkMessage = errorResponse.getMessage() ?? '';
    final message = sdkMessage.isEmpty
        ? 'Payment failed for order $orderId.'
        : sdkMessage;
    completer.completeError(Exception(message));
    _pendingPayment = null;
  }
}
