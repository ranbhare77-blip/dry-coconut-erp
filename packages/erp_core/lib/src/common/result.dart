/// A typed success/failure result for repository and use-case boundaries.
sealed class Result<T> {
  const Result();

  bool get isOk => this is Ok<T>;

  T? get valueOrNull {
    final result = this;
    return result is Ok<T> ? result.value : null;
  }

  AppFailure? get failureOrNull {
    final result = this;
    return result is Err<T> ? result.failure : null;
  }

  R fold<R>({
    required R Function(T value) onOk,
    required R Function(AppFailure failure) onError,
  }) {
    final result = this;
    if (result is Ok<T>) {
      return onOk(result.value);
    }
    return onError((result as Err<T>).failure);
  }
}

final class Ok<T> extends Result<T> {
  const Ok(this.value);

  final T value;
}

final class Err<T> extends Result<T> {
  const Err(this.failure);

  final AppFailure failure;
}

sealed class AppFailure {
  const AppFailure({required this.code, required this.message, this.cause});

  final String code;
  final String message;
  final Object? cause;

  @override
  String toString() => '$runtimeType($code): $message';
}

final class ValidationFailure extends AppFailure {
  const ValidationFailure(
    String message, {
    super.code = 'validation_failed',
    super.cause,
  }) : super(message: message);
}

final class NotFoundFailure extends AppFailure {
  const NotFoundFailure(String message, {super.code = 'not_found', super.cause})
    : super(message: message);
}

final class ConflictFailure extends AppFailure {
  const ConflictFailure(String message, {super.code = 'conflict', super.cause})
    : super(message: message);
}

final class UnauthorizedFailure extends AppFailure {
  const UnauthorizedFailure(
    String message, {
    super.code = 'unauthorized',
    super.cause,
  }) : super(message: message);
}

final class StorageFailure extends AppFailure {
  const StorageFailure(
    String message, {
    super.code = 'storage_failure',
    super.cause,
  }) : super(message: message);
}

final class UnexpectedFailure extends AppFailure {
  const UnexpectedFailure(
    String message, {
    super.code = 'unexpected_failure',
    super.cause,
  }) : super(message: message);
}
