import 'dart:io';

import 'package:flutter/material.dart';

bool isNetworkLikeError(Object? error) {
  if (error == null) return false;
  if (error is SocketException || error is HttpException) return true;
  final text = error.toString().toLowerCase();
  return text.contains('socketexception') ||
      text.contains('failed host lookup') ||
      text.contains('no address associated with hostname') ||
      text.contains('clientexception') ||
      text.contains('connection closed') ||
      text.contains('network is unreachable') ||
      text.contains('network request failed') ||
      text.contains('timed out') ||
      text.contains('timeoutexception') ||
      text.contains('connection refused') ||
      text.contains('connection error');
}

String userFacingErrorMessage(
  Object? error, {
  String fallback = 'Something went wrong. Please try again.',
}) {
  if (isNetworkLikeError(error)) {
    return 'No internet connection. Please check your network and try again.';
  }
  return fallback;
}

class FriendlyErrorState extends StatelessWidget {
  const FriendlyErrorState({
    super.key,
    this.error,
    required this.title,
    this.actionLabel,
    this.onRetry,
  });

  final Object? error;
  final String title;
  final String? actionLabel;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final isNetwork = isNetworkLikeError(error);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isNetwork ? Icons.wifi_off_rounded : Icons.error_outline_rounded,
              size: 56,
              color: Colors.grey.shade500,
            ),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              userFacingErrorMessage(error),
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.grey.shade700,
                fontSize: 14,
              ),
            ),
            if (onRetry != null) ...[
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh_rounded),
                label: Text(actionLabel ?? 'Try again'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
