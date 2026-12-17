import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:helty/src/core/errors/app_exception.dart';
import 'package:helty/src/core/errors/user_facing_error.dart';
import 'package:helty/src/core/interceptors/error_interceptor.dart';

class _CaptureHandler extends ErrorInterceptorHandler {
  DioException? rejected;

  @override
  void reject(DioException error, [bool callFollowingErrorInterceptor = false]) {
    rejected = error;
  }
}

DioException _badResponse({
  required int status,
  Map<String, List<String>>? headers,
}) {
  final request = RequestOptions(path: '/invoices');
  return DioException(
    requestOptions: request,
    type: DioExceptionType.badResponse,
    response: Response(
      requestOptions: request,
      statusCode: status,
      data: const {'message': 'Too Many Requests'},
      headers: Headers.fromMap(headers ?? const {}),
    ),
  );
}

void main() {
  test('429 maps to RateLimitException with friendly wait text', () {
    final interceptor = ErrorInterceptor();
    final handler = _CaptureHandler();
    interceptor.onError(
      _badResponse(
        status: 429,
        headers: {
          'retry-after': ['8'],
        },
      ),
      handler,
    );

    final mapped = handler.rejected?.error;
    expect(mapped, isA<RateLimitException>());
    final rateLimit = mapped as RateLimitException;
    expect(rateLimit.statusCode, 429);
    expect(
      rateLimit.message,
      'Please wait a few seconds, then try again.',
    );
    expect(rateLimit.retryAfterSeconds, 8);
    expect(
      userFacingErrorMessage(handler.rejected!),
      'Please wait a few seconds, then try again.',
    );
  });

  test('429 reads X-RateLimit-Reset when Retry-After is absent', () {
    final interceptor = ErrorInterceptor();
    final handler = _CaptureHandler();
    interceptor.onError(
      _badResponse(
        status: 429,
        headers: {
          'x-ratelimit-reset': ['12'],
        },
      ),
      handler,
    );

    final mapped = handler.rejected?.error as RateLimitException;
    expect(mapped.retryAfterSeconds, 12);
  });

  test('401 still maps to UnauthorizedException', () {
    final interceptor = ErrorInterceptor();
    final handler = _CaptureHandler();
    interceptor.onError(_badResponse(status: 401), handler);

    expect(handler.rejected?.error, isA<UnauthorizedException>());
    expect(handler.rejected?.error, isNot(isA<RateLimitException>()));
  });
}
